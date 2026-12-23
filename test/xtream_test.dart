import 'package:flutter_test/flutter_test.dart';
import 'package:vela/core/xtream_client.dart';
import 'package:vela/models/models.dart';

void main() {
  group('Xtream server URL normalization', () {
    test('accepts bare hosts, trailing slashes, player_api.php and paths', () {
      expect(XtreamClient.normalizeServer('http://host:8080'), 'http://host:8080');
      expect(XtreamClient.normalizeServer('host:8080/'), 'http://host:8080');
      expect(XtreamClient.normalizeServer('http://host:8080/player_api.php'), 'http://host:8080');
      expect(XtreamClient.normalizeServer('https://host:443/sub/'), 'https://host/sub');
      expect(XtreamClient.normalizeServer('https://host/player_api.php?username=x'), 'https://host');
      expect(XtreamClient.normalizeServer('  http://host:1234/  '), 'http://host:1234');
    });

    test('rejects empty or invalid servers', () {
      expect(() => XtreamClient.normalizeServer(''), throwsA(isA<XtreamException>()));
      expect(() => XtreamClient.normalizeServer('   '), throwsA(isA<XtreamException>()));
      expect(() => XtreamClient.normalizeServer('ftp://host'), throwsA(isA<XtreamException>()));
      expect(() => XtreamClient.normalizeServer('not a url with spaces'), throwsA(isA<XtreamException>()));
    });
  });

  group('Xtream URLs and account model', () {
    const account = XtreamAccount(
      server: 'http://host:8080',
      username: 'user name',
      password: 'p@ss/word',
      name: '',
    );

    test('builds API URLs with credentials and action', () {
      final base = XtreamClient.apiUri(account);
      expect(base.path, '/player_api.php');
      expect(base.queryParameters['username'], 'user name');
      expect(base.queryParameters['password'], 'p@ss/word');
      expect(base.queryParameters.containsKey('action'), isFalse);
      final cats = XtreamClient.apiUri(account, action: 'get_live_categories');
      expect(cats.queryParameters['action'], 'get_live_categories');
    });

    test('builds XMLTV and encoded live stream URLs', () {
      final xmltv = XtreamClient.xmltvUrl(account);
      expect(xmltv, startsWith('http://host:8080/xmltv.php?'));
      expect(Uri.parse(xmltv).queryParameters['username'], 'user name');

      final hls = XtreamClient.liveStreamUrl(account, '101');
      expect(hls, 'http://host:8080/live/user%20name/p%40ss%2Fword/101.m3u8');
      expect(XtreamClient.liveStreamUrl(account, '101', extension: 'ts'), endsWith('/101.ts'));
    });

    test('display name falls back to username@host and round-trips', () {
      expect(account.displayName, 'user name@host:8080');
      final named = account.copyWith(name: 'My Provider');
      expect(named.displayName, 'My Provider');
      final restored = XtreamAccount.fromJson(named.toJson());
      expect(restored.server, account.server);
      expect(restored.username, account.username);
      expect(restored.password, account.password);
      expect(restored.name, 'My Provider');
      expect(restored.key, 'http://host:8080|user name');
      expect(XtreamAccount.fromJson({'server': 'http://h', 'username': 'u', 'password': 'p', 'enabled': false}).enabled, isFalse);
    });
  });
}
