import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/data/secure_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('MemorySecureStore reads, writes and deletes values', () async {
    final store = MemorySecureStore();
    expect(await store.read('a'), isNull);
    await store.write('a', '1');
    await store.write('b', '2');
    expect(await store.read('a'), '1');
    expect(store.snapshot, {'a': '1', 'b': '2'});
    await store.delete('a');
    expect(await store.read('a'), isNull);
    await store.deleteAll();
    expect(store.snapshot, isEmpty);
  });

  test('Storage.open migrates legacy plaintext secrets into secure storage and cleans prefs', () async {
    const sync = SyncConfig(serverUrl: 'https://sync.example', keyBase64: 'c2VjcmV0', lastRevision: 3, enabled: true);
    const xtream = XtreamAccount(server: 'http://xtream.example', username: 'demo', password: 'secret', name: 'IPTV');
    const playlist = PlaylistConfig(url: 'http://user:pass@host/playlist.m3u', name: 'My list');
    SharedPreferences.setMockInitialValues({
      'vela.sync.v1': jsonEncode(sync.toJson()),
      'vela.xtream.v1': jsonEncode([xtream.toJson()]),
      'vela.playlists.v1': jsonEncode([playlist.toJson()]),
      'vela.addons.v1': jsonEncode([
        {'url': 'http://addon.example/manifest.json', 'enabled': true},
      ]),
    });
    final prefs = await SharedPreferences.getInstance();
    final secure = MemorySecureStore();
    final storage = await Storage.open(secureStore: secure);

    // Plaintext legacy secret keys are removed from prefs; non-secrets stay.
    expect(prefs.getString('vela.sync.v1'), isNull);
    expect(prefs.getString('vela.xtream.v1'), isNull);
    expect(prefs.getString('vela.playlists.v1'), isNull);
    expect(prefs.getString('vela.addons.v1'), contains('addon.example'));
    expect(secure.snapshot.keys.toSet(), {'vela.sync.v1', 'vela.xtream.v1', 'vela.playlists.v1'});
    expect(secure.snapshot['vela.sync.v1'], contains('sync.example'));
    expect(secure.snapshot['vela.xtream.v1'], contains('secret'));
    expect(secure.snapshot['vela.playlists.v1'], contains('user:pass'));

    // Loaders still return the migrated data.
    expect(storage.loadSyncConfig()?.serverUrl, 'https://sync.example');
    expect(storage.loadSyncConfig()?.keyBase64, 'c2VjcmV0');
    expect(storage.loadXtreamAccounts().single.password, 'secret');
    expect(storage.loadPlaylists().single.url, 'http://user:pass@host/playlist.m3u');

    // New writes go to secure storage, never back to prefs.
    const updatedXtream = XtreamAccount(server: 'http://new.example', username: 'u', password: 'p', name: 'New');
    await storage.saveXtreamAccounts([updatedXtream]);
    await storage.savePlaylists([const PlaylistConfig(url: 'http://a.example/list.m3u', name: 'List')]);
    await storage.saveSyncConfig(sync.copyWith(lastRevision: 4));
    expect(prefs.getString('vela.sync.v1'), isNull);
    expect(prefs.getString('vela.xtream.v1'), isNull);
    expect(prefs.getString('vela.playlists.v1'), isNull);
    expect(secure.snapshot['vela.xtream.v1'], contains('new.example'));
    expect(secure.snapshot['vela.sync.v1'], contains('"lastRevision":4'));

    // A fresh Storage over the same secure store sees the persisted secrets.
    final reopened = await Storage.open(secureStore: secure);
    expect(reopened.loadXtreamAccounts().single.server, 'http://new.example');
    expect(reopened.loadSyncConfig()?.lastRevision, 4);
    expect(reopened.loadPlaylists().single.url, 'http://a.example/list.m3u');

    // clearSyncConfig / clearUserData remove secrets from secure storage.
    await reopened.clearSyncConfig();
    expect(await secure.read('vela.sync.v1'), isNull);
    expect(reopened.loadSyncConfig(), isNull);
    await reopened.clearUserData();
    expect(secure.snapshot, isEmpty);
    expect(reopened.loadXtreamAccounts(), isEmpty);
    expect(reopened.loadPlaylists(), isEmpty);
  });

  test('migration keeps an existing secure value over a stale prefs copy', () async {
    SharedPreferences.setMockInitialValues({
      'vela.xtream.v1': jsonEncode([
        const XtreamAccount(server: 'http://old.example', username: 'old', password: 'old').toJson(),
      ]),
    });
    final prefs = await SharedPreferences.getInstance();
    final secure = MemorySecureStore({
      'vela.xtream.v1': jsonEncode([
        const XtreamAccount(server: 'http://secure.example', username: 'u', password: 'p').toJson(),
      ]),
    });
    final storage = await Storage.open(secureStore: secure);
    expect(prefs.getString('vela.xtream.v1'), isNull);
    expect(storage.loadXtreamAccounts().single.server, 'http://secure.example');
  });
}
