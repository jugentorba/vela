import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/sync_crypto.dart';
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
/// Secure storage configured like the app (on macOS it uses the login keychain
/// instead of the data-protection keychain, so no provisioning is needed).
FlutterSecureStorage _secure() => const FlutterSecureStorage(
      mOptions: MacOsOptions(usesDataProtectionKeychain: false),
    );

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

/// Signs in through the real auth screen. The app turns encrypted cloud sync
/// on automatically right after a successful sign-in (key derived from the
/// account email + password, built-in server) — no sync sheet, no server URL.
Future<void> _signIn(WidgetTester tester, {required String email, required String password}) async {
  await _pumpUntil(tester, find.byKey(const Key('auth-submit')), timeout: const Duration(seconds: 15));
  await tester.enterText(find.byKey(const Key('auth-email')), email);
  await tester.enterText(find.byKey(const Key('auth-password')), password);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump(const Duration(milliseconds: 250));
  await tester.ensureVisible(find.byKey(const Key('auth-submit')));
  await tester.pump(const Duration(milliseconds: 150));
  await tester.tap(find.byKey(const Key('auth-submit')));
}

Future<void> _openSettings(WidgetTester tester) async {
  await _pumpUntil(tester, find.text('Settings'), timeout: const Duration(seconds: 20));
  await tester.tap(find.text('Settings').last);
  await tester.pump(const Duration(milliseconds: 500));
}

/// Pumps until [condition] is true (real async work: PBKDF2 + network).
Future<void> _pumpUntilTrue(WidgetTester tester, bool Function() condition, {Duration timeout = const Duration(seconds: 90)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (condition()) return;
  }
  throw TestFailure('Condition not met within $timeout');
}

const _addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
const _syncServer = String.fromEnvironment('VELA_SYNC_SERVER', defaultValue: 'http://127.0.0.1:8787');
const _syncEmail = 'sync-tester@example.com';
// The automatic sync key is derived from the account password.
const _syncPassphrase = 'password123';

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


Future<({int status, Map<String, dynamic>? json})> _httpJson(String method, String url, {String? auth, Object? body}) async {
  final client = HttpClient();
  try {
    final req = await client.openUrl(method, Uri.parse(url));
    req.headers.set('Accept', 'application/json');
    if (auth != null) req.headers.set('X-Vela-Auth', auth);
    if (body != null) {
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(body));
    }
    final res = await req.close();
    final text = await res.transform(utf8.decoder).join();
    Map<String, dynamic>? decoded;
    try {
      final d = jsonDecode(text);
      if (d is Map) decoded = Map<String, dynamic>.from(d);
    } catch (_) {}
    return (status: res.statusCode, json: decoded);
  } finally {
    client.close();
  }
}

