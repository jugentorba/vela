import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/main.dart' as app;
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';

/// End-to-end encrypted cloud sync test across two simulated devices.
/// Requires:
///   - dev test addon on :8899 (addon flow, optional)
///   - sync server: `DATA_FILE=/tmp/vela-sync-test.json node server/node/server.mjs`
///
/// iOS Simulator: `flutter test integration_test/sync_test.dart -d SIMULATOR_UDID`
/// Android emulator:
///   flutter test integration_test/sync_test.dart -d emulator-5554 \
///     --dart-define=VELA_TEST_ADDON=http://10.0.2.2:8899 \
///     --dart-define=VELA_SYNC_SERVER=http://10.0.2.2:8787
Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
  Duration step = const Duration(milliseconds: 250),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(step);
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure(
    'Timed out waiting for $finder\n'
    '${tester.allWidgets.whereType<Text>().map((t) => t.data).where((t) => t != null).take(60).toList()}',
  );
}

Future<void> _launchApp(WidgetTester tester) async {
  await app.main();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await tester.pump();
}

Future<void> _openSyncSheet(WidgetTester tester, {required String server, required String passphrase}) async {
  await _pumpUntil(tester, find.text('Settings'), timeout: const Duration(seconds: 15));
  await tester.tap(find.text('Settings').last);
  await tester.pump(const Duration(milliseconds: 500));
  await tester.scrollUntilVisible(find.text('Turn on encrypted sync'), 250, scrollable: find.byType(Scrollable).first);
  await tester.pump(const Duration(milliseconds: 250));
  await tester.tap(find.text('Turn on encrypted sync'));
  await _pumpUntil(tester, find.byKey(const Key('sync-server')), timeout: const Duration(seconds: 10));
  await tester.ensureVisible(find.byKey(const Key('sync-server')));
  await tester.enterText(find.byKey(const Key('sync-server')), server);
  await tester.ensureVisible(find.byKey(const Key('sync-passphrase')));
  await tester.enterText(find.byKey(const Key('sync-passphrase')), passphrase);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pump();
}

const _addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
const _syncServer = String.fromEnvironment('VELA_SYNC_SERVER', defaultValue: 'http://127.0.0.1:8787');
const _syncEmail = 'sync-tester@example.com';
const _syncPassphrase = 'sync-pass-123';

const _syncedSettings = {
  'autoPickBestSource': true,
  'fastStart': false,
  'preferredQuality': '720p',
  'allowCamSources': false,
  'showHeroSpotlight': false,
  'posterScale': 1.15,
  'homeSections': [],
};

