import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/sync_client.dart';
import 'package:vela/core/sync_crypto.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/secure_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/l10n/l10n.dart';
import 'package:vela/models/models.dart';
import 'package:vela/screens/auth_screen.dart';
import 'package:vela/state/app_state.dart';
import 'package:vela/theme.dart';

String _sha256Hex(String value) => crypto.sha256.convert(utf8.encode(value)).toString();

/// Minimal in-memory sync backend (same wire protocol as server/node + Worker).
class _FakeBackend {
  final Map<String, Map<String, dynamic>> records = {};
  int puts = 0;
  int gets = 0;

  /// When non-zero every request is answered with this status (503 = offline).
  int failStatus = 0;

  late final MockClient client = MockClient((req) async {
    if (failStatus != 0) return http.Response('{"error":"unavailable"}', failStatus);
    final m = RegExp(r'^/v1/sync/([a-f0-9]{64})$').firstMatch(req.url.path);
    if (m == null) return http.Response('{"error":"not_found"}', 404);
    final id = m.group(1)!;
    final authHash = _sha256Hex(req.headers['X-Vela-Auth'] ?? '');
    final now = DateTime.now().millisecondsSinceEpoch;
    if (req.method == 'GET') {
      gets++;
      final rec = records[id];
      if (rec == null) return http.Response('{"error":"not_found"}', 404);
      if (rec['authHash'] != authHash) return http.Response('{"error":"unauthorized"}', 401);
      return http.Response(
        jsonEncode({'blob': rec['blob'], 'revision': rec['revision'], 'updatedAt': rec['updatedAt'], 'deviceName': rec['deviceName']}),
        200,
      );
    }
    if (req.method == 'PUT') {
      puts++;
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final existing = records[id];
      final rotated = body['authToken'];
      if (existing != null) {
        if (existing['authHash'] != authHash) return http.Response('{"error":"unauthorized"}', 401);
        existing['revision'] = (existing['revision'] as int) + 1;
        existing['blob'] = body['blob'];
        existing['updatedAt'] = now;
        if (rotated is String && rotated.isNotEmpty) existing['authHash'] = _sha256Hex(rotated);
        return http.Response(jsonEncode({'revision': existing['revision'], 'updatedAt': now}), 200);
      }
      records[id] = {
        'authHash': authHash,
        'blob': body['blob'],
        'revision': 1,
        'updatedAt': now,
        'deviceName': body['deviceName'],
      };
      return http.Response(jsonEncode({'revision': 1, 'updatedAt': now}), 201);
    }
    if (req.method == 'DELETE') {
      final rec = records[id];
      if (rec == null) return http.Response('{"error":"not_found"}', 404);
      if (rec['authHash'] != authHash) return http.Response('{"error":"unauthorized"}', 401);
      records.remove(id);
      return http.Response('{"ok":true}', 200);
    }
    return http.Response('{"error":"method_not_allowed"}', 405);
  });

  SyncClient syncClient() => SyncClient(
        httpClient: client,
        sleep: (_) async {},
        maxAttempts: 2,
        retryJitter: 0,
        retryBaseDelay: const Duration(milliseconds: 1),
      );
}

Future<({AppState state, Storage storage, AccountStore accounts, SharedPreferences prefs})> _device(_FakeBackend backend) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final storage = Storage(prefs, secureStore: MemorySecureStore());
  final accounts = AccountStore(prefs, iterations: 25);
  final state = AppState(storage, accounts, syncClient: backend.syncClient());
  await state.init();
  return (state: state, storage: storage, accounts: accounts, prefs: prefs);
}

