import 'package:flutter_test/flutter_test.dart';
import 'package:vela/core/m3u.dart';

void main() {
  group('M3U parser', () {
    test('parses attributes, names with commas, groups, logos and VLC headers', () {
      const m3u = '\uFEFF#EXTM3U\r\n'
          '#EXTINF:-1 tvg-id="aurora" tvg-name="Aurora News" tvg-logo="http://img/a.png" group-title="News, World",Aurora News, Live\r\n'
          '#EXTVLCOPT:http-user-agent=VelaTest/1.0\r\n'
          '#EXTVLCOPT:http-referrer=https://example.com/\r\n'
          'http://stream.example/aurora.m3u8?token=abc\r\n'
          '#EXTINF:-1 group-title="Sports",Sport One\r\n'
          'https://stream.example/sport.m3u8\r\n'
          '#EXTINF:-1 tvg-name="Fallback Name"\r\n'
          '#EXTGRP: Documentary\r\n'
          'http://stream.example/fallback.m3u8\r\n';

      final channels = parseM3u(m3u);
      expect(channels.length, 3);

      final aurora = channels[0];
      expect(aurora.id, 'aurora');
      expect(aurora.name, 'Aurora News, Live');
      expect(aurora.group, 'News, World');
      expect(aurora.logo, 'http://img/a.png');
      expect(aurora.url, 'http://stream.example/aurora.m3u8?token=abc');
      expect(aurora.headers['User-Agent'], 'VelaTest/1.0');
      expect(aurora.headers['Referer'], 'https://example.com/');

      final sport = channels[1];
      expect(sport.name, 'Sport One');
      expect(sport.group, 'Sports');
      expect(sport.logo, isNull);
      expect(sport.id, startsWith('ch_'));

      final fallback = channels[2];
      expect(fallback.name, 'Fallback Name');
      expect(fallback.group, 'Documentary');
      expect(fallback.url, 'http://stream.example/fallback.m3u8');
    });

    test('skips non-http entries, keeps URL-derived names and deduplicates', () {
      const m3u = '''
#EXTM3U
#EXTINF:-1 group-title="Radio",Local Radio
rtmp://example.com/live
#EXTINF:-1,Direct Stream
http://example.com/live/stream.ts
#EXTINF:-1,Direct Stream
http://example.com/live/stream.ts
#EXTINF:-1,Another
ftp://example.com/file.m3u8
http://example.com/one/two.m3u8
''';

      final channels = parseM3u(m3u);
      expect(channels.length, 2);
      expect(channels[0].name, 'Direct Stream');
      expect(channels[0].group, 'Uncategorised');
      // The unsupported entry resets pending #EXTINF state; the next URL uses
      // its last path segment as the name.
      expect(channels[1].name, 'two.m3u8');
      expect(channels[1].url, 'http://example.com/one/two.m3u8');
    });

    test('returns empty list for playlists with no http streams', () {
      expect(parseM3u('#EXTM3U\n#EXTINF:-1,Nothing\n'), isEmpty);
      expect(parseM3u('not a playlist'), isEmpty);
    });
  });

  group('M3U EPG link detection', () {
    test('reads x-tvg-url and url-tvg from the EXT M3U header', () {
      expect(
        parseM3uEpgUrl('#EXTM3U x-tvg-url="http://example.com/epg.xml"\n#EXTINF:-1,A\nhttp://a'),
        'http://example.com/epg.xml',
      );
      expect(
        parseM3uEpgUrl('\uFEFF#EXTM3U url-tvg="https://example.com/guide.xml" tvg-shift=0\n'),
        'https://example.com/guide.xml',
      );
      expect(
        parseM3uEpgUrl('#EXTM3U x-tvg-url="https://a.example/e1.xml,https://b.example/e2.xml"'),
        'https://a.example/e1.xml',
      );
    });

    test('ignores missing, non-http or non-header EPG links', () {
      expect(parseM3uEpgUrl('#EXTM3U\n#EXTINF:-1,A\nhttp://a'), isNull);
      expect(parseM3uEpgUrl('#EXTM3U x-tvg-url="ftp://example.com/epg.xml"'), isNull);
      expect(parseM3uEpgUrl('#EXTM3U\n#EXTINF:-1,x-tvg-url="http://example.com/epg.xml",A\nhttp://a'), isNull);
    });
  });
}
