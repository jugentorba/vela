import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/sync_client.dart';
import 'package:vela/core/sync_crypto.dart';
import 'package:vela/core/sync_merge.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/secure_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';
import 'package:vela/theme.dart';

// ----------------------------------------------------------------- helpers

Map<String, dynamic> _settings({
  bool autoPickBestSource = true,
  bool fastStart = true,
  String preferredQuality = 'best',
  bool allowCamSources = false,
  bool autoplayNext = true,
  String accent = 'ember',
  String theme = 'dark',
  bool showHeroSpotlight = true,
  double posterScale = 1.0,
}) =>
    {
      'autoPickBestSource': autoPickBestSource,
      'fastStart': fastStart,
      'preferredQuality': preferredQuality,
      'allowCamSources': allowCamSources,
      'autoplayNext': autoplayNext,
      'relockOnBackground': true,
      'biometricUnlock': false,
      'autoSkipIntro': false,
      'accent': accent,
      'theme': theme,
      'subtitleSize': 'medium',
      'subtitleBackground': 'medium',
      'subtitleColor': 'white',
      'subtitleDelayMs': 0,
      'language': 'system',
      'audioLanguage': 'any',
      'preferLighterStreams': true,
      'videoFit': 'fit',
      'showHeroSpotlight': showHeroSpotlight,
      'posterScale': posterScale,
      'homeSections': <dynamic>[],
    };

Map<String, dynamic> _libraryItem(String id, String type, String name) =>
    {'id': id, 'type': type, 'name': name, 'poster': null, 'background': null, 'posterShape': null, 'releaseInfo': null, 'description': null, 'imdbRating': null};

Map<String, dynamic> _profileData({
  List<dynamic> library = const [],
  Map<String, dynamic> progress = const {},
  Map<String, dynamic>? settings,
  List<dynamic> favorites = const [],
}) =>
    {
      'library': library,
      'progress': progress,
      'settings': settings ?? _settings(),
      'channelFavorites': favorites,
    };

Map<String, dynamic> _addon(String url, {bool enabled = true}) => {'url': url, 'enabled': enabled};

Map<String, dynamic> _payload({
  List<dynamic> addons = const [],
  List<dynamic> playlists = const [],
  List<dynamic> xtream = const [],
  Map<String, dynamic> intro = const {},
  List<dynamic> servers = const [],
  List<dynamic>? profiles,
  Map<String, dynamic>? profilesData,
}) =>
    {
      'version': 2,
      'data': {
        'addons': addons,
        'playlists': playlists,
        'xtreamAccounts': xtream,
        'introMarkers': intro,
        'mediaServers': servers,
        'onboarded': true,
        'profiles': profiles ?? [
          {'id': 'main', 'name': 'Main', 'createdAt': 0},
        ],
        'profilesData': profilesData ?? {'main': _profileData()},
      },
    };

String _json(Object? value) => jsonEncode(value);

class _FakeBackend {
  final Map<String, Map<String, dynamic>> records = {};
  int gets = 0;
  int puts = 0;
  int deletes = 0;
  final List<int> failNextGet = [];
  final List<int> failNextPut = [];

  String _hash(String auth) => crypto.sha256.convert(utf8.encode(auth)).toString();

  void seed({
    required String accountId,
    required String authToken,
    required String blob,
    int revision = 1,
  }) {
    records[accountId] = {
      'authHash': _hash(authToken),
      'blob': blob,
      'revision': revision,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'deviceName': 'test device',
    };
  }

