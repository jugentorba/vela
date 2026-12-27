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

/// Server capabilities for email-verified password reset.
class ResetConfig {
  final bool available;
  final bool devMode;
  final String? provider;

  const ResetConfig({required this.available, this.devMode = false, this.provider});
}

/// Result of requesting a password-reset code. [devCode] is only set when the
/// server runs in dev-email mode (local test server) — production never
/// returns the code in the response.
class ResetRequestResult {
  final String? devCode;
  final int expiresIn;
  const ResetRequestResult({this.devCode, this.expiresIn = 600});
}

/// User-facing messages for password-reset failures (also mapped for Spanish
/// in `localizedAuthError`).
class ResetMessages {
  static const invalidEmail = 'Enter a valid email address.';
  static const rateLimited = 'Too many reset emails requested. Wait a few minutes and try again.';
  static const notAvailable = 'Email reset is not available right now.';
  static const emailFailed = 'Could not send the email. Try again later.';
  static const wrongCode = 'That code is wrong. Check the email and try again.';
  static const codeExpired = 'That code has expired. Request a new code.';
  static const tooManyAttempts = 'Too many wrong codes. Request a new code.';
  static const sessionExpired = 'The reset session expired. Request a new code.';
  static const unreachable = 'Could not reach the sync server. Check your connection and try again.';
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

  /// Reads whether the server can send password-reset emails.
  Future<ResetConfig> resetConfig({required String serverUrl}) async {
    final uri = Uri.parse('$serverUrl/v1/account/reset/config');
    return _withRetry(() async {
      try {
        final response = await _http.get(uri, headers: const {'Accept': 'application/json'}).timeout(timeout);
        if (_retryableStatus(response.statusCode)) {
          throw _TransientSyncError('Sync server responded with an error (${response.statusCode}).');
        }
        if (response.statusCode < 200 || response.statusCode >= 300) {
          return const ResetConfig(available: false);
        }
        final json = jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
        if (json is! Map) return const ResetConfig(available: false);
        return ResetConfig(
          available: json['emailReset'] == true,
          devMode: json['devMode'] == true,
          provider: json['provider']?.toString(),
        );
      } on SyncException {
        rethrow;
      } on _TransientSyncError {
        rethrow;
      } on TimeoutException {
        throw const _TransientSyncError('The sync server took too long to respond.');
      } on SocketException {
        throw const _TransientSyncError('Could not reach the sync server.');
      } on HandshakeException {
        throw const _TransientSyncError('Could not make a secure connection to the sync server.');
      } on FormatException {
        return const ResetConfig(available: false);
      } on http.ClientException {
        throw const _TransientSyncError('Could not reach the sync server.');
      }
    });
  }

  static String _resetErrorFor(int status, String? code) {
    switch (code) {
      case 'invalid_email':
        return ResetMessages.invalidEmail;
      case 'rate_limited':
        return ResetMessages.rateLimited;
      case 'email_not_configured':
        return ResetMessages.notAvailable;
      case 'email_send_failed':
        return ResetMessages.emailFailed;
      case 'invalid_code':
        return ResetMessages.wrongCode;
      case 'code_expired':
        return ResetMessages.codeExpired;
      case 'too_many_attempts':
        return ResetMessages.tooManyAttempts;
      case 'invalid_reset_token':
      case 'missing_auth_token':
        return ResetMessages.sessionExpired;
    }
    if (status == 429) return ResetMessages.rateLimited;
    return 'The sync server responded with an error ($status).';
  }

