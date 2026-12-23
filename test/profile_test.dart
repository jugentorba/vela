import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

      await reopened.renameProfile(kids.id, 'Little Ones');
      expect(reopened.activeProfile.name, 'Little Ones');

      await reopened.deleteProfile(kids.id);
      expect(reopened.profiles.map((p) => p.name).toList(), ['Main']);
      expect(reopened.activeProfileId, Profile.defaultId);
      expect(reopened.library.map((e) => e.id), ['vela-orbit']);
      expect(VelaColors.activeAccent.id, 'ocean');
      expect(prefs.getString('vela.library.v1.${kids.id}'), isNull);

      // The last remaining profile cannot be deleted, and blank names are ignored.
      await reopened.deleteProfile(Profile.defaultId);
      expect(reopened.profiles.length, 1);
      expect(await reopened.addProfile('   '), isNull);
      expect(reopened.profiles.length, 1);

      state.dispose();
      reopened.dispose();
    });
  });
}