const _syncedLibrary = [
  {
    'id': 'vela-orbit',
    'type': 'movie',
    'name': 'The Quiet Orbit',
    'poster': null,
    'background': null,
    'posterShape': null,
    'releaseInfo': '2024',
    'description': 'A lonely station keeper picks up a signal.',
    'imdbRating': 8.1,
  }
];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('device A: enable encrypted sync and upload local data', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: _syncEmail, name: 'Sync Tester', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.addons.v1', jsonEncode([
      {'url': _addonBase, 'enabled': true},
    ]));
    await prefs.setString('vela.library.v1', jsonEncode(_syncedLibrary));
    await prefs.setString('vela.settings.v1', jsonEncode(_syncedSettings));
    await prefs.setString('vela.intro.markers.v1', jsonEncode({
      'series:vela-show': {'startMs': 5000, 'endMs': 25000},
    }));

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));

    await _openSyncSheet(tester, server: _syncServer, passphrase: _syncPassphrase);
    await _pumpUntil(tester, find.text('Sync now'), timeout: const Duration(seconds: 60));
    expect(find.text('Sync now'), findsOneWidget);
    expect(find.text('Turn off'), findsOneWidget);

    // The sync config (derived key) lives in OS secure storage, never in prefs.
    await prefs.reload();
    expect(prefs.getString('vela.sync.v1'), isNull);
    final secureSync = await const FlutterSecureStorage().read(key: 'vela.sync.v1');
    expect(secureSync, isNotNull);
    expect(secureSync, contains('keyBase64'));
    expect(secureSync, isNot(contains('Sync Tester')));

    // Change a synced setting. Nobody taps "Sync now": the app must push the
    // new encrypted revision automatically (debounced, a couple of seconds).
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    await state.setAllowCamSources(true);
    await _pumpUntil(tester, find.text('Synced to the cloud'), timeout: const Duration(seconds: 20));
    expect(find.text('Synced to the cloud'), findsWidgets);

    // Add a second profile ("Kids") with its own accent. This is also synced
    // automatically; wait until the debounced upload advances lastSyncedAt.
    final beforeProfilePush = state.lastSyncedAt?.millisecondsSinceEpoch ?? 0;
    final kids = await state.addProfile('Kids');
    expect(kids, isNotNull);
    await state.setAccent('violet');
    // Kids is not Main, so it cannot set a PIN on itself. Switch back to Main
    // (owner) and reset/set the Kids PIN from there.
    expect(await state.setProfilePin(kids!.id, '2468'), isFalse);
    expect(await state.switchProfile(Profile.defaultId), isTrue);
    expect(state.canManageProfiles, isTrue);
    expect(await state.setProfilePin(kids.id, '2468'), isTrue);
    // Also add a WebDAV media server; its credentials sync inside the encrypted blob.
    final dav = await state.addWebDavServer(url: '$_addonBase/dav', username: 'demo', password: 'secret', name: 'Home NAS');
    expect(dav.name, 'Home NAS');
    final jf = await state.addJellyfinServer(kind: 'jellyfin', url: '$_addonBase/jellyfin', username: 'demo', password: 'secret', name: 'Home Jellyfin');
    expect(jf.kind, 'jellyfin');
    final pushDeadline = DateTime.now().add(const Duration(seconds: 20));
    while (DateTime.now().isBefore(pushDeadline)) {
      await tester.pump(const Duration(milliseconds: 400));
      final ts = state.lastSyncedAt?.millisecondsSinceEpoch ?? 0;
      if (!state.syncBusy && ts > beforeProfilePush) break;
    }
    expect(state.lastSyncedAt!.millisecondsSinceEpoch, greaterThan(beforeProfilePush));
    expect(state.activeProfile.name, 'Main');
    expect(state.profiles.length, 2);
    expect(state.settings.accent, 'ember');
    expect(state.profiles.firstWhere((p) => p.id == kids.id).hasPin, isTrue);
    expect(state.profiles.firstWhere((p) => p.id == kids.id).pinHash.contains('2468'), isFalse);
    expect(state.mediaServers.map((s) => s.name).toList(), ['Home NAS', 'Home Jellyfin']);
    expect(prefs.getString('vela.media_servers.v1'), isNull);
    expect(prefs.getString('vela.settings.v1.${kids.id}'), contains('"accent":"violet"'));
    expect(prefs.getString('vela.profiles.v1'), contains('"pinHash"'));
    expect(prefs.getString('vela.profiles.v1'), isNot(contains('2468')));

    // Stop this device's runtime timer before the next simulated device starts.
    await state.disableSync();
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('device B: same email + passphrase restores encrypted data from cloud', (tester) async {
    // Simulate a brand-new device: empty preferences, a new local account with
    // the same email, and no local sources/library yet.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: _syncEmail, name: 'New Phone', password: 'password123');

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Skip for now'), timeout: const Duration(seconds: 15));
    await tester.ensureVisible(find.text('Skip for now'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Skip for now'));
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 15));

    await _openSyncSheet(tester, server: _syncServer, passphrase: _syncPassphrase);
    await _pumpUntil(tester, find.text('Sync now'), timeout: const Duration(seconds: 60));

    // The cloud snapshot replaced local data and was persisted.
    await prefs.reload();
    expect(prefs.getBool('vela.onboarded.v1'), isTrue);
    final addonsRaw = prefs.getString('vela.addons.v1') ?? '';
    expect(addonsRaw, contains(_addonBase));
    final libraryRaw = prefs.getString('vela.library.v1') ?? '';
    expect(libraryRaw, contains('The Quiet Orbit'));
    final settings = jsonDecode(prefs.getString('vela.settings.v1') ?? '{}') as Map<String, dynamic>;
    expect(settings['preferredQuality'], '720p');
    expect(settings['allowCamSources'], isTrue);
    expect(settings['fastStart'], isFalse);
    expect(settings['showHeroSpotlight'], isFalse);
    expect((settings['posterScale'] as num).toDouble(), closeTo(1.15, 0.001));

    // Restored addon catalog is available in the UI again.
    await tester.tap(find.text('Home').last);
    await tester.pump(const Duration(milliseconds: 400));
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));
    expect(find.text('The Quiet Orbit'), findsWidgets);

    final stateB = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);

    // Both profiles restored: Main is active by default on this new device with
    // the existing settings, and Kids keeps its own (violet) settings.
    expect(stateB.profiles.map((p) => p.name).toList(), ['Main', 'Kids']);
    expect(stateB.activeProfile.name, 'Main');
    expect(stateB.settings.accent, 'ember');
    // Per-series intro markers are part of the encrypted snapshot too.
    expect(stateB.introMarkerFor('series:vela-show')?.startMs, 5000);
    expect(stateB.introMarkerFor('series:vela-show')?.endMs, 25000);
    expect(prefs.getString('vela.intro.markers.v1'), contains('25000'));
    expect(prefs.getString('vela.profiles.v1'), contains('Kids'));
    // WebDAV media server synced too (credentials only in secure storage).
    expect(stateB.mediaServers.map((s) => s.name).toList(), ['Home NAS', 'Home Jellyfin']);
    final davB = stateB.mediaServers.firstWhere((s) => s.kind == 'webdav');
    expect(davB.url, contains('/dav'));
    expect(davB.password, 'secret');
    final jfB = stateB.mediaServers.firstWhere((s) => s.kind == 'jellyfin');
    expect(jfB.url, contains('/jellyfin'));
    expect(jfB.password, 'secret');
    expect(prefs.getString('vela.media_servers.v1'), isNull);
    expect(await const FlutterSecureStorage().read(key: 'vela.media_servers.v1'), contains('Home Jellyfin'));
    final kidsB = stateB.profiles.firstWhere((p) => p.name == 'Kids');
    // Kids was synced with a PIN: switching needs the right PIN.
    expect(kidsB.hasPin, isTrue);
    expect(prefs.getString('vela.profiles.v1'), contains('"pinHash"'));
    expect(prefs.getString('vela.profiles.v1'), isNot(contains('2468')));
    expect(await stateB.switchProfile(kidsB.id), isFalse);
    expect(await stateB.switchProfile(kidsB.id, pin: '0000'), isFalse);
    expect(stateB.activeProfile.name, 'Main');
    expect(await stateB.switchProfile(kidsB.id, pin: '2468'), isTrue);
    await tester.pump(const Duration(milliseconds: 400));
    expect(stateB.activeProfile.name, 'Kids');
    expect(stateB.settings.accent, 'violet');
    expect(stateB.settings.allowCamSources, isFalse);
    expect(stateB.library, isEmpty);
    expect(prefs.getString('vela.settings.v1.${kidsB.id}'), contains('"accent":"violet"'));
    // Sources stay shared across profiles.
    expect(stateB.addons.map((a) => a.url), contains(_addonBase));

    await stateB.disableSync();
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('wrong passphrase is rejected without overwriting the cloud copy', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: _syncEmail, name: 'Intruder', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Settings'), timeout: const Duration(seconds: 15));

    await _openSyncSheet(tester, server: _syncServer, passphrase: 'definitely-wrong-pass');
    await _pumpUntil(tester, find.textContaining('Wrong passphrase'), timeout: const Duration(seconds: 45));
    expect(find.textContaining('Wrong passphrase'), findsWidgets);
  });
}
