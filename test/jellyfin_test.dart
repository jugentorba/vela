import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/jellyfin_client.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/secure_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/state/app_state.dart';

http.Client _jfMock({String user = 'demo', String pass = 'secret', int status = 200}) {
  return MockClient((request) async {
    final path = request.url.path;
    if (request.method == 'POST' && path.endsWith('/Users/AuthenticateByName')) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['Username'] == user && body['Pw'] == pass && status == 200) {
        return http.Response(jsonEncode({'AccessToken': 'tok', 'User': {'Id': 'user-1'}}), 200);
      }
      return http.Response('unauthorized', 401);
    }
    if (request.method == 'GET' && path.endsWith('/Users/user-1/Items')) {
      expect(request.url.queryParameters['api_key'], 'tok');
      expect(request.url.queryParameters['IncludeItemTypes'], 'Movie,Episode');
      expect(request.headers['X-Emby-Token'], 'tok');
      return http.Response(
        jsonEncode({
          'Items': [
            {'Id': 'm1', 'Name': 'The Quiet Orbit', 'Type': 'Movie', 'ProductionYear': 2024, 'ImageTags': {'Primary': 'x'}},
            {'Id': 'e1', 'Name': 'Pilot', 'Type': 'Episode', 'SeriesName': 'Vela Test Show', 'ParentIndexNumber': 1, 'IndexNumber': 2},
          ],
        }),
        200,
      );
    }
    return http.Response('not found', 404);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('normalizeUrl, kind labels and item parsing', () {
    expect(JellyfinClient.normalizeUrl(' http://home:8096/// '), 'http://home:8096');
    expect(JellyfinClient.normalizeUrl('https://jf.example/player_api.php'), 'https://jf.example');
    expect(() => JellyfinClient.normalizeUrl('ftp://jf.example'), throwsA(isA<JellyfinException>()));
    expect(JellyfinClient.kindLabel('jellyfin'), 'Jellyfin');
    expect(JellyfinClient.kindLabel('emby'), 'Emby');
    expect(JellyfinClient.kindLabel('webdav'), 'WebDAV');

    final items = JellyfinClient.parseItems({
      'Items': [
        {'Id': 'm1', 'Name': 'The Quiet Orbit', 'Type': 'Movie', 'ProductionYear': 2024, 'ImageTags': {'Primary': 'x'}},
        {'Id': 'e1', 'Name': 'Pilot', 'Type': 'Episode', 'SeriesName': 'Vela Test Show', 'ParentIndexNumber': 1, 'IndexNumber': 2, 'ProductionYear': 2024},
        {'Id': '', 'Name': 'Broken', 'Type': 'Movie'},
        {'Id': 'm2', 'Name': 'No Poster', 'Type': 'Movie'},
      ],
    }, 'https://jf.example', 'tok');
    expect(items.map((e) => e.displayName).toList(), ['No Poster', 'The Quiet Orbit', 'Vela Test Show · S01E02 · Pilot']);
    final movie = items[1];
    expect(movie.subtitle, 'Movie · 2024');
    expect(movie.streamUrl, 'https://jf.example/Videos/m1/stream?static=true&api_key=tok');
    expect(movie.posterUrl, contains('/Items/m1/Images/Primary?'));
    expect(movie.posterUrl, contains('api_key=tok'));
    final ep = items[2];
    expect(ep.subtitle, 'Episode · 2024');
    expect(ep.posterUrl, isNull);
    expect(ep.streamUrl, contains('/Videos/e1/stream?'));
    expect(JellyfinClient.parseItems({'Items': 'bad'}, 'https://x', 't'), isEmpty);
  });

  test('JellyfinClient login/items success and error messages via mock HTTP', () async {
    final client = JellyfinClient(_jfMock());
    final session = await client.login('https://jf.example', username: 'demo', password: 'secret');
    expect(session.token, 'tok');
    expect(session.userId, 'user-1');
    final items = await client.items('https://jf.example', session);
    expect(items, hasLength(2));

    await expectLater(
      client.login('https://jf.example', username: 'demo', password: 'wrong'),
      throwsA(isA<JellyfinException>().having((e) => e.message, 'message', contains('Wrong username or password'))),
    );

    final badServer = JellyfinClient(MockClient((_) async => http.Response('<html>', 502)));
    await expectLater(
      badServer.login('https://jf.example', username: 'a', password: 'b'),
      throwsA(isA<JellyfinException>().having((e) => e.message, 'message', contains('returned 502'))),
    );

    final weird = JellyfinClient(MockClient((_) async => http.Response('{"hello":1}', 200)));
    await expectLater(
      weird.login('https://jf.example', username: 'a', password: 'b'),
      throwsA(isA<JellyfinException>().having((e) => e.message, 'message', contains('did not answer like'))),
    );
  });

  test('AppState adds, browses, checks duplicates and removes Jellyfin and Emby servers securely', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'jf@example.com', name: 'Owner', password: 'password123');
    final secure = MemorySecureStore();
    final storage = await Storage.open(secureStore: secure);
    final state = AppState(storage, accounts, jellyfinClient: JellyfinClient(_jfMock()));
    await state.init();

    await expectLater(
      state.addJellyfinServer(kind: 'other', url: 'https://jf.example', username: 'demo', password: 'secret'),
      throwsA(isA<JellyfinException>()),
    );
    await expectLater(
      state.addJellyfinServer(kind: 'jellyfin', url: 'not a url', username: 'demo', password: 'secret'),
      throwsA(isA<JellyfinException>()),
    );
    await expectLater(
      state.addJellyfinServer(kind: 'jellyfin', url: 'https://jf.example', username: 'demo', password: 'wrong'),
      throwsA(isA<JellyfinException>().having((e) => e.message, 'message', contains('Wrong username or password'))),
    );
    expect(state.mediaServers, isEmpty);

    final jf = await state.addJellyfinServer(kind: 'jellyfin', url: 'https://jf.example/', username: 'demo', password: 'secret', name: 'Home JF');
    expect(jf.kind, 'jellyfin');
    expect(jf.id, startsWith('jf'));
    expect(jf.url, 'https://jf.example');
    expect(jf.displayName, 'Home JF');
    expect(prefs.getString('vela.media_servers.v1'), isNull);
    expect(secure.snapshot['vela.media_servers.v1'], contains('Home JF'));
    expect(secure.snapshot['vela.media_servers.v1'], contains('secret'));

    await expectLater(
      state.addJellyfinServer(kind: 'jellyfin', url: 'https://jf.example', username: 'demo', password: 'secret'),
      throwsA(isA<JellyfinException>().having((e) => e.message, 'message', contains('already added'))),
    );

    final emby = await state.addJellyfinServer(kind: 'emby', url: 'https://jf.example', username: 'demo', password: 'secret', name: 'Home Emby');
    expect(emby.kind, 'emby');
    expect(emby.id, startsWith('emby'));
    expect(state.mediaServers, hasLength(2));

    final items = await state.browseJellyfin(jf);
    expect(items.map((e) => e.id), ['m1', 'e1']);

    final reopened = AppState(await Storage.open(secureStore: secure), accounts, jellyfinClient: JellyfinClient(_jfMock()));
    await reopened.init();
    expect(reopened.mediaServers.map((s) => s.kind).toList(), ['jellyfin', 'emby']);
    expect(reopened.mediaServers.first.password, 'secret');
    await reopened.setMediaServerEnabled(jf.key, false);
    await expectLater(reopened.browseJellyfin(reopened.mediaServers.first), throwsA(isA<JellyfinException>()));
    await reopened.removeMediaServer(emby.key);
    expect(reopened.mediaServers.single.kind, 'jellyfin');

    await Future<void>.delayed(const Duration(milliseconds: 50));
    state.dispose();
    reopened.dispose();
  });
}