  late final MockClient client = MockClient((req) async {
    final m = RegExp(r'^/v1/sync/([a-f0-9]{64})$').firstMatch(req.url.path);
    if (m == null) return http.Response('{"error":"not_found"}', 404);
    final id = m.group(1)!;
    final auth = req.headers['X-Vela-Auth'] ?? '';
    final authHash = _hash(auth);
    final now = DateTime.now().millisecondsSinceEpoch;
    if (req.method == 'GET') {
      gets++;
      if (failNextGet.isNotEmpty) return http.Response('{"error":"busy"}', failNextGet.removeAt(0));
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
      if (failNextPut.isNotEmpty) return http.Response('{"error":"busy"}', failNextPut.removeAt(0));
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final existing = records[id];
      final rotated = body['authToken'];
      if (existing != null) {
        if (existing['authHash'] != authHash) return http.Response('{"error":"unauthorized"}', 401);
        existing['revision'] = (existing['revision'] as int) + 1;
        existing['blob'] = body['blob'];
        existing['updatedAt'] = now;
        if (rotated is String && rotated.isNotEmpty) existing['authHash'] = _hash(rotated);
        if (body['deviceName'] is String) existing['deviceName'] = body['deviceName'];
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
      deletes++;
      final rec = records[id];
      if (rec == null) return http.Response('{"error":"not_found"}', 404);
      if (rec['authHash'] != authHash) return http.Response('{"error":"unauthorized"}', 401);
      records.remove(id);
      return http.Response('{"ok":true}', 200);
    }
    return http.Response('{"error":"method_not_allowed"}', 405);
  });

  SyncClient syncClient() => SyncClient(httpClient: client, sleep: (_) async {}, retryJitter: 0, retryBaseDelay: const Duration(milliseconds: 1));
}

Future<void> _seedLocal(Storage storage, Map<String, dynamic> payload) async {
  final data = payload['data'] as Map<String, dynamic>;
  await storage.saveAddons([
    for (final a in (data['addons'] as List? ?? const [])) if (a is Map) AddonConfig.fromJson(Map<String, dynamic>.from(a)),
  ]);
  await storage.savePlaylists([
    for (final p in (data['playlists'] as List? ?? const [])) if (p is Map) PlaylistConfig.fromJson(Map<String, dynamic>.from(p)),
  ]);
  await storage.saveXtreamAccounts([
    for (final x in (data['xtreamAccounts'] as List? ?? const [])) if (x is Map) XtreamAccount.fromJson(Map<String, dynamic>.from(x)),
  ]);
  final markers = <String, IntroMarker>{};
  (data['introMarkers'] as Map? ?? const {}).forEach((k, v) {
    if (v is Map) markers[k.toString()] = IntroMarker.fromJson(Map<String, dynamic>.from(v));
  });
  await storage.saveIntroMarkers(markers);
  await storage.saveMediaServers([
    for (final s in (data['mediaServers'] as List? ?? const [])) if (s is Map) MediaServerConfig.fromJson(Map<String, dynamic>.from(s)),
  ]);
  final profiles = <Profile>[];
  for (final p in (data['profiles'] as List? ?? const [])) {
    if (p is Map) profiles.add(Profile.fromJson(Map<String, dynamic>.from(p)));
  }
  if (profiles.isEmpty) profiles.add(const Profile(id: 'main', name: 'Main', createdAt: 0));
  await storage.saveProfiles(profiles);
  await storage.saveActiveProfileId(profiles.first.id);
  await storage.setOnboarded(true);
  final pd = data['profilesData'] as Map? ?? const {};
  for (final p in profiles) {
    final d = pd[p.id] is Map ? Map<String, dynamic>.from(pd[p.id] as Map) : const <String, dynamic>{};
    await storage.saveLibrary([
      for (final m in (d['library'] as List? ?? const [])) if (m is Map) MediaItem.fromJson(Map<String, dynamic>.from(m)),
    ], profileId: p.id);
    final progress = <String, ProgressEntry>{};
    (d['progress'] as Map? ?? const {}).forEach((k, v) {
      if (v is Map) progress[k.toString()] = ProgressEntry.fromJson(Map<String, dynamic>.from(v));
    });
    await storage.saveProgress(progress, profileId: p.id);
    await storage.saveSettings(d['settings'] is Map ? AppSettings.fromJson(Map<String, dynamic>.from(d['settings'] as Map)) : const AppSettings(), profileId: p.id);
    await storage.saveChannelFavorites([for (final f in (d['channelFavorites'] as List? ?? const [])) f.toString()], profileId: p.id);
  }
}

Future<AppState> _openSeeded({
  required _FakeBackend backend,
  required Map<String, dynamic> localPayload,
  required SyncConfig syncConfig,
  required Uint8List keyBytes,
  String? basePayloadJson,
  String email = 'flow-tester@example.com',
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final secure = MemorySecureStore();
  final storage = Storage(prefs, secureStore: secure);
  final accounts = AccountStore(prefs, iterations: 25);
  await accounts.createAccount(email: email, name: 'Flow Tester', password: 'password123');
  await _seedLocal(storage, localPayload);
  if (basePayloadJson != null) {
    await storage.saveSyncBaseBlob(await SyncPayloadCodec.encrypt(basePayloadJson, keyBytes));
  }
  final state = AppState(storage, accounts, syncClient: backend.syncClient());
  await state.init();
  state.syncConfig = syncConfig;
  return state;
}

Future<Map<String, dynamic>> _decryptCloud(_FakeBackend backend, String accountId, Uint8List keyBytes) async {
  final rec = backend.records[accountId]!;
  final plain = await SyncPayloadCodec.decrypt(rec['blob'] as String, keyBytes);
  return jsonDecode(plain) as Map<String, dynamic>;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const email = 'flow-tester@example.com';
  const pass = 'sync-pass-123';

  tearDown(() {
    VelaColors.applyTheme('dark');
    VelaColors.applyAccent('ember');
  });

  test('both sides changed different things: syncNow merges per item, applies locally and pushes the merge', () async {
    final keys = await deriveSyncKeys(email: email, passphrase: pass);
    final backend = _FakeBackend();
    final baseJson = _json(_payload(
      addons: [_addon('https://a.example')],
      profilesData: {
        'main': _profileData(library: [_libraryItem('m1', 'movie', 'One')]),
      },
    ));
    final localJson = _json(_payload(
      addons: [_addon('https://a.example'), _addon('https://b.local')],
      profiles: [
        {'id': 'main', 'name': 'Main', 'createdAt': 0},
        {'id': 'kids', 'name': 'Kids', 'createdAt': 10},
      ],
      profilesData: {
        'main': _profileData(
          library: [_libraryItem('m1', 'movie', 'One'), _libraryItem('m2', 'movie', 'Two')],
          settings: _settings(accent: 'ocean', allowCamSources: true),
        ),
        'kids': _profileData(settings: _settings(accent: 'violet')),
      },
    ));
    final remoteJson = _json(_payload(
      addons: [_addon('https://a.example'), _addon('https://c.remote')],
      intro: {
        'series:x': {'startMs': 1000, 'endMs': 4000},
      },
      profilesData: {
        'main': _profileData(
          library: [_libraryItem('m1', 'movie', 'One'), _libraryItem('m3', 'movie', 'Three')],
          settings: _settings(theme: 'light', preferredQuality: '720p'),
        ),
      },
    ));
    backend.seed(accountId: keys.accountId, authToken: keys.authToken, blob: await SyncPayloadCodec.encrypt(remoteJson, keys.keyBytes), revision: 5);

    final state = await _openSeeded(
      backend: backend,
      localPayload: jsonDecode(localJson) as Map<String, dynamic>,
      keyBytes: keys.keyBytes,
      basePayloadJson: baseJson,
      syncConfig: SyncConfig(
        serverUrl: 'https://sync.example',
        keyBase64: base64Encode(keys.keyBytes),
        lastRevision: 4,
        lastSyncedHash: syncPayloadHash(baseJson),
        kdfVersion: 2,
      ),
    );
    addTearDown(state.dispose);

    await state.syncNow();

    // Pushed merged payload at revision 6, decryptable with the sync key.
    expect(backend.puts, 1);
    expect(backend.records[keys.accountId]!['revision'], 6);
    final cloud = await _decryptCloud(backend, keys.accountId, keys.keyBytes);
    final data = cloud['data'] as Map<String, dynamic>;
    expect((data['addons'] as List).cast<Map>().map((a) => a['url']).toList(), ['https://a.example', 'https://b.local', 'https://c.remote']);
    expect((data['profiles'] as List).cast<Map>().map((p) => p['id']).toList(), ['main', 'kids']);
    final mainData = (data['profilesData'] as Map)['main'] as Map;
    expect((mainData['library'] as List).cast<Map>().map((m) => m['id']).toList(), ['m1', 'm2', 'm3']);
    expect((mainData['settings'] as Map)['accent'], 'ocean');
    expect((mainData['settings'] as Map)['theme'], 'light');
    expect((mainData['settings'] as Map)['preferredQuality'], '720p');
    expect((mainData['settings'] as Map)['allowCamSources'], isTrue);
    expect((data['introMarkers'] as Map).keys, ['series:x']);

    // Local state received the merged result.
    expect(state.addons.map((a) => a.url).toList(), ['https://a.example', 'https://b.local', 'https://c.remote']);
    expect(state.profiles.map((p) => p.id).toList(), ['main', 'kids']);
    expect(state.library.map((m) => m.id).toList(), ['m1', 'm2', 'm3']);
    expect(state.settings.accent, 'ocean');
    expect(state.settings.theme, 'light');
    expect(state.settings.allowCamSources, isTrue);
    expect(state.introMarkerFor('series:x')?.endMs, 4000);
    expect(state.syncMessage, 'Merged changes from another device');
    expect(state.syncConfig!.lastRevision, 6);
    expect(state.syncConfig!.lastSyncedHash, syncPayloadHash(_json(cloud)));

    // The encrypted common-ancestor snapshot was updated to the merged payload.
    final baseBlob = (await SharedPreferences.getInstance()).getString('vela.sync.base.v1');
    expect(baseBlob, isNotNull);
    final savedBase = jsonDecode(await SyncPayloadCodec.decrypt(baseBlob!, keys.keyBytes)) as Map<String, dynamic>;
    expect(syncPayloadHash(_json(savedBase)), syncPayloadHash(_json(cloud)));

    // A second sync right away is a no-op ("Up to date", no extra push).
    await state.syncNow();
    expect(backend.puts, 1);
    expect(state.syncMessage, 'Up to date');
  });

  test('same setting changed differently on both sides resolves deterministically and reports conflicts', () async {
    final keys = await deriveSyncKeys(email: email, passphrase: pass);
    final backend = _FakeBackend();
    final baseJson = _json(_payload());
    final localJson = _json(_payload(profilesData: {
      'main': _profileData(settings: _settings(theme: 'light', accent: 'ocean', allowCamSources: true)),
    }));
    final remoteJson = _json(_payload(profilesData: {
      'main': _profileData(settings: _settings(theme: 'amoled', accent: 'rose', preferredQuality: '1080p')),
    }));
    backend.seed(accountId: keys.accountId, authToken: keys.authToken, blob: await SyncPayloadCodec.encrypt(remoteJson, keys.keyBytes), revision: 2);
    final state = await _openSeeded(
      backend: backend,
      localPayload: jsonDecode(localJson) as Map<String, dynamic>,
      keyBytes: keys.keyBytes,
      basePayloadJson: baseJson,
      syncConfig: SyncConfig(
        serverUrl: 'https://sync.example',
        keyBase64: base64Encode(keys.keyBytes),
        lastRevision: 1,
        lastSyncedHash: syncPayloadHash(baseJson),
        kdfVersion: 2,
      ),
    );
    addTearDown(state.dispose);

    await state.syncNow();
    expect(state.settings.theme, 'light'); // canonical tie-break: "light" > "amoled"
    expect(state.settings.accent, 'rose'); // "rose" > "ocean"
    expect(state.settings.allowCamSources, isTrue);
    expect(state.settings.preferredQuality, '1080p');
    expect(state.syncMessage, 'Merged changes from another device · 2 conflicts resolved');
    final cloud = await _decryptCloud(backend, keys.accountId, keys.keyBytes);
    final cloudSettings = (((cloud['data'] as Map)['profilesData'] as Map)['main'] as Map)['settings'] as Map;
    expect(cloudSettings['theme'], 'light');
    expect(cloudSettings['accent'], 'rose');
    expect(backend.records[keys.accountId]!['revision'], 3);
  });

  test('local unchanged: fast-forwards from the cloud without uploading', () async {
    final keys = await deriveSyncKeys(email: email, passphrase: pass);
    final backend = _FakeBackend();
    final baseJson = _json(_payload(addons: [_addon('https://a.example')]));
    final remoteJson = _json(_payload(addons: [_addon('https://a.example'), _addon('https://c.remote')]));
    backend.seed(accountId: keys.accountId, authToken: keys.authToken, blob: await SyncPayloadCodec.encrypt(remoteJson, keys.keyBytes), revision: 7);
    final state = await _openSeeded(
      backend: backend,
      localPayload: jsonDecode(baseJson) as Map<String, dynamic>,
      keyBytes: keys.keyBytes,
      basePayloadJson: baseJson,
      syncConfig: SyncConfig(
        serverUrl: 'https://sync.example',
        keyBase64: base64Encode(keys.keyBytes),
        lastRevision: 6,
        lastSyncedHash: syncPayloadHash(baseJson),
        kdfVersion: 2,
      ),
    );
    addTearDown(state.dispose);

    await state.syncNow();
    expect(backend.puts, 0);
    expect(state.addons.map((a) => a.url).toList(), ['https://a.example', 'https://c.remote']);
    expect(state.syncMessage, 'Updated from the cloud');
    expect(state.syncConfig!.lastRevision, 7);
    expect(state.syncConfig!.lastSyncedHash, syncPayloadHash(remoteJson));
  });

  test('local-only change pushes the full local snapshot and updates the base', () async {
    final keys = await deriveSyncKeys(email: email, passphrase: pass);
    final backend = _FakeBackend();
    final baseJson = _json(_payload(addons: [_addon('https://a.example')]));
    final localJson = _json(_payload(addons: [_addon('https://a.example'), _addon('https://b.local')]));
    backend.seed(accountId: keys.accountId, authToken: keys.authToken, blob: await SyncPayloadCodec.encrypt(baseJson, keys.keyBytes), revision: 5);
    final state = await _openSeeded(
      backend: backend,
      localPayload: jsonDecode(localJson) as Map<String, dynamic>,
      keyBytes: keys.keyBytes,
      basePayloadJson: baseJson,
      syncConfig: SyncConfig(
        serverUrl: 'https://sync.example',
        keyBase64: base64Encode(keys.keyBytes),
        lastRevision: 5,
        lastSyncedHash: syncPayloadHash(baseJson),
        kdfVersion: 2,
      ),
    );
    addTearDown(state.dispose);

    await state.syncNow();
    expect(backend.puts, 1);
    expect(backend.records[keys.accountId]!['revision'], 6);
    expect(state.syncMessage, 'Synced to the cloud');
    expect(state.addons.map((a) => a.url).toList(), ['https://a.example', 'https://b.local']);
    final cloud = await _decryptCloud(backend, keys.accountId, keys.keyBytes);
    expect((cloud['data'] as Map)['addons'], hasLength(2));
    expect(state.syncConfig!.lastSyncedHash, syncPayloadHash(localJson));
  });

  test('legacy 60k-KDF cloud copy is migrated to the v2 KDF and rotated auth on enableSync', () async {
    final legacy = await deriveLegacySyncKeys(email: email, passphrase: pass);
    final keys = await deriveSyncKeys(email: email, passphrase: pass);
    expect(legacy.keyBytes, isNot(keys.keyBytes));
    final backend = _FakeBackend();
    final cloudJson = _json(_payload(
      addons: [_addon('https://legacy.example')],
      profilesData: {
        'main': _profileData(settings: _settings(accent: 'ocean')),
      },
    ));
    backend.seed(
      accountId: legacy.accountId,
      authToken: legacy.authToken,
      blob: await SyncPayloadCodec.encrypt(cloudJson, legacy.keyBytes),
      revision: 3,
    );

    // Fresh device (no sync config), same email + passphrase.
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = Storage(prefs, secureStore: MemorySecureStore());
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: email, name: 'New Device', password: 'password123');
    final state = AppState(storage, accounts, syncClient: backend.syncClient());
    await state.init();
    addTearDown(state.dispose);

    await state.enableSync(serverUrl: 'https://sync.example', passphrase: pass);

    final rec = backend.records[keys.accountId]!;
    expect(rec['revision'], 4);
    expect(rec['authHash'], crypto.sha256.convert(utf8.encode(keys.authToken)).toString());
    expect(rec['authHash'], isNot(crypto.sha256.convert(utf8.encode(legacy.authToken)).toString()));
    // Cloud blob now decrypts with the v2 key and no longer with the legacy key.
    final migratedJson = jsonEncode(await _decryptCloud(backend, keys.accountId, keys.keyBytes));
    expect(syncPayloadHash(migratedJson), syncPayloadHash(cloudJson));
    await expectLater(SyncPayloadCodec.decrypt(rec['blob'] as String, legacy.keyBytes), throwsA(isA<SyncCryptoException>()));

    expect(state.addons.map((a) => a.url).toList(), ['https://legacy.example']);
    expect(state.settings.accent, 'ocean');
    expect(state.syncMessage, 'Restored your data from the cloud · security upgraded');
    expect(state.syncConfig!.kdfVersion, 2);
    expect(state.syncConfig!.keyBase64, base64Encode(keys.keyBytes));
    expect(state.syncConfig!.lastRevision, 4);

    // Subsequent syncs use the rotated auth token and need no upload.
    final putsAfterEnable = backend.puts;
    await state.syncNow();
    expect(backend.puts, putsAfterEnable);
    expect(state.syncMessage, 'Up to date');
  });

  test('wrong passphrase is still rejected after migration and leaves the cloud copy untouched', () async {
    final legacy = await deriveLegacySyncKeys(email: email, passphrase: pass);
    final keys = await deriveSyncKeys(email: email, passphrase: pass);
    final backend = _FakeBackend();
    final legacyBlob = await SyncPayloadCodec.encrypt(_json(_payload()), legacy.keyBytes);
    backend.seed(accountId: keys.accountId, authToken: legacy.authToken, blob: legacyBlob, revision: 3);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = Storage(prefs, secureStore: MemorySecureStore());
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: email, name: 'Intruder', password: 'password123');
    final state = AppState(storage, accounts, syncClient: backend.syncClient());
    await state.init();
    addTearDown(state.dispose);

    await expectLater(
      state.enableSync(serverUrl: 'https://sync.example', passphrase: 'definitely-wrong-pass'),
      throwsA(isA<SyncException>().having((e) => e.message, 'message', contains('Wrong passphrase'))),
    );
    expect(backend.puts, 0);
    expect(backend.records[keys.accountId]!['revision'], 3);
    expect(backend.records[keys.accountId]!['blob'], legacyBlob);
    expect(state.syncConfig, isNull);
  });