/// Creates a cloud backup for [email]/[password] on a first device and pushes
/// a distinctive setting + completed onboarding into it.
Future<void> _seedCloudBackup(_FakeBackend backend, {required String email, required String password}) async {
  final a = await _device(backend);
  await a.state.createAccount(email: email, name: 'Avery', password: password);
  await a.state.autoEnableSync(email: email, password: password);
  await a.state.setAccent('ocean');
  await a.state.completeOnboarding();
  expect(a.state.syncEnabled, isTrue);
  await a.state.syncNow();
  a.state.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('guest mode', () {
    test('starts a device-local session without an account and survives a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = Storage(prefs, secureStore: MemorySecureStore());
      final accounts = AccountStore(prefs, iterations: 25);
      final state = AppState(storage, accounts);
      await state.init();
      expect(state.ready, isTrue);
      expect(state.hasSession, isFalse);
      expect(state.guest, isFalse);

      await state.continueAsGuest();
      expect(state.guest, isTrue);
      expect(state.hasSession, isTrue);
      expect(state.signedIn, isFalse);
      expect(state.account, isNull);
      expect(state.syncEnabled, isFalse);
      expect(storage.guestSession, isTrue);

      // Guest actions persist locally and never touch sync.
      await state.completeOnboarding();
      await state.setAccent('ocean');
      await state.autoEnableSync(email: 'guest@example.com', password: 'password123');
      expect(state.syncEnabled, isFalse);
      expect(state.syncError, isNull);
      await expectLater(
        state.enableSync(passphrase: 'password123'),
        throwsA(isA<SyncException>()),
      );
      state.dispose();

      // Reopening the app stays in the guest session with the local data.
      final reopened = AppState(Storage(await SharedPreferences.getInstance()), AccountStore(await SharedPreferences.getInstance(), iterations: 25));
      await reopened.init();
      addTearDown(reopened.dispose);
      expect(reopened.guest, isTrue);
      expect(reopened.hasSession, isTrue);
      expect(reopened.onboarded, isTrue);
      expect(reopened.settings.accent, 'ocean');
      expect(reopened.account, isNull);
      expect(reopened.syncEnabled, isFalse);
    });

    test('never bypasses a local account (signed out) or a stale guest flag', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final accounts = AccountStore(prefs, iterations: 25);
      await accounts.createAccount(email: 'owner@example.com', name: 'Owner', password: 'password123');
      await accounts.signOut();
      // Even a hand-set guest flag is ignored while a local account exists.
      await prefs.setBool('vela.guest.v1', true);

      final state = AppState(Storage(prefs, secureStore: MemorySecureStore()), accounts);
      await state.init();
      addTearDown(state.dispose);
      expect(state.hasSession, isFalse);
      expect(state.guest, isFalse);
      await expectLater(state.continueAsGuest(), throwsA(isA<AuthException>()));
      expect(state.guest, isFalse);
    });

    test('leaving guest mode keeps the data; returning or creating an account adopts it', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = Storage(prefs, secureStore: MemorySecureStore());
      final accounts = AccountStore(prefs, iterations: 25);
      final state = AppState(storage, accounts);
      await state.init();
      addTearDown(state.dispose);
      await state.continueAsGuest();
      await state.completeOnboarding();
      await state.setAccent('emerald');

      // Leave guest mode towards the Sign in tab: no account, no session, the
      // guest data stays on disk for "Continue as guest" to pick up again.
      await state.exitGuest(preferSignIn: true);
      expect(state.guest, isFalse);
      expect(state.hasSession, isFalse);
      expect(state.authPreferSignIn, isTrue);
      expect(storage.guestSession, isFalse);
      expect(storage.loadSettings().accent, 'emerald');
      expect(storage.onboarded, isTrue);

      await state.continueAsGuest();
      expect(state.settings.accent, 'emerald');
      expect(state.onboarded, isTrue);
      await state.exitGuest();

      // Creating an account from guest mode adopts the guest's local data.
      await state.createAccount(email: 'guest-new@example.com', name: 'Avery', password: 'password123');
      expect(state.signedIn, isTrue);
      expect(state.guest, isFalse);
      expect(state.hasSession, isTrue);
      expect(state.settings.accent, 'emerald');
      expect(state.onboarded, isTrue);
      expect(storage.guestSession, isFalse);
      expect(prefs.getString('vela.account.v1'), contains('guest-new@example.com'));
    });

    test('signing out of a guest session ends it but keeps the guest data', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = Storage(prefs, secureStore: MemorySecureStore());
      final accounts = AccountStore(prefs, iterations: 25);
      final state = AppState(storage, accounts);
      await state.init();
      addTearDown(state.dispose);
      await state.continueAsGuest();
      await state.setAccent('rose');
      await state.signOut();
      expect(state.guest, isFalse);
      expect(state.hasSession, isFalse);
      expect(storage.guestSession, isFalse);
      expect(storage.loadSettings().accent, 'rose');
      expect(accounts.hasAccount, isFalse);
    });
  });

  group('new-device sign-in (cloud-verified)', () {
    const email = 'new-device@example.com';
    const password = 'password123';

    test('restores the encrypted cloud copy automatically with email + account password', () async {
      final backend = _FakeBackend();
      await _seedCloudBackup(backend, email: email, password: password);
      final keys = await deriveSyncKeys(email: email, passphrase: password);
      final cloudRevision = backend.records[keys.accountId]!['revision'] as int;

      // Brand-new device: no local account, empty prefs.
      final b = await _device(backend);
      addTearDown(b.state.dispose);
      expect(b.state.hasSession, isFalse);
      expect(b.accounts.hasAccount, isFalse);
      expect(backend.records.keys, contains(keys.accountId));

      await b.state.signIn(email: email, password: password);
      expect(b.state.signedIn, isTrue);
      expect(b.state.guest, isFalse);
      expect(b.state.hasSession, isTrue);
      expect(b.state.account!.email, email);
      expect(b.state.guest, isFalse);
      expect(b.storage.guestSession, isFalse);
      expect(b.state.syncEnabled, isTrue);
      expect(b.state.syncConfig!.serverUrl, kDefaultSyncServerUrl);
      expect(b.state.syncConfig!.kdfVersion, kSyncKdfVersion);
      expect(b.state.syncConfig!.keyBase64, base64Encode(keys.keyBytes));
      expect(b.state.syncConfig!.lastRevision, cloudRevision);
      expect(b.state.syncMessage, 'Restored your data from the cloud');
      expect(b.state.syncError, isNull);
      expect(b.state.settings.accent, 'ocean');
      expect(b.state.onboarded, isTrue);
      // The sync config (derived key) is persisted through Storage.
      expect(b.storage.loadSyncConfig(), isNotNull);

      // The restored snapshot is now the sync base: an extra pass is a no-op.
      await b.state.syncNow();
      expect(b.state.syncError, isNull);
      expect(backend.records[keys.accountId]!['revision'], cloudRevision);
    });

    test('wrong password is rejected without creating an account or touching the cloud copy', () async {
      final backend = _FakeBackend();
      await _seedCloudBackup(backend, email: email, password: password);
      final keys = await deriveSyncKeys(email: email, passphrase: password);
      final before = Map<String, dynamic>.from(backend.records[keys.accountId]!);

      final b = await _device(backend);
      addTearDown(b.state.dispose);
      await expectLater(
        b.state.signIn(email: email, password: 'definitely-wrong-pass'),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Email or password is incorrect.')),
      );
      expect(b.state.hasSession, isFalse);
      expect(b.state.signedIn, isFalse);
      expect(b.accounts.hasAccount, isFalse);
      expect(b.prefs.getString('vela.account.v1'), isNull);
      expect(b.storage.loadSyncConfig(), isNull);
      expect(backend.records[keys.accountId]!['revision'], before['revision']);
      expect(backend.records[keys.accountId]!['blob'], before['blob']);

      // The right password still works afterwards.
      await b.state.signIn(email: email, password: password);
      expect(b.state.syncEnabled, isTrue);
      expect(b.state.settings.accent, 'ocean');
    });

    test('email with no cloud backup yet still signs in: creates the local account and the first encrypted backup', () async {
      final backend = _FakeBackend();
      // Another account already has a backup; this one has none.
      await _seedCloudBackup(backend, email: email, password: password);
      final b = await _device(backend);
      addTearDown(b.state.dispose);
      const freshEmail = 'no-backup-yet@example.com';

      await b.state.signIn(email: freshEmail, password: 'password789');
      expect(b.state.signedIn, isTrue);
      expect(b.state.guest, isFalse);
      expect(b.state.hasSession, isTrue);
      expect(b.state.account!.email, freshEmail);
      expect(b.state.account!.name, 'No Backup Yet'); // derived from the email
      expect(b.accounts.hasAccount, isTrue);
      expect(b.state.syncEnabled, isTrue);
      expect(b.state.syncConfig!.serverUrl, kDefaultSyncServerUrl);
      expect(b.state.syncMessage, 'Encrypted backup created in the cloud');
      expect(b.state.syncError, isNull);
      expect(b.state.syncConfig!.lastRevision, 1);
      // The first encrypted backup now exists in the cloud for this email.
      final keys = await deriveSyncKeys(email: freshEmail, passphrase: 'password789');
      expect(backend.records.keys, contains(keys.accountId));
      expect(backend.records[keys.accountId]!['revision'], 1);
      expect(backend.records[keys.accountId]!['authHash'], _sha256Hex(keys.authToken));

      // And a second device can restore it with the same credentials.
      final c = await _device(backend);
      addTearDown(c.state.dispose);
      await c.state.signIn(email: freshEmail, password: 'password789');
      expect(c.state.syncEnabled, isTrue);
      expect(c.state.syncError, isNull);
      expect(c.state.syncMessage, anyOf('Restored your data from the cloud', 'Up to date'));
    });

    test('invalid email and too-short password are rejected before anything is created', () async {
      final backend = _FakeBackend();
      final b = await _device(backend);
      addTearDown(b.state.dispose);

      await expectLater(
        b.state.signIn(email: 'not-an-email', password: 'password123'),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Enter a valid email address.')),
      );
      await expectLater(
        b.state.signIn(email: 'valid@example.com', password: 'short'),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Email or password is incorrect.')),
      );
      expect(b.state.hasSession, isFalse);
      expect(b.accounts.hasAccount, isFalse);
      expect(b.state.syncEnabled, isFalse);
      expect(backend.records, isEmpty);
    });

    test('an unreachable sync server fails cleanly and creates no local account', () async {
      final backend = _FakeBackend();
      await _seedCloudBackup(backend, email: email, password: password);
      backend.failStatus = 503; // offline / server outage
      final b = await _device(backend);
      addTearDown(b.state.dispose);

      await expectLater(
        b.state.signIn(email: email, password: password),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Could not reach the sync server. Check your connection and try again.')),
      );
      expect(b.state.hasSession, isFalse);
      expect(b.state.account, isNull);
      expect(b.accounts.hasAccount, isFalse);
    });

    test('a legacy-KDF cloud copy is verified, restored and upgraded on first sign-in', () async {
      final backend = _FakeBackend();
      await _seedCloudBackup(backend, email: email, password: password);
      final v2 = await deriveSyncKeys(email: email, passphrase: password);
      final legacy = await deriveLegacySyncKeys(email: email, passphrase: password);
      expect(legacy.accountId, v2.accountId);
      expect(legacy.authToken, isNot(v2.authToken));
      // Rewrite the cloud copy as a pre-M27 one: encrypted with the legacy key
      // and protected by the legacy auth hash.
      final rec = backend.records[v2.accountId]!;
      final plain = await SyncPayloadCodec.decrypt(rec['blob'] as String, v2.keyBytes);
      rec['blob'] = await SyncPayloadCodec.encrypt(plain, legacy.keyBytes);
      rec['authHash'] = _sha256Hex(legacy.authToken);
      rec['revision'] = (rec['revision'] as int) + 1;

      final b = await _device(backend);
      addTearDown(b.state.dispose);
      await b.state.signIn(email: email, password: password);
      expect(b.state.syncEnabled, isTrue);
      expect(b.state.syncError, isNull);
      expect(b.state.syncMessage, 'Restored your data from the cloud · security upgraded');
      expect(b.state.settings.accent, 'ocean');
      expect(b.state.syncConfig!.kdfVersion, kSyncKdfVersion);
      // Server now holds the v2-encrypted copy protected by the v2 auth hash.
      expect(rec['authHash'], _sha256Hex(v2.authToken));
      expect(rec['authHash'], isNot(_sha256Hex(legacy.authToken)));
      final upgraded = await SyncPayloadCodec.decrypt(rec['blob'] as String, v2.keyBytes);
      expect(upgraded, plain);

      // A second new device now signs in with the plain v2 copy.
      final c = await _device(backend);
      addTearDown(c.state.dispose);
      await c.state.signIn(email: email, password: password);
      expect(c.state.syncMessage, 'Restored your data from the cloud');
      expect(c.state.settings.accent, 'ocean');
    });

    test('signing in on a device that already has a local account still uses device-local credentials', () async {
      final backend = _FakeBackend();
      backend.failStatus = 503; // no cloud needed / used for local sign-in
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = Storage(prefs, secureStore: MemorySecureStore());
      final accounts = AccountStore(prefs, iterations: 25);
      await accounts.createAccount(email: email, name: 'Avery', password: password);
      await accounts.signOut();
      final state = AppState(storage, accounts, syncClient: backend.syncClient());
      await state.init();
      addTearDown(state.dispose);
      await expectLater(
        state.signIn(email: email, password: 'wrongpassword'),
        throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Email or password is incorrect.')),
      );
      await state.signIn(email: email, password: password);
      expect(state.signedIn, isTrue);
      expect(state.syncEnabled, isFalse);
    });
  });

  group('account switching on one device', () {
    const email = 'switch@example.com';
    const password = 'password123';

    test('removeLocalAccount clears local data but keeps the cloud backup; signing in again restores it', () async {
      final backend = _FakeBackend();
      final d = await _device(backend);
      addTearDown(d.state.dispose);
      await d.state.createAccount(email: email, name: 'Avery', password: password);
      await d.state.autoEnableSync(email: email, password: password);
      await d.state.setAccent('ocean');
      await d.state.completeOnboarding();
      await d.state.syncNow();
      expect(d.state.syncEnabled, isTrue);
      final keys = await deriveSyncKeys(email: email, passphrase: password);
      final revBefore = backend.records[keys.accountId]!['revision'] as int;
      final blobBefore = backend.records[keys.accountId]!['blob'];

      await d.state.removeLocalAccount();
      expect(d.state.signedIn, isFalse);
      expect(d.state.hasSession, isFalse);
      expect(d.state.guest, isFalse);
      expect(d.state.account, isNull);
      expect(d.state.syncEnabled, isFalse);
      expect(d.accounts.hasAccount, isFalse);
      expect(d.prefs.getString('vela.account.v1'), isNull);
      expect(d.prefs.getString('vela.settings.v1'), isNull);
      expect(d.prefs.getBool('vela.onboarded.v1'), isNull);
      expect(d.storage.loadSyncConfig(), isNull);
      // The encrypted cloud copy is untouched.
      expect(backend.records.keys, contains(keys.accountId));
      expect(backend.records[keys.accountId]!['revision'], revBefore);
      expect(backend.records[keys.accountId]!['blob'], blobBefore);

      // Signing in again on this device restores everything from the cloud.
      await d.state.signIn(email: email, password: password);
      expect(d.state.signedIn, isTrue);
      expect(d.state.syncEnabled, isTrue);
      expect(d.state.syncMessage, anyOf('Restored your data from the cloud', 'Up to date'));
      expect(d.state.settings.accent, 'ocean');
      expect(d.state.onboarded, isTrue);
    });

    test('after removing the account, a different email can be created on the same device', () async {
      final backend = _FakeBackend();
      final d = await _device(backend);
      addTearDown(d.state.dispose);
      await d.state.createAccount(email: email, name: 'Old', password: password);
      await d.state.setAccent('emerald');
      await d.state.removeLocalAccount();
      expect(d.accounts.hasAccount, isFalse);

      await d.state.createAccount(email: 'other@example.com', name: 'New', password: 'password456');
      expect(d.state.signedIn, isTrue);
      expect(d.state.account!.email, 'other@example.com');
      expect(d.state.account!.name, 'New');
      expect(d.state.settings.accent, 'ember'); // no leftover data from the old account
      expect(d.accounts.loadAccount()?.email, 'other@example.com');
    });
  });

  group('auth screen (Sign in / Sign up / guest)', () {
    Future<AppState> pumpAuth(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final accounts = AccountStore(prefs, iterations: 25);
      final state = AppState(Storage(prefs, secureStore: MemorySecureStore()), accounts, autoSyncAfterSignIn: false);
      await state.init();
      addTearDown(state.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: velaLocalizationsDelegates,
            supportedLocales: AppL10n.supportedLocales,
            theme: buildVelaTheme(),
            home: const AuthScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      return state;
    }

    testWidgets('fresh device: Sign in / Sign up switcher always visible, guest offered, forgot link on Sign in', (tester) async {
      final state = await pumpAuth(tester);
      // Default on a fresh device is Create, with both tabs and guest visible.
      expect(find.textContaining('Create your'), findsOneWidget);
      expect(find.byKey(const Key('auth-tab-signin')), findsOneWidget);
      expect(find.byKey(const Key('auth-tab-signup')), findsOneWidget);
      expect(find.byKey(const Key('auth-guest')), findsOneWidget);
      expect(find.text('Continue as guest'), findsOneWidget);
      expect(find.byKey(const Key('auth-name')), findsOneWidget);
      expect(find.byKey(const Key('auth-new-device-hint')), findsNothing);

      // Switch to Sign in: existing account can be opened on a new phone.
      await tester.tap(find.byKey(const Key('auth-tab-signin')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Welcome'), findsOneWidget);
      expect(find.byKey(const Key('auth-name')), findsNothing);
      expect(find.byKey(const Key('auth-new-device-hint')), findsOneWidget);
      // Forgot password is also on the Sign in tab for new devices now
      // (email reset code; falls back to the device-local reset if not configured).
      expect(find.byKey(const Key('forgot-password-button')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('auth-submit')), matching: find.text('Sign in')), findsOneWidget);

      // And back to Sign up.
      await tester.tap(find.byKey(const Key('auth-tab-signup')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Create your'), findsOneWidget);
      expect(find.byKey(const Key('auth-name')), findsOneWidget);

      // Continue as guest enters a device-local guest session.
      await tester.ensureVisible(find.byKey(const Key('auth-guest')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.byKey(const Key('auth-guest')));
      await tester.pump();
      expect(state.guest, isTrue);
      expect(state.hasSession, isTrue);
      expect(state.signedIn, isFalse);
    });

    testWidgets('with a local account (signed out): opens on Sign in with forgot link and no guest option', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final accounts = AccountStore(prefs, iterations: 25);
      await accounts.createAccount(email: 'local@example.com', name: 'Avery', password: 'password123');
      await accounts.signOut();
      final state = AppState(Storage(prefs, secureStore: MemorySecureStore()), accounts, autoSyncAfterSignIn: false);
      await state.init();
      addTearDown(state.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: velaLocalizationsDelegates,
            supportedLocales: AppL10n.supportedLocales,
            theme: buildVelaTheme(),
            home: const AuthScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Welcome'), findsOneWidget);
      expect(find.byKey(const Key('forgot-password-button')), findsOneWidget);
      expect(find.byKey(const Key('auth-new-device-hint')), findsNothing);
      expect(find.byKey(const Key('auth-guest')), findsNothing);
      // Both tabs remain available.
      expect(find.byKey(const Key('auth-tab-signin')), findsOneWidget);
      expect(find.byKey(const Key('auth-tab-signup')), findsOneWidget);
    });

    testWidgets('leaving guest mode towards Sign in opens the auth screen on the Sign in tab', (tester) async {
      final state = await pumpAuth(tester);
      await state.continueAsGuest();
      await state.exitGuest(preferSignIn: true);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      // Rebuild the auth screen from scratch as the root gate would.
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: velaLocalizationsDelegates,
            supportedLocales: AppL10n.supportedLocales,
            theme: buildVelaTheme(),
            home: const AuthScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Welcome'), findsOneWidget);
      expect(state.authPreferSignIn, isFalse); // hint consumed
      // Guest data (no local account) can still be resumed.
      expect(find.byKey(const Key('auth-guest')), findsOneWidget);

      // Leaving towards Create opens the Create tab.
      await tester.ensureVisible(find.byKey(const Key('auth-guest')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.byKey(const Key('auth-guest')));
      await tester.pump();
      await state.exitGuest(preferSignIn: false);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: velaLocalizationsDelegates,
            supportedLocales: AppL10n.supportedLocales,
            theme: buildVelaTheme(),
            home: const AuthScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Create your'), findsOneWidget);
    });

    testWidgets('Sign up with an existing local account asks before replacing it (keeps cloud backup)', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final accounts = AccountStore(prefs, iterations: 25);
      await accounts.createAccount(email: 'old@example.com', name: 'Old', password: 'password123');
      await accounts.signOut();
      final storage = Storage(prefs, secureStore: MemorySecureStore());
      // Old account data that must not leak into the new account.
      await storage.saveSettings(const AppSettings(accent: 'ocean'));
      final state = AppState(storage, accounts, autoSyncAfterSignIn: false);
      await state.init();
      addTearDown(state.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: velaLocalizationsDelegates,
            supportedLocales: AppL10n.supportedLocales,
            theme: buildVelaTheme(),
            home: const AuthScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      // Local account → opens on Sign in; both tabs are available.
      expect(find.textContaining('Welcome'), findsOneWidget);
      await tester.tap(find.byKey(const Key('auth-tab-signup')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Create your'), findsOneWidget);

      Future<void> submit() async {
        await tester.enterText(find.byKey(const Key('auth-name')), 'New');
        await tester.enterText(find.byKey(const Key('auth-email')), 'new@example.com');
        await tester.enterText(find.byKey(const Key('auth-password')), 'password456');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 150));
        await tester.ensureVisible(find.byKey(const Key('auth-submit')));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.byKey(const Key('auth-submit')));
        await tester.pump(const Duration(milliseconds: 300));
      }

      // First attempt: confirmation dialog; Cancel keeps the existing account.
      await submit();
      expect(find.byKey(const Key('replace-account-dialog')), findsOneWidget);
      expect(find.textContaining('old@example.com'), findsOneWidget);
      expect(find.textContaining('encrypted cloud backup stays'), findsOneWidget);
      await tester.tap(find.byKey(const Key('replace-account-cancel')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(state.account, isNull);
      expect(state.hasLocalAccount, isTrue);
      expect(accounts.loadAccount()?.email, 'old@example.com');

      // Confirm: the old local account is replaced by the new one.
      await tester.tap(find.byKey(const Key('auth-submit')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('replace-account-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const Key('replace-account-confirm')));
      for (var i = 0; i < 100 && state.account?.email != 'new@example.com'; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(state.signedIn, isTrue);
      expect(state.account!.email, 'new@example.com');
      expect(state.account!.name, 'New');
      expect(accounts.loadAccount()?.email, 'new@example.com');
      // No leftover data from the old account.
      expect(state.settings.accent, 'ember');
    });
  });
}

