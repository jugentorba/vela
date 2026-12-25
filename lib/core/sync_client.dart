import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

/// Built-in Vela sync backend (free Cloudflare Worker). The server URL is an
/// implementation detail — it is never shown in the UI and is used
/// automatically when encrypted sync turns on. Can be overridden at build /
/// test time with `--dart-define=VELA_SYNC_SERVER=https://…`.
const String kDefaultSyncServerUrl = String.fromEnvironment(
  'VELA_SYNC_SERVER',
  defaultValue: 'https://vela-sync.jugentorba039.workers.dev',
);

class SyncException implements Exception {
  final String message;

  /// HTTP status code when the failure came from a server response.
  final int? statusCode;

  const SyncException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

/// Internal marker for failures worth retrying (network errors, timeouts,
/// HTTP 408/429/5xx). Converted into a [SyncException] after the last attempt.
class _TransientSyncError implements Exception {
  final String message;
  const _TransientSyncError(this.message);
}

class SyncRemoteState {
  final String blob;
  final int revision;
  final int updatedAt;
  final String? updatedBy;

  const SyncRemoteState({required this.blob, required this.revision, required this.updatedAt, this.updatedBy});
}

/// Small client for the Vela sync backend. The server only ever sees an opaque
/// account id, an auth token derived from the encryption key, and ciphertext.
///
/// Transient failures (network errors, timeouts, HTTP 408/429/5xx) are retried
/// with exponential backoff (+ small jitter). Permanent errors (400/401/404/
/// 413) are surfaced immediately.
class SyncClient {
  SyncClient({
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 20),
    this.maxAttempts = 3,
    this.retryBaseDelay = const Duration(milliseconds: 500),
    this.retryMaxDelay = const Duration(seconds: 8),
    this.retryJitter = 0.25,
    Future<void> Function(Duration)? sleep,
    Random? random,
  })  : _http = httpClient ?? http.Client(),
        _sleep = sleep ?? ((d) => Future<void>.delayed(d)),
        _random = random ?? Random();

  final http.Client _http;
  final Duration timeout;
  final int maxAttempts;
  final Duration retryBaseDelay;
  final Duration retryMaxDelay;
  final double retryJitter;
  final Future<void> Function(Duration) _sleep;
  final Random _random;

