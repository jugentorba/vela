import 'package:flutter_test/flutter_test.dart';
import 'package:vela/core/addon_client.dart';
import 'package:vela/core/stream_ranker.dart';
import 'package:vela/core/subtitles.dart';
import 'package:vela/models/models.dart';

void main() {
  group('addon manifest parsing', () {
    test('reads resources, catalogs and searchable extras', () {
      final manifest = AddonManifest.fromJson({
        'id': 'app.vela.test',
        'name': 'Test Addon',
        'version': '1.0.0',
        'types': ['movie', 'series'],
        'resources': ['catalog', 'meta', 'stream', 'subtitles'],
        'idPrefixes': ['vela-'],
        'catalogs': [
          {
            'type': 'movie',
            'id': 'movies',
            'name': 'Movies',
            'extra': [
              {'name': 'search', 'isRequired': false},
            ],
          }
        ],
      });
      expect(manifest.name, 'Test Addon');
      expect(manifest.supports('meta', 'movie', 'vela-orbit'), isTrue);
      expect(manifest.supports('meta', 'movie', 'tt123'), isFalse);
      expect(manifest.catalogs.single.searchable, isTrue);
    });

    test('supports object resources and missing idPrefixes', () {
      final manifest = AddonManifest.fromJson({
        'id': 'x',
        'name': 'X',
        'version': '1',
        'types': ['movie'],
        'resources': [
          {'name': 'stream', 'types': ['movie']},
        ],
      });
      expect(manifest.supports('stream', 'movie', 'anything'), isTrue);
      expect(manifest.supports('stream', 'series', 'anything'), isFalse);
      expect(manifest.supports('catalog', 'movie', 'anything'), isFalse);
    });
  });

  group('normalizeBaseUrl', () {
    test('strips manifest.json and trailing slash', () {
      expect(AddonClient.normalizeBaseUrl('https://addon.example.com/manifest.json'), 'https://addon.example.com');
      expect(AddonClient.normalizeBaseUrl('http://10.0.2.2:8899/manifest.json'), 'http://10.0.2.2:8899');
      expect(AddonClient.normalizeBaseUrl('https://addon.example.com/sub/'), 'https://addon.example.com/sub');
      expect(AddonClient.normalizeBaseUrl('http://host:1234/cfg/manifest.json'), 'http://host:1234/cfg');
    });

    test('rejects bad input', () {
      expect(() => AddonClient.normalizeBaseUrl(''), throwsA(isA<AddonException>()));
      expect(() => AddonClient.normalizeBaseUrl('not a url'), throwsA(isA<AddonException>()));
      expect(() => AddonClient.normalizeBaseUrl('ftp://example.com/manifest.json'), throwsA(isA<AddonException>()));
    });
  });

  group('stream ranking', () {
    final entries = [
      {
        'name': 'Addon\n720p',
        'title': 'Clip 720p WEB',
        'url': 'http://example.com/720.mp4',
      },
      {
        'name': 'Addon\n1080p',
        'title': 'Clip 1080p WEB-DL',
        'url': 'http://example.com/1080.mp4',
        'behaviorHints': {'videoSize': 4200000000},
      },
      {
        'name': 'Addon\n2160p',
        'title': 'Clip 2160p REMUX',
        'url': 'http://example.com/2160.mp4',
      },
      {
        'name': 'Torrent',
        'title': 'Hash only',
        'infoHash': 'abc123',
      },
      {
        'name': 'Cam',
        'title': 'Movie 1080p CAM',
        'url': 'http://example.com/cam.mp4',
      },
    ];

    test('ranks playable sources by quality and drops torrents to unsupported', () {
      final parsed = entries
          .map((e) => StreamRanker.fromJson(Map<String, dynamic>.from(e), addonName: 'Test', addonUrl: 'http://example.com'))
          .toList();
      final ranked = StreamRanker.rank(parsed);
      expect(ranked.first.url, 'http://example.com/2160.mp4');
      expect(ranked[1].url, 'http://example.com/1080.mp4');
      expect(ranked[2].url, 'http://example.com/720.mp4');
      expect(ranked[3].url, 'http://example.com/cam.mp4');
      expect(ranked.last.playable, isFalse);
      expect(ranked.last.unsupportedReason, contains('Torrent'));
      expect(ranked[1].qualityTag, '1080p');
      expect(ranked[1].sourceTier, 'WEB-DL');
    });

    test('parses proxy headers and 4K tag', () {
      final c = StreamRanker.fromJson({
        'name': '4K',
        'url': 'https://example.com/a.mkv',
        'behaviorHints': {
          'proxyHeaders': {
            'request': {'Referer': 'https://example.com', 'User-Agent': 'VelaTest'},
          },
        },
      }, addonName: 'A', addonUrl: 'http://a');
      expect(c.qualityTag, '4K');
      expect(c.headers['Referer'], 'https://example.com');
    });
  });

  group('subtitles', () {
    test('parses SRT and finds the active cue', () {
      const srt = '1\n00:00:00,500 --> 00:00:04,500\nHello <i>there</i>\n\n2\n00:00:05,000 --> 00:00:09,000\nSecond line\ncontinued\n';
      final cues = parseSubtitleCues(srt);
      expect(cues.length, 2);
      expect(cues.first.text, 'Hello there');
      expect(activeCueAt(cues, 1000)?.text, 'Hello there');
      expect(activeCueAt(cues, 6000)?.text, 'Second line\ncontinued');
      expect(activeCueAt(cues, 4500), isNull);
    });

    test('parses WebVTT timestamps', () {
      const vtt = 'WEBVTT\n\n00:01.000 --> 00:02.500\nHi\n';
      final cues = parseSubtitleCues(vtt);
      expect(cues.single.startMs, 1000);
      expect(cues.single.endMs, 2500);
      expect(cues.single.text, 'Hi');
    });
  });
}
