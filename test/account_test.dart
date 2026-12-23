import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';
import 'package:vela/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('local account store', () {
    late AccountStore store;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = AccountStore(await SharedPreferences.getInstance(), iterations: 25);
    });

    test('creates an account, hashes the password, and starts signed in', () async {
      expect(store.hasAccount, isFalse);
      final account = await store.createAccount(
        email: '  Tester@Example.COM ',
        name: '',
        password: 'password123',
      );
      expect(account.email, 'tester@example.com');
      expect(account.name, 'Tester');
      expect(account.passwordHash, isNot('password123'));
      expect(account.passwordHash.contains('password123'), isFalse);
      expect(store.isSignedIn, isTrue);
      expect(store.hasAccount, isTrue);
      expect(store.knownEmail, 'tester@example.com');
    });

    test('session persists across app restarts (no password prompt on reopen)', () async {
      await store.createAccount(email: 'a@b.co', name: 'Tester', password: 'password123');
      // Simulate closing and reopening the app: a brand-new store reading the same prefs.
      final reopened = AccountStore(await SharedPreferences.getInstance(), iterations: 25);
      expect(reopened.isSignedIn, isTrue);
      expect(reopened.signedInAccount?.email, 'a@b.co');
      // Signing out requires sign-in again on the next launch.
      await reopened.signOut();
      final afterSignOut = AccountStore(await SharedPreferences.getInstance(), iterations: 25);
      expect(afterSignOut.isSignedIn, isFalse);
      expect(afterSignOut.hasAccount, isTrue);
    });

    test('rejects invalid input and a second account on the same device', () async {
      await expectLater(
        store.createAccount(email: 'not-an-email', name: 'T', password: 'password123'),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        store.createAccount(email: 'a@b.co', name: 'T', password: 'short'),
        throwsA(isA<AuthException>()),
      );
      await store.createAccount(email: 'a@b.co', name: 'T', password: 'password123');
      await expectLater(
        store.createAccount(email: 'c@d.co', name: 'T2', password: 'password123'),
        throwsA(isA<AuthException>()),
      );
    });

    test('sign out, wrong password, then correct sign in', () async {
      await store.createAccount(email: 'a@b.co', name: 'Tester', password: 'password123');
      await store.signOut();
      expect(store.isSignedIn, isFalse);
      expect(store.loadAccount(), isNotNull);
      await expectLater(
        store.signIn(email: 'a@b.co', password: 'wrongpass1'),
        throwsA(isA<AuthException>()),
      );
      expect(store.isSignedIn, isFalse);
      await expectLater(
        store.signIn(email: 'other@b.co', password: 'password123'),
        throwsA(isA<AuthException>()),
      );
      final signed = await store.signIn(email: 'A@B.CO', password: 'password123');
      expect(signed.email, 'a@b.co');
      expect(store.isSignedIn, isTrue);
    });

    test('updates name and deletes the account', () async {
      await store.createAccount(email: 'a@b.co', name: 'Tester', password: 'password123');
      final updated = await store.updateName('  New Name  ');
      expect(updated.name, 'New Name');
      expect(store.loadAccount()?.name, 'New Name');
      await expectLater(store.updateName('   '), throwsA(isA<AuthException>()));
      await store.deleteAccount();
      expect(store.hasAccount, isFalse);
      expect(store.isSignedIn, isFalse);
      expect(store.loadAccount(), isNull);
    });

    test('hashing is deterministic per salt and differs across salts', () {
      final a = AccountStore.hashPassword('password123', 'salt-one', 10);
      final b = AccountStore.hashPassword('password123', 'salt-one', 10);
      final c = AccountStore.hashPassword('password123', 'salt-two', 10);
      expect(a, b);
      expect(a, isNot(c));
    });
  });

  group('home customization preferences', () {
    test('AppSettings round-trips layout, quality and poster settings', () {
      const original = AppSettings(
        autoPickBestSource: false,
        fastStart: false,
        preferredQuality: '1080p',
        allowCamSources: true,
        showHeroSpotlight: false,
        posterScale: 1.2,
        homeSections: [
          HomeSectionPref(id: 'library', visible: true),
          HomeSectionPref(id: 'continue', visible: false),
        ],
      );
      final restored = AppSettings.fromJson(original.toJson());
      expect(restored.autoPickBestSource, isFalse);
      expect(restored.fastStart, isFalse);
      expect(restored.preferredQuality, '1080p');
      expect(restored.allowCamSources, isTrue);
      expect(restored.showHeroSpotlight, isFalse);
      expect(restored.posterScale, 1.2);
      expect(restored.homeSections.map((s) => s.id).toList(), ['library', 'continue']);
      expect(restored.homeSections.last.visible, isFalse);
    });

    test('accent color defaults to ember, round-trips and rejects unknown ids', () {
      expect(const AppSettings().accent, 'ember');
      expect(AppSettings.fromJson(const AppSettings(accent: 'ocean').toJson()).accent, 'ocean');
      expect(AppSettings.fromJson({'accent': 'not-a-color'}).accent, 'ember');
      expect(AppSettings.fromJson({'accent': 'emerald'}).accent, 'emerald');
      expect(kAccentPresets.map((a) => a.id).toList(), ['ember', 'ocean', 'violet', 'emerald', 'rose', 'amber']);
    });

    test('autoplay next episode defaults on and round-trips off', () {
      expect(const AppSettings().autoplayNext, isTrue);
      expect(const AppSettings().toJson()['autoplayNext'], isTrue);
      final off = AppSettings.fromJson(const AppSettings(autoplayNext: false).toJson());
      expect(off.autoplayNext, isFalse);
    });

    test('old or invalid persisted settings fall back safely', () {
      final old = AppSettings.fromJson({'autoPickBestSource': false});
      expect(old.preferredQuality, 'best');
      expect(old.allowCamSources, isFalse);
      expect(old.showHeroSpotlight, isTrue);
      expect(old.posterScale, 1.0);
      expect(old.homeSections, isEmpty);
      final bad = AppSettings.fromJson({
        'preferredQuality': '99999p',
        'posterScale': 9,
      });
      expect(bad.preferredQuality, 'best');
      expect(bad.posterScale, 1.4);
    });
  });

  test('verifyPassword checks the local password without changing the session', () async {
    SharedPreferences.setMockInitialValues({});
    final store = AccountStore(await SharedPreferences.getInstance(), iterations: 25);
    await store.createAccount(email: 'a@b.co', name: 'Tester', password: 'password123');
    await store.signOut();
    expect(store.isSignedIn, isFalse);
    expect(store.verifyPassword('password123'), isTrue);
    expect(store.verifyPassword('wrongpass'), isFalse);
    expect(store.verifyPassword(''), isFalse);
    expect(store.isSignedIn, isFalse);
  });

  test('resetPasswordWithEmail requires the stored email and replaces the password', () async {
    SharedPreferences.setMockInitialValues({});
    final store = AccountStore(await SharedPreferences.getInstance(), iterations: 25);
    await store.createAccount(email: 'owner@example.com', name: 'Owner', password: 'password123');
    final oldHash = store.loadAccount()!.passwordHash;
    await store.signOut();
    await expectLater(
      store.resetPasswordWithEmail(email: 'other@example.com', newPassword: 'newpass456'),
      throwsA(isA<AuthException>()),
    );
    await expectLater(
      store.resetPasswordWithEmail(email: 'owner@example.com', newPassword: 'short'),
      throwsA(isA<AuthException>()),
    );
    expect(store.isSignedIn, isFalse);
    final updated = await store.resetPasswordWithEmail(email: '  OWNER@example.com ', newPassword: 'newpass456');
    expect(updated.email, 'owner@example.com');
    expect(updated.name, 'Owner');
    expect(updated.passwordHash, isNot(oldHash));
    expect(updated.passwordHash.contains('newpass456'), isFalse);
    expect(store.isSignedIn, isTrue);
    await store.signOut();
    await expectLater(
      store.signIn(email: 'owner@example.com', password: 'password123'),
      throwsA(isA<AuthException>()),
    );
    final signed = await store.signIn(email: 'owner@example.com', password: 'newpass456');
    expect(signed.email, 'owner@example.com');
  });

  test('AppState.resetPasswordWithEmail rejects wrong email, resets and signs in', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts);
    await state.createAccount(email: 'owner@example.com', name: 'Owner', password: 'password123');
    await state.signOut();
    expect(state.signedIn, isFalse);
    await expectLater(
      state.resetPasswordWithEmail(email: 'wrong@example.com', newPassword: 'newpass456'),
      throwsA(isA<AuthException>()),
    );
    expect(state.signedIn, isFalse);
    await state.resetPasswordWithEmail(email: 'owner@example.com', newPassword: 'newpass456');
    expect(state.signedIn, isTrue);
    expect(state.account?.email, 'owner@example.com');
    await state.signOut();
    await expectLater(
      state.signIn(email: 'owner@example.com', password: 'password123'),
      throwsA(isA<AuthException>()),
    );
    await state.signIn(email: 'owner@example.com', password: 'newpass456');
    expect(state.signedIn, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    state.dispose();
  });

  test('relockOnBackground defaults on and round-trips off', () {
    expect(const AppSettings().relockOnBackground, isTrue);
    expect(const AppSettings().toJson()['relockOnBackground'], isTrue);
    final off = AppSettings.fromJson(const AppSettings(relockOnBackground: false).toJson());
    expect(off.relockOnBackground, isFalse);
    expect(AppSettings.fromJson(const {}).relockOnBackground, isTrue);
  });
}
