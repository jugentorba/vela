import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class SyncException implements Exception {
  final String message;
  const SyncException(this.message);
  @override
  String toString() => message;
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
class SyncClient {
  SyncClient({http.Client? httpClient, this.timeout = const Duration(seconds: 20)}) : _http = httpClient ?? http.Client();

  final http.Client _http;
  final Duration timeout;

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

  /// Returns null when this account has no cloud data yet (404).
  Future<SyncRemoteState?> pull({
    required String serverUrl,
    required String accountId,
    required String authToken,
  }) async {
    final uri = _endpoint(serverUrl, accountId);
    try {
      final response = await _http.get(uri, headers: {'Accept': 'application/json', 'X-Vela-Auth': authToken}).timeout(timeout);
      if (response.statusCode == 404) return null;
      if (response.statusCode == 401) {
        throw const SyncException('Wrong passphrase for the existing cloud data on this account.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SyncException('Sync server responded with an error (${response.statusCode}).');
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
    } on TimeoutException {
      throw const SyncException('The sync server took too long to respond.');
    } on SocketException {
      throw const SyncException('Could not reach the sync server. Check the URL and your connection.');
    } on HandshakeException {
      throw const SyncException('Could not make a secure connection to the sync server.');
    } on FormatException {
      throw const SyncException('The sync server returned an invalid response.');
    } on http.ClientException {
      throw const SyncException('Could not reach the sync server. Check the URL and your connection.');
    }
  }

  Future<SyncRemoteState> push({
    required String serverUrl,
    required String accountId,
    required String authToken,
    required String blob,
    String? deviceName,
  }) async {
    final uri = _endpoint(serverUrl, accountId);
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
            }),
          )
          .timeout(timeout);
      if (response.statusCode == 401) {
        throw const SyncException('Wrong passphrase for the existing cloud data on this account.');
      }
      if (response.statusCode == 413) {
        throw const SyncException('Your library and settings are too large to sync.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SyncException('Sync server responded with an error (${response.statusCode}).');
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
    } on TimeoutException {
      throw const SyncException('The sync server took too long to respond.');
    } on SocketException {
      throw const SyncException('Could not reach the sync server. Check the URL and your connection.');
    } on HandshakeException {
      throw const SyncException('Could not make a secure connection to the sync server.');
    } on FormatException {
      throw const SyncException('The sync server returned an invalid response.');
    } on http.ClientException {
      throw const SyncException('Could not reach the sync server. Check the URL and your connection.');
    }
  }

  Future<void> deleteRemote({
    required String serverUrl,
    required String accountId,
    required String authToken,
  }) async {
    final uri = _endpoint(serverUrl, accountId);
    try {
      final response = await _http.delete(uri, headers: {'X-Vela-Auth': authToken}).timeout(timeout);
      if (response.statusCode == 401) {
        throw const SyncException('Wrong passphrase — the cloud copy was not deleted.');
      }
      if (response.statusCode == 404) return;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SyncException('Sync server responded with an error (${response.statusCode}).');
      }
    } on SyncException {
      rethrow;
    } on TimeoutException {
      throw const SyncException('The sync server took too long to respond.');
    } on SocketException {
      throw const SyncException('Could not reach the sync server.');
    } on http.ClientException {
      throw const SyncException('Could not reach the sync server.');
    }
  }
}