  Future<Map<String, dynamic>> _postReset({
    required String url,
    required Map<String, dynamic> body,
  }) {
    final uri = Uri.parse(url);
    return _withRetry(() async {
      try {
        final response = await _http
            .post(uri, headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'}, body: jsonEncode(body))
            .timeout(timeout);
        Map<String, dynamic>? json;
        try {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
          if (decoded is Map) json = Map<String, dynamic>.from(decoded);
        } catch (_) {}
        final code = json?['error']?.toString();
        // Known account/reset errors are final (not worth retrying), even when
        // the HTTP status (429, 503) is normally treated as transient.
        const resetErrors = {
          'invalid_email',
          'rate_limited',
          'email_not_configured',
          'email_send_failed',
          'invalid_code',
          'code_expired',
          'too_many_attempts',
          'invalid_reset_token',
          'missing_auth_token',
        };
        if (code != null && resetErrors.contains(code)) {
          throw SyncException(_resetErrorFor(response.statusCode, code), statusCode: response.statusCode);
        }
        if (_retryableStatus(response.statusCode)) {
          throw _TransientSyncError('Sync server responded with an error (${response.statusCode}).');
        }
        if (response.statusCode >= 200 && response.statusCode < 300) return json ?? const <String, dynamic>{};
        throw SyncException(_resetErrorFor(response.statusCode, code), statusCode: response.statusCode);
      } on SyncException {
        rethrow;
      } on _TransientSyncError {
        rethrow;
      } on TimeoutException {
        throw const _TransientSyncError('The sync server took too long to respond.');
      } on SocketException {
        throw const _TransientSyncError('Could not reach the sync server.');
      } on HandshakeException {
        throw const _TransientSyncError('Could not make a secure connection to the sync server.');
      } on http.ClientException {
        throw const _TransientSyncError('Could not reach the sync server.');
      }
    });
  }

  /// Asks the server to email a 6-digit reset code for [email]. Never reveals
  /// whether a cloud backup exists for the address.
  Future<ResetRequestResult> requestPasswordReset({required String serverUrl, required String email}) async {
    try {
      final json = await _postReset(
        url: '$serverUrl/v1/account/reset/request',
        body: {'email': email},
      );
      return ResetRequestResult(
        devCode: json['devCode']?.toString(),
        expiresIn: (json['expiresIn'] as num?)?.toInt() ?? 600,
      );
    } on SyncException catch (e) {
      if (e.statusCode == null) {
        // Network trouble after the automatic retries: surface a friendly line.
        throw const SyncException(ResetMessages.unreachable);
      }
      rethrow;
    }
  }

  /// Verifies the emailed code and returns a one-time reset token.
  Future<String> verifyPasswordResetCode({required String serverUrl, required String email, required String code}) async {
    try {
      final json = await _postReset(
        url: '$serverUrl/v1/account/reset/verify',
        body: {'email': email, 'code': code},
      );
      final token = json['resetToken']?.toString() ?? '';
      if (token.isEmpty) throw const SyncException(ResetMessages.sessionExpired);
      return token;
    } on SyncException catch (e) {
      if (e.statusCode == null) {
        throw const SyncException(ResetMessages.unreachable);
      }
      rethrow;
    }
  }

  /// Replaces the cloud copy after an email-verified password reset: the
  /// request is authenticated by the one-time reset token instead of the old
  /// password, and the stored auth hash becomes [newAuthToken] (derived from
  /// the new password). The reset token is consumed by the server.
  Future<SyncRemoteState> resetCloudCopy({
    required String serverUrl,
    required String accountId,
    required String resetToken,
    required String newAuthToken,
    required String blob,
    String? deviceName,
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
                'X-Vela-Reset': resetToken,
              },
              body: jsonEncode({
                'blob': blob,
                'authToken': newAuthToken,
                if (deviceName != null && deviceName.isNotEmpty) 'deviceName': deviceName,
              }),
            )
            .timeout(timeout);
        if (response.statusCode == 401) {
          throw const SyncException(ResetMessages.sessionExpired, statusCode: 401);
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
        throw const _TransientSyncError('Could not reach the sync server.');
      } on HandshakeException {
        throw const _TransientSyncError('Could not make a secure connection to the sync server.');
      } on FormatException {
        throw const SyncException('The sync server returned an invalid response.');
      } on http.ClientException {
        throw const _TransientSyncError('Could not reach the sync server.');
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
