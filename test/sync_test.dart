import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vela/core/sync_client.dart';
import 'package:vela/core/sync_crypto.dart';

void main() {
  group('sync key derivation and encryption', () {
    test('same email + passphrase yields the same keys on every device', () async {
      final a = await deriveSyncKeys(email: 'Tester@Example.com', passphrase: 'sync-pass-123');
      final b = await deriveSyncKeys(email: '  tester@example.com ', passphrase: 'sync-pass-123');
      expect(a.accountId, b.accountId);
      expect(a.accountId, syncAccountIdForEmail('tester@example.com'));
      expect(a.accountId.length, 64);
      expect(a.authToken, b.authToken);
      expect(a.keyBytes, b.keyBytes);
      expect(a.authToken, isNot(contains('sync-pass-123')));
    });

    test('different passphrase changes key and auth token, not the account id', () async {
      final a = await deriveSyncKeys(email: 'tester@example.com', passphrase: 'sync-pass-123');
      final c = await deriveSyncKeys(email: 'tester@example.com', passphrase: 'other-pass-456');
      expect(a.accountId, c.accountId);
      expect(a.authToken, isNot(c.authToken));
      expect(a.keyBytes, isNot(c.keyBytes));
    });

    test('rejects empty email or short passphrase', () async {
      await expectLater(deriveSyncKeys(email: '', passphrase: 'sync-pass-123'), throwsA(isA<SyncCryptoException>()));
      await expectLater(deriveSyncKeys(email: 'a@b.co', passphrase: 'short'), throwsA(isA<SyncCryptoException>()));
    });

    test('AES-GCM round trip; wrong key and tampered blob fail', () async {
      final key = Uint8List.fromList(List.generate(32, (i) => i));
      final plain = jsonEncode({'hello': 'wörld', 'n': 42});
      final blob = await SyncPayloadCodec.encrypt(plain, key);
      expect(blob, isNot(contains('wörld')));
      final again = await SyncPayloadCodec.encrypt(plain, key);
      expect(again, isNot(blob)); // random nonce per upload

      final decrypted = await SyncPayloadCodec.decrypt(blob, key);
      expect(decrypted, plain);

      final wrongKey = Uint8List.fromList(List.generate(32, (i) => 255 - i));
      await expectLater(SyncPayloadCodec.decrypt(blob, wrongKey), throwsA(isA<SyncCryptoException>()));

      final raw = base64Decode(blob);
      raw[raw.length - 1] ^= 0xFF; // tamper with MAC
      await expectLater(SyncPayloadCodec.decrypt(base64Encode(raw), key), throwsA(isA<SyncCryptoException>()));
      await expectLater(SyncPayloadCodec.decrypt('not-base64!!', key), throwsA(isA<SyncCryptoException>()));
    });

    test('auth token helper matches derived token', () {
      final key = List<int>.generate(32, (i) => i * 3);
      expect(syncAuthTokenForKey(key), syncAuthTokenForKey(key));
      expect(syncAuthTokenForKey(key), isNot(syncAuthTokenForKey(List<int>.generate(32, (i) => i * 3 + 1))));
    });
  });

  group('sync client', () {
    test('normalizes server URLs', () {
      expect(SyncClient.normalizeServer('sync.example.com'), 'https://sync.example.com');
      expect(SyncClient.normalizeServer('https://sync.example.com/'), 'https://sync.example.com');
      expect(SyncClient.normalizeServer('  http://10.0.2.2:8787///  '), 'http://10.0.2.2:8787');
      expect(SyncClient.normalizeServer('https://example.com/vela/'), 'https://example.com/vela');
      expect(() => SyncClient.normalizeServer(''), throwsA(isA<SyncException>()));
      expect(() => SyncClient.normalizeServer('ftp://example.com'), throwsA(isA<SyncException>()));
      expect(() => SyncClient.normalizeServer('bad url with spaces'), throwsA(isA<SyncException>()));
    });

    test('pull handles 404, 200 and 401', () async {
      Uri? seen;
      String? authHeader;
      final notFound = SyncClient(
        httpClient: MockClient((req) async {
          seen = req.url;
          authHeader = req.headers['X-Vela-Auth'];
          return http.Response('{"error":"not_found"}', 404);
        }),
      );
      expect(
        await notFound.pull(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 'token'),
        isNull,
      );
      expect(seen.toString(), 'https://sync.example/v1/sync/${'a' * 64}');
      expect(authHeader, 'token');

      final ok = SyncClient(
        httpClient: MockClient((req) async => http.Response(
              jsonEncode({'blob': 'cipher', 'revision': 3, 'updatedAt': 1234, 'deviceName': 'phone'}),
              200,
            )),
      );
      final state = await ok.pull(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 'token');
      expect(state!.blob, 'cipher');
      expect(state.revision, 3);
      expect(state.updatedAt, 1234);
      expect(state.updatedBy, 'phone');

      final unauthorized = SyncClient(
        httpClient: MockClient((req) async => http.Response('{"error":"unauthorized"}', 401)),
      );
      await expectLater(
        unauthorized.pull(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 'wrong'),
        throwsA(isA<SyncException>()),
      );
    });

    test('push sends PUT with auth and parses the new revision', () async {
      late http.Request captured;
      final client = SyncClient(
        httpClient: MockClient((req) async {
          captured = req;
          return http.Response(jsonEncode({'revision': 2, 'updatedAt': 999}), 200);
        }),
      );
      final result = await client.push(
        serverUrl: 'https://sync.example',
        accountId: 'a' * 64,
        authToken: 'good-token',
        blob: 'ciphertext',
        deviceName: 'android device',
      );
      expect(captured.method, 'PUT');
      expect(captured.headers['X-Vela-Auth'], 'good-token');
      expect(jsonDecode(captured.body)['blob'], 'ciphertext');
      expect(result.revision, 2);
      expect(result.updatedAt, 999);

      final big = SyncClient(httpClient: MockClient((req) async => http.Response('{}', 413)));
      await expectLater(
        big.push(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 't', blob: 'x'),
        throwsA(isA<SyncException>()),
      );
    });

    test('deleteRemote succeeds on 200/404 and throws on 401', () async {
      final ok = SyncClient(httpClient: MockClient((req) async => http.Response('{"ok":true}', 200)));
      await ok.deleteRemote(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 't');
      final gone = SyncClient(httpClient: MockClient((req) async => http.Response('{}', 404)));
      await gone.deleteRemote(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 't');
      final bad = SyncClient(httpClient: MockClient((req) async => http.Response('{}', 401)));
      await expectLater(
        bad.deleteRemote(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 'wrong'),
        throwsA(isA<SyncException>()),
      );
    });
  });

  group('sync KDF v2', () {
    test('v2 uses 210k iterations and yields different keys/auth than legacy 60k', () async {
      const email = 'tester@example.com';
      const pass = 'sync-pass-123';
      final v2 = await deriveSyncKeys(email: email, passphrase: pass);
      final legacy = await deriveLegacySyncKeys(email: email, passphrase: pass);
      expect(kSyncKdfIterationsV2, 210000);
      expect(kSyncKdfIterationsLegacy, 60000);
      expect(v2.kdfVersion, 2);
      expect(v2.iterations, 210000);
      expect(legacy.kdfVersion, 1);
      expect(legacy.iterations, 60000);
      expect(v2.accountId, legacy.accountId); // same sync namespace
      expect(v2.keyBytes, isNot(legacy.keyBytes));
      expect(v2.authToken, isNot(legacy.authToken));

      final explicitV2 = await deriveSyncKeysForVersion(email: email, passphrase: pass, version: 2);
      final explicitLegacy = await deriveSyncKeysForVersion(email: email, passphrase: pass, version: 1);
      expect(explicitV2.keyBytes, v2.keyBytes);
      expect(explicitV2.authToken, v2.authToken);
      expect(explicitLegacy.keyBytes, legacy.keyBytes);
      expect(explicitLegacy.authToken, legacy.authToken);
    });

    test('legacy and v2 keys are not interchangeable for decryption', () async {
      final v2 = await deriveSyncKeys(email: 'tester@example.com', passphrase: 'sync-pass-123');
      final legacy = await deriveLegacySyncKeys(email: 'tester@example.com', passphrase: 'sync-pass-123');
      const plain = '{"version":2,"data":{}}';
      final legacyBlob = await SyncPayloadCodec.encrypt(plain, legacy.keyBytes);
      await expectLater(SyncPayloadCodec.decrypt(legacyBlob, v2.keyBytes), throwsA(isA<SyncCryptoException>()));
      expect(await SyncPayloadCodec.decrypt(legacyBlob, legacy.keyBytes), plain);
      final v2Blob = await SyncPayloadCodec.encrypt(plain, v2.keyBytes);
      await expectLater(SyncPayloadCodec.decrypt(v2Blob, legacy.keyBytes), throwsA(isA<SyncCryptoException>()));
      expect(await SyncPayloadCodec.decrypt(v2Blob, v2.keyBytes), plain);
    });
  });

  group('sync client retries and auth rotation', () {
    SyncClient clientWith(
      MockClient mock, {
      int maxAttempts = 3,
      List<Duration>? sleeps,
    }) =>
        SyncClient(
          httpClient: mock,
          maxAttempts: maxAttempts,
          retryBaseDelay: const Duration(milliseconds: 500),
          retryMaxDelay: const Duration(seconds: 4),
          retryJitter: 0,
          sleep: (d) async => sleeps?.add(d),
        );

    test('pull retries HTTP 503/429 with exponential backoff, then succeeds', () async {
      var attempts = 0;
      final sleeps = <Duration>[];
      final client = clientWith(
        MockClient((req) async {
          attempts++;
          if (attempts == 1) return http.Response('{"error":"busy"}', 503);
          if (attempts == 2) return http.Response('{"error":"slow down"}', 429);
          return http.Response(jsonEncode({'blob': 'cipher', 'revision': 4, 'updatedAt': 42}), 200);
        }),
        sleeps: sleeps,
      );
      final state = await client.pull(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 't');
      expect(attempts, 3);
      expect(state!.revision, 4);
      expect(sleeps, [const Duration(milliseconds: 500), const Duration(milliseconds: 1000)]);
    });

    test('retries stop after maxAttempts and surface the friendly server error', () async {
      var attempts = 0;
      final sleeps = <Duration>[];
      final client = clientWith(
        MockClient((req) async {
          attempts++;
          return http.Response('{"error":"boom"}', 500);
        }),
        sleeps: sleeps,
      );
      await expectLater(
        client.pull(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 't'),
        throwsA(isA<SyncException>().having((e) => e.message, 'message', contains('(500)'))),
      );
      expect(attempts, 3);
      expect(sleeps, hasLength(2));
    });

    test('permanent errors (401/413) are not retried', () async {
      var pullAttempts = 0;
      final unauthorized = clientWith(MockClient((req) async {
        pullAttempts++;
        return http.Response('{"error":"unauthorized"}', 401);
      }));
      await expectLater(
        unauthorized.pull(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 'bad'),
        throwsA(isA<SyncException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      expect(pullAttempts, 1);

      var pushAttempts = 0;
      final tooLarge = clientWith(MockClient((req) async {
        pushAttempts++;
        return http.Response('{"error":"payload_too_large"}', 413);
      }));
      await expectLater(
        tooLarge.push(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 't', blob: 'x'),
        throwsA(isA<SyncException>().having((e) => e.statusCode, 'statusCode', 413)),
      );
      expect(pushAttempts, 1);
    });

    test('network errors and timeouts are retried; exhausted timeout keeps its message', () async {
      var attempts = 0;
      final flaky = clientWith(MockClient((req) async {
        attempts++;
        if (attempts == 1) throw const SocketException('offline');
        return http.Response(jsonEncode({'blob': 'cipher', 'revision': 2, 'updatedAt': 1}), 200);
      }));
      final state = await flaky.pull(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 't');
      expect(attempts, 2);
      expect(state!.revision, 2);

      var timeoutAttempts = 0;
      final slow = clientWith(MockClient((req) async {
        timeoutAttempts++;
        throw TimeoutException('slow');
      }));
      await expectLater(
        slow.pull(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 't'),
        throwsA(isA<SyncException>().having((e) => e.message, 'message', 'The sync server took too long to respond.')),
      );
      expect(timeoutAttempts, 3);
    });

    test('push retries transient failures and can rotate the auth token', () async {
      var attempts = 0;
      late http.Request captured;
      final client = clientWith(MockClient((req) async {
        attempts++;
        if (attempts == 1) return http.Response('{"error":"busy"}', 502);
        captured = req;
        return http.Response(jsonEncode({'revision': 9, 'updatedAt': 123}), 200);
      }));
      final pushed = await client.push(
        serverUrl: 'https://sync.example',
        accountId: 'a' * 64,
        authToken: 'old-token',
        blob: 'new-cipher',
        deviceName: 'ios device',
        rotateAuthToken: 'new-token',
      );
      expect(attempts, 2);
      expect(pushed.revision, 9);
      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['blob'], 'new-cipher');
      expect(body['deviceName'], 'ios device');
      expect(body['authToken'], 'new-token');
      expect(captured.headers['X-Vela-Auth'], 'old-token');
    });

    test('deleteRemote retries transient failures too', () async {
      var attempts = 0;
      final client = clientWith(MockClient((req) async {
        attempts++;
        if (attempts == 1) return http.Response('{"error":"busy"}', 503);
        return http.Response('{"ok":true}', 200);
      }));
      await client.deleteRemote(serverUrl: 'https://sync.example', accountId: 'a' * 64, authToken: 't');
      expect(attempts, 2);
    });
  });
}
