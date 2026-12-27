import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/sync_client.dart';
import 'package:vela/core/sync_crypto.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/secure_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/state/app_state.dart';

String _sha256Hex(String value) => crypto.sha256.convert(utf8.encode(value)).toString();

/// In-memory sync backend with password-reset endpoints (same protocol as
/// server/node + Cloudflare Worker).
class _FakeBackend {
  final Map<String, Map<String, dynamic>> records = {};
  final Map<String, Map<String, dynamic>> codes = {}; // accountId -> {code, attempts, expired}
  final Map<String, String> tokens = {}; // resetToken -> accountId

  bool emailReset = true;
  int requests = 0;
  static const int maxRequestsPerWindow = 3;
  static const String devCode = '482913';

  late final MockClient client = MockClient((req) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (req.method == 'GET' && req.url.path == '/v1/account/reset/config') {
      return http.Response(jsonEncode({'emailReset': emailReset, 'provider': emailReset ? 'dev' : null, 'devMode': emailReset}), 200);
    }
    if (req.method == 'POST' && req.url.path == '/v1/account/reset/request') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final email = body['email'].toString();
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        return http.Response('{"error":"invalid_email"}', 400);
      }
      if (!emailReset) return http.Response('{"error":"email_not_configured"}', 503);
      requests++;
      if (requests > maxRequestsPerWindow) return http.Response('{"error":"rate_limited"}', 429);
      codes['acct:$email'] = {'code': devCode, 'attempts': 0, 'expired': false, 'expiresAt': now + 600000};
      return http.Response(jsonEncode({'ok': true, 'expiresIn': 600, 'devCode': devCode, 'devMode': true}), 200);
    }
    if (req.method == 'POST' && req.url.path == '/v1/account/reset/verify') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final email = body['email'].toString();
      final code = body['code'].toString();
      if (!RegExp(r'^\d{6}$').hasMatch(code)) return http.Response('{"error":"invalid_code"}', 400);
      final rec = codes['acct:$email'];
      if (rec == null || rec['expired'] == true) return http.Response('{"error":"code_expired"}', 400);
      if ((rec['attempts'] as int) >= 5) {
        codes.remove('acct:$email');
        return http.Response('{"error":"too_many_attempts"}', 429);
      }
      if (rec['code'] != code) {
        rec['attempts'] = (rec['attempts'] as int) + 1;
        if ((rec['attempts'] as int) >= 5) {
          codes.remove('acct:$email');
          return http.Response('{"error":"too_many_attempts"}', 429);
        }
        return http.Response('{"error":"invalid_code"}', 400);
      }
      codes.remove('acct:$email');
      final token = 'reset-token-${tokens.length + 1}';
      tokens[token] = 'acct:$email';
      return http.Response(jsonEncode({'ok': true, 'resetToken': token, 'expiresIn': 900}), 200);
    }
    final m = RegExp(r'^/v1/sync/([a-f0-9]{64})$').firstMatch(req.url.path);
    if (m == null) return http.Response('{"error":"not_found"}', 404);
    final id = m.group(1)!;
    final resetHeader = req.headers['X-Vela-Reset'];
    if (req.method == 'PUT' && resetHeader != null) {
      // Token is bound to the accountId of the email that requested it.
      final owner = tokens[resetHeader];
      if (owner == null || owner != 'acct:${_emailForAccount(id)}') {
        return http.Response('{"error":"invalid_reset_token"}', 401);
      }
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final newAuth = body['authToken']?.toString() ?? '';
      if (newAuth.isEmpty) return http.Response('{"error":"missing_auth_token"}', 400);
      tokens.remove(resetHeader);
      final existing = records[id];
      final rev = existing == null ? 1 : (existing['revision'] as int) + 1;
      records[id] = {
        'authHash': _sha256Hex(newAuth),
        'blob': body['blob'],
        'revision': rev,
        'updatedAt': now,
        'deviceName': body['deviceName'] ?? 'test device',
      };
      return http.Response(jsonEncode({'revision': rev, 'updatedAt': now}), existing == null ? 201 : 200);
    }
    final authHash = _sha256Hex(req.headers['X-Vela-Auth'] ?? '');
    if (req.method == 'GET') {
      final rec = records[id];
      if (rec == null) return http.Response('{"error":"not_found"}', 404);
      if (rec['authHash'] != authHash) return http.Response('{"error":"unauthorized"}', 401);
      return http.Response(jsonEncode({'blob': rec['blob'], 'revision': rec['revision'], 'updatedAt': rec['updatedAt'], 'deviceName': rec['deviceName']}), 200);
    }
    if (req.method == 'PUT') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final existing = records[id];
      if (existing != null) {
        if (existing['authHash'] != authHash) return http.Response('{"error":"unauthorized"}', 401);
        final rotated = body['authToken'];
        existing['revision'] = (existing['revision'] as int) + 1;
        existing['blob'] = body['blob'];
        existing['updatedAt'] = now;
        if (rotated is String && rotated.isNotEmpty) existing['authHash'] = _sha256Hex(rotated);
        return http.Response(jsonEncode({'revision': existing['revision'], 'updatedAt': now}), 200);
      }
      records[id] = {'authHash': authHash, 'blob': body['blob'], 'revision': 1, 'updatedAt': now, 'deviceName': body['deviceName']};
      return http.Response(jsonEncode({'revision': 1, 'updatedAt': now}), 201);
    }
    return http.Response('{"error":"method_not_allowed"}', 405);
  });

  static String _emailForAccount(String accountId) {
    for (final e in _knownEmails) {
      if (syncAccountIdForEmail(e) == accountId) return e;
    }
    return '';
  }

  SyncClient syncClient() => SyncClient(
        httpClient: client,
        sleep: (_) async {},
        maxAttempts: 2,
        retryJitter: 0,
        retryBaseDelay: const Duration(milliseconds: 1),
      );
}

