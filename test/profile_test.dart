import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/profile_pin.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';
import 'package:vela/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('profiles storage', () {
    late SharedPreferences prefs;
    late Storage storage;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      storage = Storage(prefs);
    });

    test('Profile json round-trips', () {
      const p = Profile(id: 'p1', name: 'Kids', createdAt: 123);
      final parsed = Profile.fromJson(p.toJson());
      expect(parsed.id, 'p1');
      expect(parsed.name, 'Kids');
      expect(parsed.createdAt, 123);
      expect(p.copyWith(name: 'Little Ones').name, 'Little Ones');
      expect(p.copyWith(name: 'Little Ones').id, 'p1');
      expect(Profile.fromJson({'id': '', 'name': 'X'}).id, isEmpty);
    });

    test('default profile uses legacy keys; extra profiles are isolated under suffixed keys', () async {
      const movie = MediaItem(id: 'vela-orbit', type: 'movie', name: 'The Quiet Orbit');
      await storage.saveLibrary([movie]);
      expect(prefs.getString('vela.library.v1'), isNotNull);
      expect(storage.loadLibrary().map((e) => e.id), ['vela-orbit']);
      expect(storage.loadLibrary(profileId: 'p_kids'), isEmpty);

      await storage.saveLibrary(const [], profileId: 'p_kids');
      expect(prefs.getString('vela.library.v1.p_kids'), '[]');
      expect(prefs.getString('vela.library.v1'), contains('vela-orbit'));

      await storage.saveSettings(const AppSettings(accent: 'ocean', autoplayNext: false), profileId: 'p_kids');
      await storage.saveChannelFavorites(['ch1'], profileId: 'p_kids');
      const entry = ProgressEntry(item: movie, positionMs: 1000, durationMs: 5000, updatedAt: 7);
      await storage.saveProgress({'movie:vela-orbit': entry}, profileId: 'p_kids');

      expect(storage.loadSettings().accent, 'ember');
      expect(storage.loadSettings(profileId: 'p_kids').accent, 'ocean');
      expect(storage.loadSettings(profileId: 'p_kids').autoplayNext, isFalse);
      expect(storage.loadChannelFavorites(), isEmpty);
      expect(storage.loadChannelFavorites(profileId: 'p_kids'), ['ch1']);
      expect(storage.loadProgress(), isEmpty);
      expect(storage.loadProgress(profileId: 'p_kids')['movie:vela-orbit']?.positionMs, 1000);
    });

    test('profiles list, active id, removal and clearUserData cleanup', () async {
      const profiles = [
        Profile(id: Profile.defaultId, name: 'Main', createdAt: 1),
        Profile(id: 'p_kids', name: 'Kids', createdAt: 2),
      ];
      await storage.saveProfiles(profiles);
      await storage.saveActiveProfileId('p_kids');
      final reopened = Storage(await SharedPreferences.getInstance());
      expect(reopened.loadProfiles().map((p) => p.name).toList(), ['Main', 'Kids']);
      expect(reopened.loadActiveProfileId(), 'p_kids');

      await reopened.saveLibrary(const [MediaItem(id: 'x', type: 'movie', name: 'X')], profileId: 'p_kids');
      await reopened.removeProfileData('p_kids');
      expect(reopened.loadLibrary(profileId: 'p_kids'), isEmpty);
      expect(reopened.loadProfiles(), hasLength(2));

      await reopened.saveSettings(const AppSettings(accent: 'rose'), profileId: 'p_kids');
      await reopened.saveLibrary(const [MediaItem(id: 'x', type: 'movie', name: 'X')]);
      await reopened.saveProgress({}, profileId: 'p_kids');
      await reopened.saveChannelFavorites(['a'], profileId: 'p_kids');
      await reopened.clearUserData();
      expect(reopened.loadProfiles(), isEmpty);
      expect(reopened.loadActiveProfileId(), isNull);
      final leftovers = prefs.getKeys().where((k) =>
          k.startsWith('vela.library.v1') ||
          k.startsWith('vela.progress.v1') ||
          k.startsWith('vela.settings.v1') ||
          k.startsWith('vela.iptv.favorites.v1')).toList();
      expect(leftovers, isEmpty);
    });
  });

  group('AppState profiles', () {
    test('add / switch / rename / delete keeps library, history, favourites and settings per profile', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final accounts = AccountStore(prefs, iterations: 25);
      await accounts.createAccount(email: 'p@example.com', name: 'Tester', password: 'password123');
      final state = AppState(Storage(prefs), accounts);
      await state.init();

      expect(state.profiles.single.id, Profile.defaultId);
      expect(state.activeProfile.name, 'Main');

      const mainMovie = MediaItem(id: 'vela-orbit', type: 'movie', name: 'The Quiet Orbit');
      await state.addToLibrary(mainMovie);
      await state.setAccent('ocean');

      final kids = await state.addProfile('  Kids  ');
      expect(kids?.name, 'Kids');
      expect(state.profiles.length, 2);
      expect(state.activeProfileId, kids!.id);
      expect(state.library, isEmpty);
      expect(state.settings.accent, 'ember');
      expect(VelaColors.activeAccent.id, 'ember');

      const kidsMovie = MediaItem(id: 'vela-kids', type: 'movie', name: 'Kids Film');
      await state.addToLibrary(kidsMovie);
      await state.setAccent('violet');
      await state.setAutoplayNext(false);
      await state.toggleFavoriteChannel('ch-1');
      await state.recordProgress(kidsMovie, 1000, 5000);
      expect(VelaColors.activeAccent.id, 'violet');

      await state.switchProfile(Profile.defaultId);
      expect(state.activeProfile.name, 'Main');
      expect(state.library.map((e) => e.id), ['vela-orbit']);
      expect(state.settings.accent, 'ocean');
      expect(state.settings.autoplayNext, isTrue);
      expect(state.isFavoriteChannel('ch-1'), isFalse);
      expect(state.history, isEmpty);
      expect(VelaColors.activeAccent.id, 'ocean');

      await state.switchProfile(kids.id);
      expect(state.library.map((e) => e.id), ['vela-kids']);
      expect(state.settings.accent, 'violet');
      expect(state.settings.autoplayNext, isFalse);
      expect(state.isFavoriteChannel('ch-1'), isTrue);
      expect(state.history, hasLength(1));

      // Fresh AppState over the same prefs: profiles, active profile and that
      // profile's data are restored.
      final reopened = AppState(Storage(await SharedPreferences.getInstance()), accounts);
      await reopened.init();
      expect(reopened.profiles.map((p) => p.name).toList(), ['Main', 'Kids']);
      expect(reopened.activeProfileId, kids.id);
      expect(reopened.settings.accent, 'violet');
      expect(reopened.library.map((e) => e.id), ['vela-kids']);

      // Non-Main profiles cannot rename/delete/add profiles.
      expect(reopened.canManageProfiles, isFalse);
      await reopened.renameProfile(kids.id, 'Nope');
      expect(reopened.profiles.firstWhere((p) => p.id == kids.id).name, 'Kids');
      await reopened.deleteProfile(kids.id);
      expect(reopened.profiles.length, 2);

      // Back in Main (owner): rename and delete are allowed for other profiles.
      expect(await reopened.switchProfile(Profile.defaultId), isTrue);
      expect(reopened.canManageProfiles, isTrue);
      await reopened.renameProfile(kids.id, 'Little Ones');
      expect(reopened.profiles.firstWhere((p) => p.id == kids.id).name, 'Little Ones');

      await reopened.deleteProfile(kids.id);
      expect(reopened.profiles.map((p) => p.name).toList(), ['Main']);
      expect(reopened.activeProfileId, Profile.defaultId);
      expect(reopened.library.map((e) => e.id), ['vela-orbit']);
      expect(VelaColors.activeAccent.id, 'ocean');
      expect(prefs.getString('vela.library.v1.${kids.id}'), isNull);

      // The Main owner can never be deleted, and blank names are ignored.
      await reopened.deleteProfile(Profile.defaultId);
      expect(reopened.profiles.length, 1);
      expect(await reopened.addProfile('   '), isNull);
      expect(reopened.profiles.length, 1);

      state.dispose();
      reopened.dispose();
    });
  });

  group('profile PIN', () {
    test('validates 4-digit PINs and hashes with a per-salt PBKDF2 hash', () async {
      expect(isValidProfilePin('1234'), isTrue);
      expect(isValidProfilePin('0000'), isTrue);
      expect(isValidProfilePin('123'), isFalse);
      expect(isValidProfilePin('12345'), isFalse);
      expect(isValidProfilePin('12a4'), isFalse);
      expect(isValidProfilePin(' 1234'), isFalse);

      final saltA = generateProfilePinSalt();
      final saltB = generateProfilePinSalt();
      expect(saltA, isNot(saltB));
      final hashA = await hashProfilePin('2468', saltA);
      expect(hashA, isNot(contains('2468')));
      expect(await hashProfilePin('2468', saltA), hashA);
      expect(await hashProfilePin('2468', saltB), isNot(hashA));
      expect(await verifyProfilePin('2468', salt: saltA, hash: hashA), isTrue);
      expect(await verifyProfilePin('1357', salt: saltA, hash: hashA), isFalse);
      expect(await verifyProfilePin('2468', salt: '', hash: hashA), isFalse);
      expect(await verifyProfilePin('2468', salt: saltA, hash: ''), isFalse);
      expect(await verifyProfilePin('12', salt: saltA, hash: hashA), isFalse);
    });

    test('Profile with a PIN round-trips through JSON and clears the PIN with empty strings', () async {
      final salt = generateProfilePinSalt();
      final hash = await hashProfilePin('2468', salt);
      final locked = Profile(id: 'kids', name: 'Kids', createdAt: 5, pinSalt: salt, pinHash: hash);
      expect(locked.hasPin, isTrue);
      final parsed = Profile.fromJson(locked.toJson());
      expect(parsed.hasPin, isTrue);
      expect(parsed.pinSalt, salt);
      expect(parsed.pinHash, hash);
      final renamed = parsed.copyWith(name: 'Little Ones');
      expect(renamed.name, 'Little Ones');
      expect(renamed.pinHash, hash);
      final unlocked = parsed.copyWith(pinSalt: '', pinHash: '');
      expect(unlocked.hasPin, isFalse);
      expect(unlocked.toJson().containsKey('pinHash'), isFalse);
      expect(const Profile(id: 'main', name: 'Main', createdAt: 0).hasPin, isFalse);
    });

    test('only Main manages profiles/PINs and can reset any PIN without the old one', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final accounts = AccountStore(prefs, iterations: 25);
      await accounts.createAccount(email: 'pin@example.com', name: 'Tester', password: 'password123');
      final state = AppState(Storage(prefs), accounts);
      await state.init();

      // Adding a profile from Main is allowed and switches to the new profile.
      final kids = await state.addProfile('Kids');
      expect(kids, isNotNull);
      expect(state.activeProfileId, kids!.id);
      expect(state.canManageProfiles, isFalse);

      // Kids (not Main) cannot manage PINs or profiles at all — not even its own.
      expect(await state.setProfilePin(kids.id, '2468'), isFalse);
      expect(await state.removeProfilePin(kids.id), isFalse);
      expect(await state.addProfile('Teens'), isNull);
      await state.renameProfile(kids.id, 'Nope');
      expect(state.profiles.firstWhere((p) => p.id == kids.id).name, 'Kids');
      await state.deleteProfile(kids.id);
      expect(state.profiles.length, 2);
      expect(state.profiles.firstWhere((p) => p.id == kids.id).hasPin, isFalse);

      // Back in Main (owner): invalid input rejected, PIN set on Kids.
      expect(await state.switchProfile(Profile.defaultId), isTrue);
      expect(state.canManageProfiles, isTrue);
      expect(await state.setProfilePin(kids.id, '12'), isFalse);
      expect(await state.setProfilePin('missing', '1234'), isFalse);
      expect(await state.setProfilePin(kids.id, '2468'), isTrue);
      expect(state.profiles.firstWhere((p) => p.id == kids.id).hasPin, isTrue);
      expect(state.profiles.firstWhere((p) => p.id == kids.id).pinHash.contains('2468'), isFalse);

      // Switching to a locked profile always requires the correct PIN.
      expect(await state.switchProfile(kids.id), isFalse);
      expect(await state.switchProfile(kids.id, pin: '0000'), isFalse);
      expect(state.activeProfileId, Profile.defaultId);
      expect(await state.switchProfile(kids.id, pin: '2468'), isTrue);
      expect(state.activeProfileId, kids.id);
      expect(state.canManageProfiles, isFalse);

      // Reset/remove must be done from Main and do not require the old PIN.
      expect(await state.setProfilePin(kids.id, '9999'), isFalse);
      expect(await state.removeProfilePin(kids.id), isFalse);
      expect(await state.switchProfile(Profile.defaultId), isTrue);
      expect(await state.setProfilePin(kids.id, '9999'), isTrue);
      expect(await state.switchProfile(kids.id, pin: '2468'), isFalse); // old PIN no longer works
      expect(await state.switchProfile(kids.id, pin: '9999'), isTrue);
      expect(await state.switchProfile(Profile.defaultId), isTrue);
      expect(await state.removeProfilePin(kids.id), isTrue);
      expect(state.profiles.firstWhere((p) => p.id == kids.id).hasPin, isFalse);

      // Main owner profile can't be deleted even with other profiles present.
      await state.deleteProfile(Profile.defaultId);
      expect(state.profiles.map((p) => p.id).toList(), [Profile.defaultId, kids.id]);

      // Locking Main: a relaunch starts locked, and nothing can be managed while locked.
      expect(await state.setProfilePin(Profile.defaultId, '1357'), isTrue);
      final reopened = AppState(Storage(await SharedPreferences.getInstance()), accounts);
      await reopened.init();
      expect(reopened.activeProfileId, Profile.defaultId);
      expect(reopened.isActiveProfileLocked, isTrue);
      expect(reopened.canManageProfiles, isFalse);
      expect(await reopened.setProfilePin(kids.id, '1111'), isFalse);
      expect(await reopened.removeProfilePin(Profile.defaultId), isFalse);
      expect(await reopened.addProfile('Teens'), isNull);
      expect(await reopened.unlockProfile('1111'), isFalse);
      expect(reopened.isActiveProfileLocked, isTrue);
      expect(await reopened.unlockProfile('1357'), isTrue);
      expect(reopened.isActiveProfileLocked, isFalse);
      expect(reopened.canManageProfiles, isTrue);
      expect(await reopened.removeProfilePin(Profile.defaultId), isTrue);

      // Owner can rename and delete Kids afterwards.
      await reopened.renameProfile(kids.id, 'Little Ones');
      expect(reopened.profiles.firstWhere((p) => p.id == kids.id).name, 'Little Ones');
      await reopened.deleteProfile(kids.id);
      expect(reopened.profiles.map((p) => p.id).toList(), [Profile.defaultId]);

      state.dispose();
      reopened.dispose();
    });
  });

    test('Main PIN can be recovered with the account password; non-Main cannot', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final accounts = AccountStore(prefs, iterations: 25);
      await accounts.createAccount(email: 'recover@example.com', name: 'Tester', password: 'password123');
      final state = AppState(Storage(prefs), accounts);
      await state.init();

      final kids = await state.addProfile('Kids');
      expect(await state.switchProfile(Profile.defaultId), isTrue);
      expect(await state.setProfilePin(kids!.id, '2468'), isTrue);
      expect(await state.setProfilePin(Profile.defaultId, '1357'), isTrue);
      final beforeHash = state.profiles.firstWhere((p) => p.id == Profile.defaultId).pinHash;

      // Relaunch on Main: lock gate shown, recovery offered.
      final locked = AppState(Storage(await SharedPreferences.getInstance()), accounts);
      await locked.init();
      expect(locked.activeProfileId, Profile.defaultId);
      expect(locked.isActiveProfileLocked, isTrue);
      expect(locked.canRecoverMainPin, isTrue);

      // Wrong account password / invalid new PIN are rejected and it stays locked.
      expect(await locked.resetMainPinWithPassword(accountPassword: 'wrongpass', newPin: '9999'), isFalse);
      expect(await locked.resetMainPinWithPassword(accountPassword: 'password123', newPin: '12'), isFalse);
      expect(locked.isActiveProfileLocked, isTrue);
      expect(await locked.resetMainPinWithPassword(accountPassword: 'password123', newPin: '9999'), isTrue);
      expect(locked.isActiveProfileLocked, isFalse);
      expect(locked.canRecoverMainPin, isFalse);
      final afterHash = locked.profiles.firstWhere((p) => p.id == Profile.defaultId).pinHash;
      expect(afterHash, isNot(beforeHash));
      expect(afterHash.contains('9999'), isFalse);

      // Old Main PIN no longer works; the new PIN does on a fresh launch.
      final relocked = AppState(Storage(await SharedPreferences.getInstance()), accounts);
      await relocked.init();
      expect(relocked.isActiveProfileLocked, isTrue);
      expect(await relocked.unlockProfile('1357'), isFalse);
      expect(relocked.isActiveProfileLocked, isTrue);
      expect(await relocked.unlockProfile('9999'), isTrue);
      expect(relocked.isActiveProfileLocked, isFalse);

      // A locked non-Main profile cannot be recovered with the account password.
      expect(await relocked.switchProfile(kids.id, pin: '2468'), isTrue);
      final kidsLocked = AppState(Storage(await SharedPreferences.getInstance()), accounts);
      await kidsLocked.init();
      expect(kidsLocked.activeProfileId, kids.id);
      expect(kidsLocked.isActiveProfileLocked, isTrue);
      expect(kidsLocked.canRecoverMainPin, isFalse);
      expect(await kidsLocked.resetMainPinWithPassword(accountPassword: 'password123', newPin: '1111'), isFalse);
      expect(kidsLocked.isActiveProfileLocked, isTrue);
      expect(await kidsLocked.unlockProfile('1111'), isFalse);
      expect(await kidsLocked.unlockProfile('2468'), isTrue);

      state.dispose();
      locked.dispose();
      relocked.dispose();
      kidsLocked.dispose();
    });

    test('forgot-PIN routing: non-Main lock gate moves to Main; Main email recovery resets password + PIN', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final accounts = AccountStore(prefs, iterations: 25);
      await accounts.createAccount(email: 'recover2@example.com', name: 'Owner', password: 'password123');
      final state = AppState(Storage(prefs), accounts);
      await state.init();

      // Kids active; Main has no PIN -> going to Main lands unlocked.
      final kids = await state.addProfile('Kids');
      expect(kids, isNotNull);
      expect(state.canManageProfiles, isFalse);
      expect(await state.switchToMainForRecovery(), isTrue);
      expect(state.activeProfileId, Profile.defaultId);
      expect(state.isActiveProfileLocked, isFalse);

      // Lock both profiles (Main owner sets pins).
      expect(await state.setProfilePin(kids!.id, '2468'), isTrue);
      expect(await state.setProfilePin(Profile.defaultId, '1357'), isTrue);
      expect(await state.switchProfile(kids.id, pin: '2468'), isTrue);

      // Relaunch on locked Kids.
      final kidsLocked = AppState(Storage(await SharedPreferences.getInstance()), accounts);
      await kidsLocked.init();
      expect(kidsLocked.activeProfileId, kids.id);
      expect(kidsLocked.isActiveProfileLocked, isTrue);

      // Email recovery is refused on a non-Main lock gate and changes nothing.
      await expectLater(
        kidsLocked.recoverMainAccessWithEmail(email: 'recover2@example.com', newAccountPassword: 'newpass456', newPin: '1111'),
        throwsA(isA<AuthException>()),
      );
      expect(accounts.verifyPassword('password123'), isTrue);
      expect(accounts.verifyPassword('newpass456'), isFalse);

      // The non-Main lock gate can move to Main's lock gate (Main stays locked by its PIN).
      expect(await kidsLocked.switchToMainForRecovery(), isTrue);
      expect(kidsLocked.activeProfileId, Profile.defaultId);
      expect(kidsLocked.isActiveProfileLocked, isTrue);
      expect(kidsLocked.canRecoverMainPin, isTrue);

      // Main email recovery: wrong email / invalid PIN rejected, nothing changes.
      await expectLater(
        kidsLocked.recoverMainAccessWithEmail(email: 'wrong@example.com', newAccountPassword: 'newpass456', newPin: '2468'),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        kidsLocked.recoverMainAccessWithEmail(email: 'recover2@example.com', newAccountPassword: 'newpass456', newPin: '12'),
        throwsA(isA<AuthException>()),
      );
      expect(kidsLocked.isActiveProfileLocked, isTrue);
      expect(accounts.verifyPassword('password123'), isTrue);

      // Correct email + new password + new PIN resets both and unlocks Main.
      await kidsLocked.recoverMainAccessWithEmail(email: 'RECOVER2@example.com', newAccountPassword: 'newpass456', newPin: '2468');
      expect(kidsLocked.isActiveProfileLocked, isFalse);
      expect(kidsLocked.account?.email, 'recover2@example.com');
      expect(kidsLocked.account?.name, 'Owner');
      expect(accounts.verifyPassword('password123'), isFalse);
      expect(accounts.verifyPassword('newpass456'), isTrue);

      // Fresh launch on Main: old PIN fails, new PIN unlocks; account has the new password.
      final relocked = AppState(Storage(await SharedPreferences.getInstance()), accounts);
      await relocked.init();
      expect(relocked.activeProfileId, Profile.defaultId);
      expect(relocked.isActiveProfileLocked, isTrue);
      expect(await relocked.unlockProfile('1357'), isFalse);
      expect(await relocked.unlockProfile('2468'), isTrue);
      expect(relocked.isActiveProfileLocked, isFalse);

      state.dispose();
      kidsLocked.dispose();
      relocked.dispose();
    });

    test('new PINs use 50k PBKDF2 iterations while legacy 10k PINs still verify', () async {
      expect(kProfilePinIterations, 50000);
      expect(kLegacyProfilePinIterations, 10000);
      final salt = generateProfilePinSalt();
      final legacyHash = await hashProfilePin('1357', salt, iterations: kLegacyProfilePinIterations);
      final legacy = Profile(id: 'kids', name: 'Kids', createdAt: 1, pinSalt: salt, pinHash: legacyHash);
      expect(legacy.pinIterations, 10000);
      final legacyFromJson = Profile.fromJson({'id': 'kids', 'name': 'Kids', 'createdAt': 1, 'pinSalt': salt, 'pinHash': legacyHash});
      expect(legacyFromJson.pinIterations, 10000);
      expect(await verifyProfilePin('1357', salt: salt, hash: legacyHash, iterations: legacy.pinIterations), isTrue);
      expect(await verifyProfilePin('1357', salt: salt, hash: legacyHash), isFalse); // 50k does not match a 10k hash
      final newHash = await hashProfilePin('2468', salt);
      final modern = legacy.copyWith(pinSalt: salt, pinHash: newHash, pinIterations: kProfilePinIterations);
      expect(modern.pinIterations, 50000);
      expect(Profile.fromJson(modern.toJson()).pinIterations, 50000);
      expect(await verifyProfilePin('2468', salt: salt, hash: newHash, iterations: modern.pinIterations), isTrue);
    });

    test('wrong PIN attempts hit a cooldown after the limit; expiry, success and reset clear it', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final accounts = AccountStore(prefs, iterations: 25);
      await accounts.createAccount(email: 'guard@example.com', name: 'Owner', password: 'password123');
      final state = AppState(Storage(prefs), accounts, pinMaxAttempts: 3, pinCooldown: const Duration(milliseconds: 800));
      await state.init();
      final kids = await state.addProfile('Kids');
      expect(await state.switchProfile(Profile.defaultId), isTrue);
      expect(await state.setProfilePin(kids!.id, '2468'), isTrue);
      expect(state.profiles.firstWhere((p) => p.id == kids.id).pinIterations, kProfilePinIterations);

      // Two wrong attempts leave one try, then a correct PIN clears the failures.
      expect(await state.switchProfile(kids.id, pin: '0000'), isFalse);
      expect(state.pinAttemptsLeft(kids.id), 2);
      expect(await state.switchProfile(kids.id, pin: '1111'), isFalse);
      expect(state.pinAttemptsLeft(kids.id), 1);
      expect(await state.switchProfile(kids.id, pin: '2468'), isTrue);
      expect(state.pinAttemptsLeft(kids.id), 3);
      expect(state.pinCooldownRemaining(kids.id), 0);

      // Three wrong attempts start the cooldown; even the right PIN is refused meanwhile.
      expect(await state.switchProfile(Profile.defaultId), isTrue);
      for (var i = 0; i < 3; i++) {
        expect(await state.switchProfile(kids.id, pin: '0000'), isFalse);
      }
      expect(state.pinCooldownRemaining(kids.id), greaterThan(0));
      expect(state.pinAttemptsLeft(kids.id), 3);
      expect(await state.switchProfile(kids.id, pin: '2468'), isFalse);

      // Cooldown persists across a fresh AppState.
      final fresh = AppState(Storage(await SharedPreferences.getInstance()), accounts);
      await fresh.init();
      expect(fresh.pinCooldownRemaining(kids.id), greaterThan(0));
      expect(await fresh.switchProfile(kids.id, pin: '2468'), isFalse);

      // After the cooldown expires the right PIN works again.
      await Future<void>.delayed(const Duration(milliseconds: 950));
      expect(state.pinCooldownRemaining(kids.id), 0);
      expect(await state.switchProfile(kids.id, pin: '2468'), isTrue);
      expect(state.activeProfileId, kids.id);

      // Owner reset clears a cooldown too.
      expect(await state.switchProfile(Profile.defaultId), isTrue);
      for (var i = 0; i < 3; i++) {
        expect(await state.switchProfile(kids.id, pin: '0000'), isFalse);
      }
      expect(state.pinCooldownRemaining(kids.id), greaterThan(0));
      expect(await state.setProfilePin(kids.id, '1357'), isTrue);
      expect(state.pinCooldownRemaining(kids.id), 0);
      expect(await state.switchProfile(kids.id, pin: '1357'), isTrue);

      state.dispose();
      fresh.dispose();
    });

    test('background pause re-locks a PIN-locked active profile (configurable)', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final accounts = AccountStore(prefs, iterations: 25);
      await accounts.createAccount(email: 'lockbg@example.com', name: 'Owner', password: 'password123');
      final state = AppState(Storage(prefs), accounts);
      await state.init();
      final kids = await state.addProfile('Kids');
      expect(await state.switchProfile(Profile.defaultId), isTrue);
      expect(await state.setProfilePin(kids!.id, '2468'), isTrue);
      expect(await state.switchProfile(kids.id, pin: '2468'), isTrue);
      expect(state.isActiveProfileLocked, isFalse);

      // Leaving the app re-locks Kids; unlocking again works.
      state.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(state.isActiveProfileLocked, isTrue);
      expect(await state.unlockProfile('2468'), isTrue);
      expect(state.isActiveProfileLocked, isFalse);

      // The profile can turn re-lock off for itself.
      expect(state.settings.relockOnBackground, isTrue);
      await state.setRelockOnBackground(false);
      expect(state.settings.relockOnBackground, isFalse);
      state.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(state.isActiveProfileLocked, isFalse);
      state.dispose();
    });
}