  static String normalizeServer(String input) {
    var raw = input.trim();
    if (raw.isEmpty) throw const SyncException('Enter your sync server URL first.');
    if (RegExp(r'\s').hasMatch(raw)) throw const SyncException('Enter a valid sync server URL.');
    if (!raw.contains('://')) raw = 'https://$raw';
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.host.isEmpty || !(uri.scheme == 'https' || uri.scheme == 'http')) {
      throw const SyncException('Enter a valid sync server URL (https://…).');
    }
    var path = uri.path;
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    if (path.isNotEmpty && !path.startsWith('/')) path = '/$path';
    return '${uri.scheme}://${uri.authority}$path';
  }

  Uri _endpoint(String serverUrl, String accountId) => Uri.parse('$serverUrl/v1/sync/$accountId');

  bool _retryableStatus(int status) => status == 408 || status == 429 || (status >= 500 && status <= 599);

  /// Runs [action] with bounded exponential backoff on transient failures.
  Future<T> _withRetry<T>(Future<T> Function() action) async {
    final attempts = maxAttempts < 1 ? 1 : maxAttempts;
    for (var attempt = 1;; attempt++) {
      try {
        return await action();
      } on _TransientSyncError catch (e) {
        if (attempt >= attempts) throw SyncException(e.message);
        final base = retryBaseDelay.inMilliseconds * (1 << (attempt - 1));
        final capped = base > retryMaxDelay.inMilliseconds ? retryMaxDelay.inMilliseconds : base;
        final jitter = retryJitter > 0 ? (capped * retryJitter * _random.nextDouble()).round() : 0;
        await _sleep(Duration(milliseconds: capped + jitter));
      }
    }
  }

  /// Returns null when this account has no cloud data yet (404).
  Future<SyncRemoteState?> pull({
    required String serverUrl,
    required String accountId,
    required String authToken,
  }) {
    final uri = _endpoint(serverUrl, accountId);
    return _withRetry(() async {
      try {
        final response = await _http.get(uri, headers: {'Accept': 'application/json', 'X-Vela-Auth': authToken}).timeout(timeout);
        if (response.statusCode == 404) return null;
        if (response.statusCode == 401) {
          throw const SyncException('Wrong passphrase for the existing cloud data on this account.', statusCode: 401);
        }
        if (_retryableStatus(response.statusCode)) {
          throw _TransientSyncError('Sync server responded with an error (${response.statusCode}).');
        }
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw SyncException('Sync server responded with an error (${response.statusCode}).', statusCode: response.statusCode);
        }
        final json = jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
        if (json is! Map || json['blob'] is! String) {
          throw const SyncException('The sync server returned an unexpected response.');
        }
        return SyncRemoteState(
          blob: json['blob'] as String,
          revision: (json['revision'] as num?)?.toInt() ?? 1,
          updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
          updatedBy: json['deviceName']?.toString(),
        );
      } on SyncException {
        rethrow;
      } on _TransientSyncError {
        rethrow;
      } on TimeoutException {
        throw const _TransientSyncError('The sync server took too long to respond.');
      } on SocketException {
        throw const _TransientSyncError('Could not reach the sync server. Check the URL and your connection.');
      } on HandshakeException {
        throw const _TransientSyncError('Could not make a secure connection to the sync server.');
      } on FormatException {
        throw const SyncException('The sync server returned an invalid response.');
      } on http.ClientException {
        throw const _TransientSyncError('Could not reach the sync server. Check the URL and your connection.');
      }
    });
  }

  /// Uploads an encrypted snapshot. When [rotateAuthToken] is set, the server
  /// replaces the stored auth hash with this new token (used to migrate the
  /// cloud copy to the v2 KDF) after authenticating the request with the
  /// current [authToken].
  Future<SyncRemoteState> push({
    required String serverUrl,
    required String accountId,
    required String authToken,
    required String blob,
    String? deviceName,
    String? rotateAuthToken,
  }) {
    final uri = _endpoint(serverUrl, accountId);
    return _withRetry(() async {
      try {
        final response = await _http
            .put(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
                'X-Vela-Auth': authToken,
              },
              body: jsonEncode({
                'blob': blob,
                if (deviceName != null && deviceName.isNotEmpty) 'deviceName': deviceName,
                if (rotateAuthToken != null && rotateAuthToken.isNotEmpty) 'authToken': rotateAuthToken,
              }),
            )
            .timeout(timeout);
        if (response.statusCode == 401) {
          throw const SyncException('Wrong passphrase for the existing cloud data on this account.', statusCode: 401);
        }
        if (response.statusCode == 413) {
          throw const SyncException('Your library and settings are too large to sync.', statusCode: 413);
        }
        if (_retryableStatus(response.statusCode)) {
          throw _TransientSyncError('Sync server responded with an error (${response.statusCode}).');
        }
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw SyncException('Sync server responded with an error (${response.statusCode}).', statusCode: response.statusCode);
        }
        final json = jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
        if (json is! Map) throw const SyncException('The sync server returned an unexpected response.');
        return SyncRemoteState(
          blob: blob,
          revision: (json['revision'] as num?)?.toInt() ?? 1,
          updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
        );
      } on SyncException {
        rethrow;
      } on _TransientSyncError {
        rethrow;
      } on TimeoutException {
        throw const _TransientSyncError('The sync server took too long to respond.');
      } on SocketException {
        throw const _TransientSyncError('Could not reach the sync server. Check the URL and your connection.');
      } on HandshakeException {
        throw const _TransientSyncError('Could not make a secure connection to the sync server.');
      } on FormatException {
        throw const SyncException('The sync server returned an invalid response.');
      } on http.ClientException {
        throw const _TransientSyncError('Could not reach the sync server. Check the URL and your connection.');
      }
    });
  }

  Future<void> deleteRemote({
    required String serverUrl,
    required String accountId,
    required String authToken,
  }) {
    final uri = _endpoint(serverUrl, accountId);
    return _withRetry(() async {
      try {
        final response = await _http.delete(uri, headers: {'X-Vela-Auth': authToken}).timeout(timeout);
        if (response.statusCode == 401) {
          throw const SyncException('Wrong passphrase — the cloud copy was not deleted.', statusCode: 401);
        }
        if (response.statusCode == 404) return;
        if (_retryableStatus(response.statusCode)) {
          throw _TransientSyncError('Sync server responded with an error (${response.statusCode}).');
        }
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw SyncException('Sync server responded with an error (${response.statusCode}).', statusCode: response.statusCode);
        }
      } on SyncException {
        rethrow;
      } on _TransientSyncError {
        rethrow;
      } on TimeoutException {
        throw const _TransientSyncError('The sync server took too long to respond.');
      } on SocketException {
        throw const _TransientSyncError('Could not reach the sync server.');
      } on http.ClientException {
        throw const _TransientSyncError('Could not reach the sync server.');
      }
    });
  }
}
