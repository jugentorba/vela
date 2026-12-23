import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/secure_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PlaylistConfig local content round-trips and isLocal works', () {
    const local = PlaylistConfig(url: 'local:abc', name: 'Local list', content: '#EXTM3U\nhttp://x');
    expect(local.isLocal, isTrue);
    final parsed = PlaylistConfig.fromJson(local.toJson());
    expect(parsed.content, contains('#EXTM3U'));
    expect(parsed.isLocal, isTrue);
    expect(local.toJson()['content'], isNotNull);
    const remote = PlaylistConfig(url: 'http://x/list.m3u', name: 'Remote');
    expect(remote.isLocal, isFalse);
    expect(remote.toJson().containsKey('content'), isFalse);
  });

  test('addLocalPlaylist validates, caches channels, persists in secure storage and reparses', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'local@example.com', name: 'Owner', password: 'password123');
    final secure = MemorySecureStore();
    final state = AppState(await Storage.open(secureStore: secure), accounts);
    await state.init();

    const m3u = '#EXTM3U x-tvg-url="http://epg.example/guide.xml"\n'
        '#EXTINF:-1 tvg-id="one" group-title="News",Local One\n'
        'http://stream.example/one.m3u8\n'
        '#EXTINF:-1 group-title="Sports",Local Two\n'
        'http://stream.example/two.m3u8\n';
    await expectLater(state.addLocalPlaylist(''), throwsA(isA<PlaylistException>()));
    await expectLater(state.addLocalPlaylist('not a playlist'), throwsA(isA<PlaylistException>()));
    await expectLater(state.addLocalPlaylist('#EXTM3U\n# just comments\n'), throwsA(isA<PlaylistException>()));
    await expectLater(
      state.addLocalPlaylist('#EXTM3U\n#EXTINF:-1,Bad epg\nhttp://x/1.m3u8\n', epgUrl: 'ftp://nope'),
      throwsA(isA<PlaylistException>()),
    );

    final cfg = await state.addLocalPlaylist(m3u, name: 'My local');
    expect(cfg.isLocal, isTrue);
    expect(cfg.url, startsWith('local:'));
    expect(cfg.name, 'My local');
    expect(cfg.epgUrl, 'http://epg.example/guide.xml');
    expect(state.playlists.single.content, contains('Local One'));
    expect(state.countChannelsForPlaylist(cfg.url), 2);
    await state.refreshPlaylists();
    expect(state.countChannelsForPlaylist(cfg.url), 2);

    // Persisted in secure storage, not SharedPreferences.
    expect(prefs.getString('vela.playlists.v1'), isNull);
    expect(secure.snapshot['vela.playlists.v1'], contains('Local One'));

    // Fresh AppState over the same secure store reloads and re-parses local content.
    final reopened = AppState(await Storage.open(secureStore: secure), accounts);
    await reopened.init();
    await reopened.refreshPlaylists();
    expect(reopened.playlists.single.isLocal, isTrue);
    expect(reopened.playlists.single.name, 'My local');
    expect(reopened.countChannelsForPlaylist(cfg.url), 2);

    final epgless = await reopened.addLocalPlaylist('#EXTM3U\n#EXTINF:-1,Only One\nhttp://stream.example/only.m3u8\n');
    expect(epgless.name, 'Local playlist');
    expect(epgless.epgUrl, isEmpty);
    expect(reopened.countChannelsForPlaylist(epgless.url), 1);

    await Future<void>.delayed(const Duration(milliseconds: 80));
    state.dispose();
    reopened.dispose();
  });
}
