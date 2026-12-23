import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/webdav_client.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/secure_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/state/app_state.dart';

const _validList = '''<?xml version="1.0" encoding="utf-8"?>
<d:multistatus xmlns:d="DAV:">
  <d:response><d:href>/dav/</d:href><d:propstat><d:prop><d:displayname>dav</d:displayname><d:resourcetype><d:collection/></d:resourcetype></d:prop></d:propstat></d:response>
  <d:response><d:href>/dav/Movies/</d:href><d:propstat><d:prop><d:displayname>Movies</d:displayname><d:resourcetype><d:collection/></d:resourcetype></d:prop></d:propstat></d:response>
  <d:response><d:href>/dav/readme.txt</d:href><d:propstat><d:prop><d:displayname>readme.txt</d:displayname><d:resourcetype/><d:getcontentlength>42</d:getcontentlength></d:prop></d:propstat></d:response>
  <d:response><d:href>/media/vela-orbit-720.mp4</d:href><d:propstat><d:prop><d:displayname>The Quiet Orbit.mp4</d:displayname><d:resourcetype/><d:getcontentlength>123</d:getcontentlength></d:prop></d:propstat></d:response>
</d:multistatus>''';

http.Client _davMock({String user = 'demo', String pass = 'secret'}) {
  return MockClient.streaming((request, bodyStream) async {
    expect(request.method, 'PROPFIND');
    expect(request.headers['Depth'], '1');
    if (request.headers['Authorization'] != WebDavClient.basicAuth(user, pass)) {
      return http.StreamedResponse(Stream.value('unauthorized'.codeUnits), 401);
    }
    return http.StreamedResponse(Stream.value(_validList.codeUnits), 207, headers: {'content-type': 'application/xml; charset=utf-8'});
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('normalizeUrl and isVideoFile', () {
    expect(WebDavClient.normalizeUrl(' https://nas.example/dav/// '), 'https://nas.example/dav');
    expect(WebDavClient.normalizeUrl('http://host:5005'), 'http://host:5005');
    expect(() => WebDavClient.normalizeUrl('ftp://nas.example/dav'), throwsA(isA<WebDavException>()));
    expect(() => WebDavClient.normalizeUrl('not a url'), throwsA(isA<WebDavException>()));
    expect(WebDavClient.isVideoFile('The Quiet Orbit.MP4'), isTrue);
    expect(WebDavClient.isVideoFile('show.mkv'), isTrue);
    expect(WebDavClient.isVideoFile('readme.txt'), isFalse);
    expect(WebDavClient.isVideoFile('noext'), isFalse);
  });

  test('parseMultistatus resolves entries, prefers displayname, skips self and sorts folders first', () {
    final entries = WebDavClient.parseMultistatus(_validList, 'https://nas.example/dav/');
    expect(entries.map((e) => e.name).toList(), ['Movies', 'readme.txt', 'The Quiet Orbit.mp4']);
    expect(entries.first.isDirectory, isTrue);
    expect(entries.first.url, 'https://nas.example/dav/Movies/');
    expect(entries[1].isDirectory, isFalse);
    expect(entries[1].sizeBytes, 42);
    expect(entries[2].isDirectory, isFalse);
    expect(entries[2].url, 'https://nas.example/media/vela-orbit-720.mp4');
    expect(entries[2].sizeBytes, 123);
    expect(() => WebDavClient.parseMultistatus('<not-xml', 'https://x/'), throwsA(isA<WebDavException>()));
  });

  test('WebDavClient.list sends auth and maps HTTP errors', () async {
    final client = WebDavClient(_davMock());
    final entries = await client.list('https://nas.example/dav', username: 'demo', password: 'secret');
    expect(entries, hasLength(3));

    await expectLater(
      client.list('https://nas.example/dav/', username: 'demo', password: 'wrong'),
      throwsA(isA<WebDavException>().having((e) => e.message, 'message', contains('Wrong username or password'))),
    );

    final notFound = WebDavClient(MockClient((_) async => http.Response('nope', 404)));
    await expectLater(
      notFound.list('https://nas.example/missing/', username: 'a', password: 'b'),
      throwsA(isA<WebDavException>().having((e) => e.message, 'message', contains('not found'))),
    );

    final serverError = WebDavClient(MockClient((_) async => http.Response('oops', 500)));
    await expectLater(
      serverError.list('https://nas.example/dav/', username: 'a', password: 'b'),
      throwsA(isA<WebDavException>().having((e) => e.message, 'message', contains('returned 500'))),
    );
  });

  test('AppState adds, browses, disables and removes a WebDAV server using secure storage', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'dav@example.com', name: 'Owner', password: 'password123');
    final secure = MemorySecureStore();
    final storage = await Storage.open(secureStore: secure);
    final state = AppState(storage, accounts, webDavClient: WebDavClient(_davMock()));
    await state.init();

    await expectLater(
      state.addWebDavServer(url: 'ftp://bad', username: 'demo', password: 'secret'),
      throwsA(isA<WebDavException>()),
    );
    await expectLater(
      state.addWebDavServer(url: 'https://nas.example/dav', username: ' ', password: 'secret'),
      throwsA(isA<WebDavException>()),
    );
    await expectLater(
      state.addWebDavServer(url: 'https://nas.example/dav', username: 'demo', password: 'wrong'),
      throwsA(isA<WebDavException>()),
    );
    expect(state.mediaServers, isEmpty);

    final server = await state.addWebDavServer(url: 'https://nas.example/dav/', username: 'demo', password: 'secret', name: 'Home NAS');
    expect(server.name, 'Home NAS');
    expect(server.displayName, 'Home NAS');
    expect(server.url, 'https://nas.example/dav');
    expect(server.kind, 'webdav');
    expect(state.mediaServers.single.id, server.id);
    expect(prefs.getString('vela.media_servers.v1'), isNull);
    expect(secure.snapshot['vela.media_servers.v1'], contains('Home NAS'));
    expect(secure.snapshot['vela.media_servers.v1'], contains('secret'));

    await expectLater(
      state.addWebDavServer(url: 'https://nas.example/dav', username: 'demo', password: 'secret'),
      throwsA(isA<WebDavException>().having((e) => e.message, 'message', contains('already added'))),
    );

    final entries = await state.browseWebDav(server);
    expect(entries.map((e) => e.name), contains('Movies'));

    // Persisted in secure storage; a fresh AppState restores it.
    final reopened = AppState(await Storage.open(secureStore: secure), accounts, webDavClient: WebDavClient(_davMock()));
    await reopened.init();
    expect(reopened.mediaServers.single.name, 'Home NAS');
    expect(reopened.mediaServers.single.password, 'secret');

    await reopened.setMediaServerEnabled(server.key, false);
    expect(reopened.mediaServers.single.enabled, isFalse);
    expect(() => reopened.browseWebDav(reopened.mediaServers.single), throwsA(isA<WebDavException>()));
    await reopened.setMediaServerEnabled(server.key, true);
    expect(reopened.mediaServers.single.enabled, isTrue);

    await reopened.removeMediaServer(server.key);
    expect(reopened.mediaServers, isEmpty);
    expect(secure.snapshot['vela.media_servers.v1'], '[]');

    await Future<void>.delayed(const Duration(milliseconds: 50));
    state.dispose();
    reopened.dispose();
  });
}