Map<String, dynamic> _migrationCloudPayload() => {
      'version': 2,
      'data': {
        'addons': [
          {'url': _addonBase, 'enabled': true},
        ],
        'playlists': <dynamic>[],
        'xtreamAccounts': <dynamic>[],
        'introMarkers': <String, dynamic>{},
        'mediaServers': <dynamic>[],
        'onboarded': true,
        'profiles': [
          {'id': 'main', 'name': 'Main', 'createdAt': 0},
        ],
        'profilesData': {
          'main': {
            'library': <dynamic>[],
            'progress': <String, dynamic>{},
            // Full AppSettings shape (what _encodeSyncPayload produces), so
            // a follow-up sync after restore is a no-op.
            'settings': {
              'autoPickBestSource': true,
              'fastStart': true,
              'preferredQuality': '720p',
              'allowCamSources': false,
              'autoplayNext': true,
              'relockOnBackground': true,
              'biometricUnlock': false,
              'autoSkipIntro': false,
              'accent': 'ocean',
              'theme': 'dark',
              'subtitleSize': 'medium',
              'subtitleBackground': 'medium',
              'subtitleColor': 'white',
              'language': 'system',
              'audioLanguage': 'any',
              'preferLighterStreams': true,
              'videoFit': 'fit',
              'showHeroSpotlight': true,
              'posterScale': 1.0,
              'homeSections': <dynamic>[],
            },
            'channelFavorites': <dynamic>[],
          },
        },
      },
    };

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('device A: enable encrypted sync and upload local data', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await _secure().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: _syncEmail, name: 'Sync Tester', password: _syncPassphrase);
    // Start signed out so the flow signs in through the auth screen and the
    // automatic sync turns on by itself.
    await accounts.signOut();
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
    await _signIn(tester, email: _syncEmail, password: _syncPassphrase);
    await _pumpUntil(tester, find.text('Settings'), timeout: const Duration(seconds: 30));

    // No sync sheet, no server URL: encrypted sync turns on automatically.
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    await _pumpUntilTrue(tester, () => state.syncEnabled && !state.syncBusy);
    expect(state.syncConfig!.serverUrl, _syncServer);
    expect(state.syncMessage, 'Encrypted backup created in the cloud');

    // The sync config (derived key) lives in OS secure storage, never in prefs.
    await prefs.reload();
    expect(prefs.getString('vela.sync.v1'), isNull);
    final secureSync = await _secure().read(key: 'vela.sync.v1');
    expect(secureSync, isNotNull);
    expect(secureSync, contains('keyBase64'));
    expect(secureSync, isNot(contains('Sync Tester')));

    // Settings shows sync as on, without exposing any server address.
    await _openSettings(tester);
    await tester.scrollUntilVisible(find.text('Sync now'), 250, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Sync now'), findsOneWidget);
    expect(find.text('Turn off'), findsOneWidget);
    expect(find.textContaining('Auto-sync on'), findsOneWidget);
    // The sync server address is never displayed (the addon tile's own host is
    // a different port and unrelated).
    expect(find.textContaining(':8787'), findsNothing);
    expect(find.textContaining('workers.dev'), findsNothing);

    // Change a synced setting. Nobody taps "Sync now": the app must push the
    // new encrypted revision automatically (debounced, a couple of seconds).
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
    await _secure().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: _syncEmail, name: 'New Phone', password: _syncPassphrase);
    await accounts.signOut();

    // Signing in with the same email + account password restores the encrypted
    // cloud copy automatically — no passphrase or server URL to type.
    await _launchApp(tester);
    await _signIn(tester, email: _syncEmail, password: _syncPassphrase);
    await tester.pump(const Duration(milliseconds: 400));
    final stateB = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    await _pumpUntilTrue(tester, () => stateB.syncEnabled && !stateB.syncBusy);
    expect(stateB.syncMessage, 'Restored your data from the cloud');
    expect(stateB.syncConfig!.serverUrl, _syncServer);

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
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 30));
    expect(find.text('The Quiet Orbit'), findsWidgets);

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
    expect(await _secure().read(key: 'vela.media_servers.v1'), contains('Home Jellyfin'));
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
    await _secure().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: _syncEmail, name: 'Intruder', password: 'otherpass456');
    await accounts.signOut();
    await prefs.setBool('vela.onboarded.v1', true);

    // Same email but a different account password: automatic sync tries the
    // derived key, the cloud copy rejects it and nothing is overwritten.
    await _launchApp(tester);
    await _signIn(tester, email: _syncEmail, password: 'otherpass456');
    await _pumpUntil(tester, find.text('Settings'), timeout: const Duration(seconds: 30));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    await _pumpUntilTrue(tester, () => state.syncError?.contains('Wrong passphrase') == true);
    expect(state.syncEnabled, isFalse);
    expect(state.syncMessage, isNull);

    await _openSettings(tester);
    await tester.scrollUntilVisible(find.text('Turn on encrypted sync'), 250, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Wrong passphrase'), findsWidgets);
    expect(find.text('Turn on encrypted sync'), findsOneWidget);

    // The cloud copy is untouched: the original password still reads it.
    final keys = await deriveSyncKeys(email: _syncEmail, passphrase: _syncPassphrase);
    final check = await _httpJson('GET', '$_syncServer/v1/sync/${keys.accountId}', auth: syncAuthTokenForKey(keys.keyBytes));
    expect(check.status, 200);
  });

  testWidgets('merge: local edits and edits from another device combine per item', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await _secure().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: _syncEmail, name: 'Merge Phone', password: 'password123');

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Skip for now'), timeout: const Duration(seconds: 15));
    await tester.ensureVisible(find.text('Skip for now'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Skip for now'));
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 15));

    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    await state.autoEnableSync(email: _syncEmail, password: _syncPassphrase);
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.syncMessage, 'Restored your data from the cloud');
    final cfgA = state.syncConfig!;
    final baseBlob = prefs.getString('vela.sync.base.v1');
    expect(baseBlob, isNotNull);
    expect(state.settings.preferredQuality, '720p');
    expect(state.settings.accent, 'ember');

    // Device A edits locally and goes offline before the debounced upload.
    await state.setPreferredQuality('1080p');
    await state.setAccent('ocean');
    await state.disableSync(); // cancels the pending upload and clears config/base
    expect(prefs.getString('vela.sync.base.v1'), isNull);
    expect(prefs.getString('vela.sync.v1'), isNull);

    // Another device edits the same cloud copy: adds a "Guest" profile.
    final keys = await deriveSyncKeys(email: _syncEmail, passphrase: _syncPassphrase);
    final authToken = syncAuthTokenForKey(keys.keyBytes);
    final pulled = await _httpJson('GET', '$_syncServer/v1/sync/${keys.accountId}', auth: authToken);
    expect(pulled.status, 200);
    final cloudMap = jsonDecode(await SyncPayloadCodec.decrypt(pulled.json!['blob'] as String, keys.keyBytes)) as Map<String, dynamic>;
    final cloudData = cloudMap['data'] as Map<String, dynamic>;
    (cloudData['profiles'] as List).add({'id': 'guest', 'name': 'Guest', 'createdAt': 123});
    (cloudData['profilesData'] as Map<String, dynamic>)['guest'] = {
      'library': <dynamic>[],
      'progress': <String, dynamic>{},
      'settings': {'accent': 'emerald', 'theme': 'dark', 'preferredQuality': 'best'},
      'channelFavorites': <dynamic>[],
    };
    final bBlob = await SyncPayloadCodec.encrypt(jsonEncode(cloudMap), keys.keyBytes);
    final pushedB = await _httpJson('PUT', '$_syncServer/v1/sync/${keys.accountId}', auth: authToken, body: {'blob': bBlob, 'deviceName': 'other device'});
    expect(pushedB.status, 200);
    final revAfterB = pushedB.json!['revision'] as int;
    expect(revAfterB, cfgA.lastRevision + 1);

    // Device A comes back online with its saved config/base; syncNow merges.
    state.syncConfig = cfgA;
    await prefs.setString('vela.sync.base.v1', baseBlob!);
    await state.syncNow();
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.syncMessage, startsWith('Merged changes from another device'));
    expect(state.settings.preferredQuality, '1080p'); // Device A's edits kept
    expect(state.settings.accent, 'ocean');
    expect(state.profiles.map((p) => p.name).toList(), ['Main', 'Kids', 'Guest']);
    expect(state.activeProfile.name, 'Main');
    expect(prefs.getString('vela.settings.v1.guest'), contains('"accent":"emerald"'));

    // Merged snapshot was pushed as the next revision and contains both sides.
    final after = await _httpJson('GET', '$_syncServer/v1/sync/${keys.accountId}', auth: authToken);
    expect(after.status, 200);
    expect(after.json!['revision'], revAfterB + 1);
    final mergedMap = jsonDecode(await SyncPayloadCodec.decrypt(after.json!['blob'] as String, keys.keyBytes)) as Map<String, dynamic>;
    final mergedData = mergedMap['data'] as Map<String, dynamic>;
    final mainSettings = ((mergedData['profilesData'] as Map)['main'] as Map)['settings'] as Map;
    expect(mainSettings['preferredQuality'], '1080p');
    expect(mainSettings['accent'], 'ocean');
    expect((mergedData['profiles'] as List).cast<Map>().map((p) => p['name']).toList(), containsAll(['Main', 'Kids', 'Guest']));
    expect(state.syncConfig!.lastRevision, revAfterB + 1);

    await state.disableSync();
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('KDF migration: legacy cloud copy is re-encrypted with the v2 key and rotated auth', (tester) async {
    final keys = await deriveSyncKeys(email: _syncEmail, passphrase: _syncPassphrase);
    final legacy = await deriveLegacySyncKeys(email: _syncEmail, passphrase: _syncPassphrase);
    final newAuth = syncAuthTokenForKey(keys.keyBytes);
    final legacyAuth = syncAuthTokenForKey(legacy.keyBytes);
    final accountId = keys.accountId;

    // Replace the earlier cloud record with a pre-M27 (legacy KDF) record.
    await _httpJson('DELETE', '$_syncServer/v1/sync/$accountId', auth: newAuth);
    final legacyPayload = jsonEncode(_migrationCloudPayload());
    final legacyBlob = await SyncPayloadCodec.encrypt(legacyPayload, legacy.keyBytes);
    final created = await _httpJson('PUT', '$_syncServer/v1/sync/$accountId', auth: legacyAuth, body: {'blob': legacyBlob, 'deviceName': 'old build'});
    expect(created.status, 201);
    expect(created.json!['revision'], 1);

    // Fresh device enables sync with email + passphrase.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await _secure().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: _syncEmail, name: 'Upgrade Phone', password: 'password123');

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Skip for now'), timeout: const Duration(seconds: 15));
    await tester.ensureVisible(find.text('Skip for now'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Skip for now'));
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 15));

    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    await state.autoEnableSync(email: _syncEmail, password: _syncPassphrase);
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.syncMessage, 'Restored your data from the cloud · security upgraded');
    expect(state.syncConfig!.kdfVersion, 2);
    expect(state.syncConfig!.keyBase64, base64Encode(keys.keyBytes));
    expect(state.addons.map((a) => a.url).toList(), [_addonBase]);
    expect(state.settings.accent, 'ocean');
    expect(state.settings.preferredQuality, '720p');

    // The server now accepts only the new auth token and stores v2 ciphertext.
    final oldAuthTry = await _httpJson('GET', '$_syncServer/v1/sync/$accountId', auth: legacyAuth);
    expect(oldAuthTry.status, 401);
    final newAuthTry = await _httpJson('GET', '$_syncServer/v1/sync/$accountId', auth: newAuth);
    expect(newAuthTry.status, 200);
    expect(newAuthTry.json!['revision'], 2);
    final migratedPlain = await SyncPayloadCodec.decrypt(newAuthTry.json!['blob'] as String, keys.keyBytes);
    expect(jsonDecode(migratedPlain), jsonDecode(legacyPayload));
    await expectLater(
      SyncPayloadCodec.decrypt(newAuthTry.json!['blob'] as String, legacy.keyBytes),
      throwsA(isA<SyncCryptoException>()),
    );

    // Follow-up syncs use the rotated token and need no upload.
    await state.syncNow();
    await tester.pump(const Duration(milliseconds: 200));
    expect(state.syncMessage, 'Up to date');
    final still = await _httpJson('GET', '$_syncServer/v1/sync/$accountId', auth: newAuth);
    expect(still.json!['revision'], 2);

    await state.disableSync();
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('new device: sign in with email + account password restores the cloud backup', (tester) async {
    // A brand-new phone: nothing local at all (no account, no sources, no
    // library). The auth screen defaults to Create here; the user switches to
    // Sign in and enters the same email + password used on the other phone.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await _secure().deleteAll();

    await _launchApp(tester);
    await _pumpUntil(tester, find.byKey(const Key('auth-submit')), timeout: const Duration(seconds: 15));
    expect(find.textContaining('Create your'), findsOneWidget);
    await tester.tap(find.byKey(const Key('auth-tab-signin')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Welcome'), findsOneWidget);
    expect(find.byKey(const Key('auth-new-device-hint')), findsOneWidget);
    // Forgot password is available on a new phone too (email confirmation code;
    // the dialog falls back to the device-local reset if email isn't configured).
    expect(find.byKey(const Key('forgot-password-button')), findsOneWidget);

    Future<void> submit(String email, String password) async {
      await tester.tap(find.byKey(const Key('auth-email')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.enterText(find.byKey(const Key('auth-email')), email);
      await tester.tap(find.byKey(const Key('auth-password')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.enterText(find.byKey(const Key('auth-password')), password);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.ensureVisible(find.byKey(const Key('auth-submit')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.byKey(const Key('auth-submit')));
    }

    // Same email but the wrong password: the cloud copy rejects it → error,
    // nothing local created, cloud copy untouched.
    await submit(_syncEmail, 'wrongpass999');
    await _pumpUntil(tester, find.text('Email or password is incorrect.'), timeout: const Duration(seconds: 30));
    expect(find.byKey(const Key('auth-submit')), findsOneWidget);
    expect(prefs.getString('vela.account.v1'), isNull);

    // The right account password verifies against the cloud copy, creates the
    // device-local account and restores the encrypted data in one step.
    await submit(_syncEmail, _syncPassphrase);
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 90));
    await tester.pump(const Duration(milliseconds: 600));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.signedIn, isTrue);
    expect(state.guest, isFalse);
    expect(state.account!.email, _syncEmail);
    expect(state.syncEnabled, isTrue);
    expect(state.syncError, isNull);
    expect(state.syncConfig!.serverUrl, _syncServer);
    // Restored in signIn(); the auth screen's follow-up autoEnableSync pass
    // may already have advanced the status line to "Up to date".
    expect(state.syncMessage, anyOf('Restored your data from the cloud', 'Up to date'));
    expect(state.onboarded, isTrue);
    expect(state.settings.accent, 'ocean');
    expect(state.settings.preferredQuality, '720p');
    expect(state.addons.map((a) => a.url), contains(_addonBase));

    // Restored snapshot is persisted locally; no guest/account mix-up.
    await prefs.reload();
    expect(prefs.getBool('vela.onboarded.v1'), isTrue);
    expect(prefs.getBool('vela.guest.v1'), isNot(true));
    expect(prefs.getString('vela.addons.v1') ?? '', contains(_addonBase));
    expect(prefs.getString('vela.account.v1') ?? '', contains(_syncEmail));
    final secureSync = await _secure().read(key: 'vela.sync.v1');
    expect(secureSync, isNotNull);
    expect(secureSync, contains('keyBase64'));

    // Home shows the restored addon catalog.
    expect(find.text('The Quiet Orbit'), findsWidgets);
    // Stop this flow's periodic sync timers so they cannot write into prefs
    // after the next flow has cleared them (all flows share one process).
    state.dispose();
  });

  testWidgets('new device without a cloud backup: Sign in still logs in and starts the first backup', (tester) async {
    // A fresh phone with an email that has never synced. There is nothing to
    // verify against, so Sign in creates the account on this device and uploads
    // the first encrypted backup (instead of refusing with "no backup").
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await _secure().deleteAll();
    const freshEmail = 'fresh-account@example.com';
    const freshPassword = 'password123';

    await _launchApp(tester);
    await _pumpUntil(tester, find.byKey(const Key('auth-submit')), timeout: const Duration(seconds: 15));
    expect(find.textContaining('Create your'), findsOneWidget);
    await tester.tap(find.byKey(const Key('auth-tab-signin')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Welcome'), findsOneWidget);
    expect(find.byKey(const Key('auth-new-device-hint')), findsOneWidget);

    await tester.tap(find.byKey(const Key('auth-email')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.enterText(find.byKey(const Key('auth-email')), freshEmail);
    await tester.tap(find.byKey(const Key('auth-password')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.enterText(find.byKey(const Key('auth-password')), freshPassword);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.ensureVisible(find.byKey(const Key('auth-submit')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('auth-submit')));

    // New account on this device → onboarding (there is no library yet).
    await _pumpUntil(tester, find.text('Skip for now'), timeout: const Duration(seconds: 90));
    await tester.pump(const Duration(milliseconds: 600));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.signedIn, isTrue);
    expect(state.guest, isFalse);
    expect(state.account!.email, freshEmail);
    expect(state.syncEnabled, isTrue);
    expect(state.syncError, isNull);
    expect(state.syncConfig!.serverUrl, _syncServer);
    // enableSync created the backup in signIn(); the auth screen's follow-up
    // autoEnableSync pass may already show "Up to date".
    expect(state.syncMessage, anyOf('Encrypted backup created in the cloud', 'Up to date'));
    await prefs.reload();
    expect(prefs.getString('vela.account.v1') ?? '', contains(freshEmail));
    expect(prefs.getBool('vela.onboarded.v1'), isNot(true));

    // The first encrypted backup now exists in the cloud for this email.
    final keys = await deriveSyncKeys(email: freshEmail, passphrase: freshPassword);
    final check = await _httpJson('GET', '$_syncServer/v1/sync/${keys.accountId}', auth: syncAuthTokenForKey(keys.keyBytes));
    expect(check.status, 200);
    expect(check.json!['revision'], 1);
    state.dispose();
  });

  testWidgets('forgot password: email confirmation code resets the password and replaces the cloud backup', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await _secure().deleteAll();
    const email = _syncEmail;
    const oldPassword = _syncPassphrase;
    const newPassword = 'newpass456';

    // The cloud copy from the earlier flows exists for this email.
    final oldKeys = await deriveSyncKeys(email: email, passphrase: oldPassword);
    final before = await _httpJson('GET', '$_syncServer/v1/sync/${oldKeys.accountId}', auth: syncAuthTokenForKey(oldKeys.keyBytes));
    expect(before.status, 200);

    await _launchApp(tester);
    await _pumpUntil(tester, find.byKey(const Key('auth-submit')), timeout: const Duration(seconds: 15));
    // Fresh phone: Sign in tab → Forgot password.
    await tester.tap(find.byKey(const Key('auth-tab-signin')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('forgot-password-button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('forgot-password-button')));
    // The local dev server runs in dev-email mode → the dialog switches from
    // the device-local reset to the email-code flow.
    await _pumpUntil(tester, find.byKey(const Key('reset-email-dialog')), timeout: const Duration(seconds: 25));
    expect(find.text('Reset your password'), findsOneWidget);

    await tester.tap(find.byKey(const Key('reset-email')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.enterText(find.byKey(const Key('reset-email')), email);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.ensureVisible(find.byKey(const Key('reset-send-code')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('reset-send-code')));

    // Step 2: the dev server returns the code as `devCode` (dev email mode).
    await _pumpUntil(tester, find.byKey(const Key('reset-dev-code')), timeout: const Duration(seconds: 30));
    final devText = tester.widget<Text>(find.byKey(const Key('reset-dev-code'))).data ?? '';
    final code = RegExp(r'\d{6}').firstMatch(devText)?.group(0);
    expect(code, isNotNull);
    expect(find.byKey(const Key('reset-code')), findsOneWidget);

    Future<void> submitReset(String enteredCode) async {
      // enterText focuses each field itself (tapping lower fields can miss
      // while the dialog content is scrolled under the keyboard).
      await tester.enterText(find.byKey(const Key('reset-code')), enteredCode);
      await tester.pump(const Duration(milliseconds: 120));
      await tester.enterText(find.byKey(const Key('reset-new-password')), newPassword);
      await tester.pump(const Duration(milliseconds: 120));
      await tester.enterText(find.byKey(const Key('reset-confirm-password')), newPassword);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.ensureVisible(find.byKey(const Key('reset-password-submit')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.byKey(const Key('reset-password-submit')));
    }

    // Wrong code → clear error, nothing changed.
    final wrong = ((int.parse(code!) + 1) % 1000000).toString().padLeft(6, '0');
    await submitReset(wrong);
    await _pumpUntil(tester, find.text('That code is wrong. Check the email and try again.'), timeout: const Duration(seconds: 25));
    expect(find.byKey(const Key('reset-password-submit')), findsOneWidget);
    expect(prefs.getString('vela.account.v1'), isNull);

    // Right code → local password reset, signed in, cloud copy replaced under
    // the key derived from the new password.
    await submitReset(code);
    await _pumpUntil(tester, find.text('Add your first source'), timeout: const Duration(seconds: 90));
    await tester.pump(const Duration(milliseconds: 700));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.signedIn, isTrue);
    expect(state.account!.email, email);
    expect(state.syncEnabled, isTrue);
    expect(state.syncError, isNull);
    expect(state.syncMessage, anyOf(AppState.resetSyncMessage, 'Up to date'));
    expect(state.syncConfig!.serverUrl, _syncServer);
    await prefs.reload();
    expect(prefs.getString('vela.account.v1') ?? '', contains(email));
    final accounts = AccountStore(prefs, iterations: 25);
    await expectLater(accounts.signIn(email: email, password: oldPassword), throwsA(isA<AuthException>()));
    expect((await accounts.signIn(email: email, password: newPassword)).email, email);

    // Cloud copy: the old key is rejected, the new key reads the fresh backup.
    final newKeys = await deriveSyncKeys(email: email, passphrase: newPassword);
    expect(newKeys.accountId, oldKeys.accountId);
    final oldAuth = await _httpJson('GET', '$_syncServer/v1/sync/${newKeys.accountId}', auth: syncAuthTokenForKey(oldKeys.keyBytes));
    expect(oldAuth.status, 401);
    final newAuth = await _httpJson('GET', '$_syncServer/v1/sync/${newKeys.accountId}', auth: syncAuthTokenForKey(newKeys.keyBytes));
    expect(newAuth.status, 200);
    final plain = await SyncPayloadCodec.decrypt(newAuth.json!['blob'] as String, newKeys.keyBytes);
    expect(plain, contains('"version":2'));
    state.dispose();
  });
}