  test('older local config hitting a migrated cloud copy gets a re-enable hint instead of silent failure', () async {
    final legacy = await deriveLegacySyncKeys(email: email, passphrase: pass);
    final keys = await deriveSyncKeys(email: email, passphrase: pass);
    final backend = _FakeBackend();
    final baseJson = _json(_payload());
    // Cloud record already uses the new v2 auth hash, but this device still
    // has a legacy key/config.
    backend.seed(accountId: keys.accountId, authToken: keys.authToken, blob: await SyncPayloadCodec.encrypt(baseJson, keys.keyBytes), revision: 2);
    final state = await _openSeeded(
      backend: backend,
      localPayload: jsonDecode(baseJson) as Map<String, dynamic>,
      keyBytes: legacy.keyBytes,
      basePayloadJson: baseJson,
      syncConfig: SyncConfig(
        serverUrl: 'https://sync.example',
        keyBase64: base64Encode(legacy.keyBytes),
        lastRevision: 1,
        lastSyncedHash: syncPayloadHash(baseJson),
        kdfVersion: 1,
      ),
    );
    addTearDown(state.dispose);

    await expectLater(
      state.syncNow(),
      throwsA(isA<SyncException>().having((e) => e.message, 'message', contains('newer security format'))),
    );
    expect(state.syncError, contains('Turn sync off and on again'));
  });

