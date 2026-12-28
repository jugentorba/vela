import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/sync_client.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/secure_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/state/app_state.dart';

String _sha256Hex(String value) => crypto.sha256.convert(utf8.encode(value)).toString();

/// Minimal in-memory sync backend (same wire protocol as the Worker).
class _Backend {
  final Map<String, Map<String, dynamic>> records = {};
  int failStatus = 0;

  late final MockClient client = MockClient((req) async {
    if (failStatus != 0) return http.Response('{"error":"unavailable"}', failStatus);
    final m = RegExp(r'^/v1/sync/([a-f0-9]{64})$').firstMatch(req.url.path);
    if (m == null) return http.Response('{"error":"not_found"}', 404);
    final id = m.group(1)!;
    final authHash = _sha256Hex(req.headers['X-Vela-Auth'] ?? '');
    final now = DateTime.now().millisecondsSinceEpoch;
    if (req.method == 'GET') {
      final rec = records[id];
      if (rec == null) return http.Response('{"error":"not_found"}', 404);
      if (rec['authHash'] != authHash) return http.Response('{"error":"unauthorized"}', 401);
      return http.Response(jsonEncode({'blob': rec['blob'], 'revision': rec['revision'], 'updatedAt': rec['updatedAt'], 'deviceName': 'test'}), 200);
    }
    if (req.method == 'PUT') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final existing = records[id];
      if (existing != null) {
        if (existing['authHash'] != authHash) return http.Response('{"error":"unauthorized"}', 401);
        existing['revision'] = (existing['revision'] as int) + 1;
        existing['blob'] = body['blob'];
        existing['updatedAt'] = now;
        return http.Response(jsonEncode({'revision': existing['revision'], 'updatedAt': now}), 200);
      }
      records[id] = {
        'authHash': authHash,
        'blob': body['blob'],
        'revision': 1,
        'updatedAt': now,
        'deviceName': 'test',
      };
      return http.Response(jsonEncode({'revision': 1, 'updatedAt': now}), 201);
    }
    return http.Response('{"error":"method_not_allowed"}', 405);
  });
}

SyncClient _syncClient(_Backend backend) => SyncClient(
      httpClient: backend.client,
      sleep: (_) async {},
      retryJitter: 0,
      retryBaseDelay: const Duration(milliseconds: 1),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a leftover local account no longer blocks signing in with the cloud account', () async {
    final backend = _Backend();

    // Device A ("the iPhone"): the real account, synced to the cloud.
    SharedPreferences.setMockInitialValues({});
    final prefsA = await SharedPreferences.getInstance();
    final storageA = Storage(prefsA, secureStore: MemorySecureStore());
    final accountsA = AccountStore(prefsA, iterations: 25);
    final a = AppState(storageA, accountsA, syncClient: _syncClient(backend));
    await a.init();
    addTearDown(a.dispose);
    await a.createAccount(email: 'real@example.com', name: 'Real', password: 'password123');
    await a.autoEnableSync(email: 'real@example.com', password: 'password123');
    expect(a.syncEnabled, isTrue);
    await a.setAccent('ocean');
    await a.syncNow();
    expect(a.syncHasPendingChanges, isFalse);
    expect(backend.records, hasLength(1));

    // Device B ("the Mac"): a leftover local test account, signed out.
    SharedPreferences.setMockInitialValues({});
    final prefsB = await SharedPreferences.getInstance();
    final storageB = Storage(prefsB, secureStore: MemorySecureStore());
    final accountsB = AccountStore(prefsB, iterations: 25);
    await accountsB.createAccount(email: 'sync-tester@example.com', name: 'Sync Tester', password: 'testerpass123');
    await accountsB.signOut();
    final b = AppState(storageB, accountsB, syncClient: _syncClient(backend), autoSyncAfterSignIn: false);
    await b.init();
    addTearDown(b.dispose);
    expect(b.hasLocalAccount, isTrue);
    expect(b.knownAccountEmail, 'sync-tester@example.com');
    expect(b.signedIn, isFalse);

    // 1. Plain sign-in is rejected by the leftover local account (the bug).
    await expectLater(
      b.signIn(email: 'real@example.com', password: 'password123'),
      throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Email or password is incorrect.')),
    );
    expect(b.signedIn, isFalse);
    expect(b.knownAccountEmail, 'sync-tester@example.com');

    // 2. The cloud check verifies the real credentials without touching the device.
    expect(await b.checkCloudSignIn(email: 'real@example.com', password: 'password123'), CloudSignInCheck.verified);
    expect(await b.checkCloudSignIn(email: '  REAL@Example.com ', password: 'password123'), CloudSignInCheck.verified);
    expect(await b.checkCloudSignIn(email: 'real@example.com', password: 'wrongpass123'), CloudSignInCheck.wrongCredentials);
    expect(await b.checkCloudSignIn(email: 'nobody@example.com', password: 'password123'), CloudSignInCheck.noBackup);
    expect(await b.checkCloudSignIn(email: 'not-an-email', password: 'password123'), CloudSignInCheck.wrongCredentials);
    expect(await b.checkCloudSignIn(email: 'real@example.com', password: 'short'), CloudSignInCheck.wrongCredentials);
    backend.failStatus = 503;
    expect(await b.checkCloudSignIn(email: 'real@example.com', password: 'password123'), CloudSignInCheck.unreachable);
    backend.failStatus = 0;
    // Nothing on the device changed during the checks.
    expect(b.knownAccountEmail, 'sync-tester@example.com');
    expect(b.signedIn, isFalse);

    // 3. After confirming the replace dialog: the leftover local account is
    // removed, sign-in succeeds and the cloud data is restored.
    await b.removeLocalAccount();
    expect(b.hasLocalAccount, isFalse);
    await b.signIn(email: 'real@example.com', password: 'password123');
    expect(b.signedIn, isTrue);
    expect(b.account!.email, 'real@example.com');
    expect(b.settings.accent, 'ocean');
    expect(b.syncEnabled, isTrue);
  });
}