const _knownEmails = ['reset@example.com', 'fresh-reset@example.com', 'other@example.com'];

Future<({AppState state, Storage storage, AccountStore accounts, SharedPreferences prefs})> _device(_FakeBackend backend) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final storage = Storage(prefs, secureStore: MemorySecureStore());
  final accounts = AccountStore(prefs, iterations: 25);
  final state = AppState(storage, accounts, syncClient: backend.syncClient());
  await state.init();
  return (state: state, storage: storage, accounts: accounts, prefs: prefs);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('password reset by email — server plumbing', () {
    test('resetConfig reflects the server capability', () async {
      final backend = _FakeBackend();
      final client = backend.syncClient();
      expect((await client.resetConfig(serverUrl: kDefaultSyncServerUrl)).available, isTrue);
      backend.emailReset = false;
      final off = await client.resetConfig(serverUrl: kDefaultSyncServerUrl);
      expect(off.available, isFalse);
    });

    test('requestPasswordReset maps server errors to friendly messages', () async {
      final backend = _FakeBackend();
      final b = await _device(backend);
      addTearDown(b.state.dispose);
      backend.emailReset = false;
      await expectLater(
        b.state.requestPasswordResetCode('reset@example.com'),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Email reset is not available right now.')),
      );
      await expectLater(
        b.state.requestPasswordResetCode('not-an-email'),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Enter a valid email address.')),
      );
      backend.emailReset = true;
      // Rate limit: 3 requests per email per window.
      expect(await b.state.requestPasswordResetCode('reset@example.com'), _FakeBackend.devCode);
      expect(await b.state.requestPasswordResetCode('reset@example.com'), _FakeBackend.devCode);
      expect(await b.state.requestPasswordResetCode('reset@example.com'), _FakeBackend.devCode);
      await expectLater(
        b.state.requestPasswordResetCode('reset@example.com'),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Too many reset emails requested. Wait a few minutes and try again.')),
      );
    });
  });

  group('password reset by email — AppState.resetPasswordWithEmailCode', () {
    const email = 'reset@example.com';
    const oldPassword = 'password123';
    const newPassword = 'newpass456';

    Future<void> seedAccountWithCloud(AppState state) async {
      await state.createAccount(email: email, name: 'Avery', password: oldPassword);
      await state.autoEnableSync(email: email, password: oldPassword);
      await state.setAccent('ocean');
      await state.completeOnboarding();
      await state.syncNow();
      expect(state.syncEnabled, isTrue);
    }

    test('verifies the code, sets the new password, keeps local data and replaces the cloud copy under the new key', () async {
      final backend = _FakeBackend();
      final d = await _device(backend);
      addTearDown(d.state.dispose);
      await seedAccountWithCloud(d.state);
      final oldKeys = await deriveSyncKeys(email: email, passphrase: oldPassword);
      final newKeys = await deriveSyncKeys(email: email, passphrase: newPassword);
      final revBefore = backend.records[oldKeys.accountId]!['revision'] as int;

      // Simulate a signed-out device (the account stays on this phone).
      await d.state.signOut();
      expect(d.state.signedIn, isFalse);

      final devCode = await d.state.requestPasswordResetCode(email);
      expect(devCode, _FakeBackend.devCode);

      // Wrong code → rejected, nothing changes.
      await expectLater(
        d.state.resetPasswordWithEmailCode(email: email, code: '000000', newPassword: newPassword),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'That code is wrong. Check the email and try again.')),
      );
      expect(d.state.signedIn, isFalse);
      expect(backend.records[oldKeys.accountId]!['authHash'], _sha256Hex(oldKeys.authToken));
      expect((await d.accounts.signIn(email: email, password: oldPassword)).email, email);

      // Right code → local password reset, signed in, local data kept,
      // cloud copy replaced with a new snapshot encrypted under the new key.
      await d.state.resetPasswordWithEmailCode(email: email, code: devCode!, newPassword: newPassword);
      expect(d.state.signedIn, isTrue);
      expect(d.state.account!.email, email);
      expect(d.state.settings.accent, 'ocean');
      expect(d.state.onboarded, isTrue);
      expect(d.state.syncEnabled, isTrue);
      expect(d.state.syncError, isNull);
      expect(d.state.syncMessage, AppState.resetSyncMessage);
      expect(d.state.syncConfig!.keyBase64, base64Encode(newKeys.keyBytes));
      expect(d.state.syncConfig!.lastRevision, revBefore + 1);

      // Local password changed.
      await expectLater(
        AccountStore(d.prefs, iterations: 25).signIn(email: email, password: oldPassword),
        throwsA(isA<AuthException>()),
      );
      expect((await AccountStore(d.prefs, iterations: 25).signIn(email: email, password: newPassword)).email, email);

      // Cloud copy: the old key/auth is rejected, the new key reads the fresh snapshot.
      final oldAuth = syncAuthTokenForKey(oldKeys.keyBytes);
      final newAuth = syncAuthTokenForKey(newKeys.keyBytes);
      expect(backend.records[newKeys.accountId]!['authHash'], _sha256Hex(newAuth));
      expect(backend.records[newKeys.accountId]!['authHash'], isNot(_sha256Hex(oldAuth)));
      final rec = backend.records[newKeys.accountId]!;
      final plain = await SyncPayloadCodec.decrypt(rec['blob'] as String, newKeys.keyBytes);
      expect(plain, contains('"accent":"ocean"'));

      // The reset code and token are one-time: replaying the code fails.
      await expectLater(
        d.state.resetPasswordWithEmailCode(email: email, code: devCode, newPassword: 'another789'),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'That code has expired. Request a new code.')),
      );

      // A brand-new device signs in with the new password and restores the
      // re-uploaded data; the old password no longer works there.
      final b = await _device(backend);
      addTearDown(b.state.dispose);
      await expectLater(
        b.state.signIn(email: email, password: oldPassword),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Email or password is incorrect.')),
      );
      await b.state.signIn(email: email, password: newPassword);
      expect(b.state.syncEnabled, isTrue);
      expect(b.state.settings.accent, 'ocean');
      expect(b.state.onboarded, isTrue);
    });

    test('on a phone without a local account it creates the account and a fresh cloud backup', () async {
      final backend = _FakeBackend();
      final b = await _device(backend);
      addTearDown(b.state.dispose);
      const freshEmail = 'fresh-reset@example.com';
      final devCode = await b.state.requestPasswordResetCode(freshEmail);
      expect(devCode, _FakeBackend.devCode);

      await b.state.resetPasswordWithEmailCode(email: freshEmail, code: devCode!, newPassword: 'freshpass123');
      expect(b.state.signedIn, isTrue);
      expect(b.state.account!.email, freshEmail);
      expect(b.state.account!.name, 'Fresh Reset');
      expect(b.state.syncEnabled, isTrue);
      expect(b.state.syncMessage, AppState.resetSyncMessage);
      final keys = await deriveSyncKeys(email: freshEmail, passphrase: 'freshpass123');
      expect(backend.records.keys, contains(keys.accountId));
      expect(backend.records[keys.accountId]!['revision'], 1);
      expect(backend.records[keys.accountId]!['authHash'], _sha256Hex(syncAuthTokenForKey(keys.keyBytes)));
    });

    test('validates input and refuses another email while a local account exists', () async {
      final backend = _FakeBackend();
      final d = await _device(backend);
      addTearDown(d.state.dispose);
      await d.state.createAccount(email: email, name: 'Avery', password: oldPassword);
      await d.state.signOut();

      await expectLater(
        d.state.resetPasswordWithEmailCode(email: 'other@example.com', code: '123456', newPassword: newPassword),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'That email doesn’t match the account on this device.')),
      );
      await expectLater(
        d.state.resetPasswordWithEmailCode(email: 'not-an-email', code: '123456', newPassword: newPassword),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Enter a valid email address.')),
      );
      await expectLater(
        d.state.resetPasswordWithEmailCode(email: email, code: '123456', newPassword: 'short'),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Use at least 8 characters for your new password.')),
      );
      expect(backend.records, isEmpty);
    });

    test('expired codes, too many attempts and rate limits produce clear messages', () async {
      final backend = _FakeBackend();
      final d = await _device(backend);
      addTearDown(d.state.dispose);
      await d.state.requestPasswordResetCode(email);
      backend.codes['acct:$email']!['expired'] = true;
      await expectLater(
        d.state.resetPasswordWithEmailCode(email: email, code: _FakeBackend.devCode, newPassword: newPassword),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'That code has expired. Request a new code.')),
      );

      await d.state.requestPasswordResetCode(email);
      for (var i = 0; i < 4; i++) {
        await expectLater(
          d.state.resetPasswordWithEmailCode(email: email, code: '000000', newPassword: newPassword),
          throwsA(isA<AuthException>().having((e) => e.message, 'message', 'That code is wrong. Check the email and try again.')),
        );
      }
      // 5th wrong attempt locks the code.
      await expectLater(
        d.state.resetPasswordWithEmailCode(email: email, code: '000000', newPassword: newPassword),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Too many wrong codes. Request a new code.')),
      );

    });
  });
}