  test('transient server failures are retried inside syncNow and succeed', () async {
    final keys = await deriveSyncKeys(email: email, passphrase: pass);
    final backend = _FakeBackend();
    final baseJson = _json(_payload());
    backend.seed(accountId: keys.accountId, authToken: keys.authToken, blob: await SyncPayloadCodec.encrypt(baseJson, keys.keyBytes), revision: 5);
    backend.failNextGet.addAll([503, 502]);
    backend.failNextPut.add(503);
    final localJson = _json(_payload(addons: [_addon('https://b.local')]));
    final state = await _openSeeded(
      backend: backend,
      localPayload: jsonDecode(localJson) as Map<String, dynamic>,
      keyBytes: keys.keyBytes,
      basePayloadJson: baseJson,
      syncConfig: SyncConfig(
        serverUrl: 'https://sync.example',
        keyBase64: base64Encode(keys.keyBytes),
        lastRevision: 5,
        lastSyncedHash: syncPayloadHash(baseJson),
        kdfVersion: 2,
      ),
    );
    addTearDown(state.dispose);

    await state.syncNow();
    expect(backend.gets, 3); // two 5xx failures + success
    expect(backend.puts, 2); // one 5xx failure + success
    expect(backend.records[keys.accountId]!['revision'], 6);
    expect(state.syncMessage, 'Synced to the cloud');
    expect(state.syncError, isNull);
  });
}
