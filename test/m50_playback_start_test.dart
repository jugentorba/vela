import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/addon_client.dart';
import 'package:vela/core/playback_support.dart';
import 'package:vela/core/stream_ranker.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';

StreamCandidate _cand(Map<String, dynamic> json) => StreamRanker.fromJson(
      json,
      addonName: 'Test Addon',
      addonUrl: 'https://addon.test',
    );

/// Addon client whose stream responses come from memory after per-addon delays,
/// so the `grace` race in AppState.fetchStreams can be timed deterministically.
class _TimedAddonClient extends AddonClient {
  _TimedAddonClient({required this.delays, required this.streams});

  final Map<String, Duration> delays;
  final Map<String, List<Map<String, dynamic>>> streams;

  @override
  Future<AddonManifest> fetchManifest(String base) async {
    return AddonManifest.fromJson({
      'id': 'addon-$base',
      'name': 'Addon $base',
      'version': '1.0.0',
      'description': '',
      'resources': [
        {'name': 'stream', 'types': ['movie']},
      ],
      'types': ['movie'],
      'catalogs': <dynamic>[],
    });
  }

  @override
  Future<List<StreamCandidate>> fetchStreams(String base, String addonName, String type, String id) async {
    await Future<void>.delayed(delays[base] ?? Duration.zero);
    return [
      for (final s in streams[base] ?? const <Map<String, dynamic>>[])
        StreamRanker.fromJson(s, addonName: addonName, addonUrl: base),
    ];
  }
}

Future<bool> _waitFor(bool Function() condition, {int tries = 400}) async {
  for (var i = 0; i < tries; i++) {
    if (condition()) return true;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  return condition();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('trailer / sample detection (M50)', () {
    test('trailers, teasers, samples and promos are marked non-playable', () {
      final cases = <Map<String, dynamic>>[
        {'url': 'https://cdn.example/movie-trailer.mp4', 'name': 'Official Trailer', 'title': 'Official Trailer'},
        {'url': 'https://cdn.example/v.mp4', 'name': 'Vela 1080p', 'title': 'Spider-Man — Official Teaser (1080p)'},
        {'url': 'https://cdn.example/v.mp4', 'name': '1080p WEB-DL', 'title': 'Spider-Man 2026', 'description': 'Sample clip 30s'},
        {'url': 'https://cdn.example/v.mp4', 'name': 'x264', 'title': 'Movie', 'behaviorHints': {'filename': 'Movie.2026.Trailer.1080p.mp4'}},
        {'url': 'https://cdn.example/media/official_trailer-1080p.mp4', 'name': 'WEB', 'title': 'Spider-Man 1080p'},
        {'url': 'https://cdn.example/v.mp4', 'name': 'Promo', 'title': 'First look at Spider-Man'},
        {'url': 'https://cdn.example/v.mp4', 'name': 'Tráiler', 'title': 'Spider-Man'},
        {'url': 'https://cdn.example/v.mp4', 'name': 'Trailers', 'title': 'Spider-Man 4K'},
        {'url': 'https://cdn.example/v.mp4', 'name': 'HD', 'title': 'Spider-Man', 'behaviorHints': {'bingeGroup': 'spider-trailer-1080'}},
      ];
      for (final json in cases) {
        final c = _cand(json);
        expect(c.isTrailer, isTrue, reason: '$json');
        expect(c.playable, isFalse, reason: '$json');
        expect(c.unsupportedReason, contains('Trailer or sample'));
      }
      expect(StreamRanker.looksLikeTrailerOrSample('Official Trailer'), isTrue);
      expect(StreamRanker.looksLikeTrailerOrSample('SAMPLE CLIP 30s'), isTrue);
      expect(StreamRanker.looksLikeTrailerOrSample('First Look'), isTrue);
      expect(StreamRanker.looksLikeTrailerOrSample('Sneak Peek'), isTrue);
    });

    test('real movies and "Trailer Park" titles are not misclassified', () {
      final real = <Map<String, dynamic>>[
        {'url': 'https://cdn.example/movie.1080p.WEB-DL.x264.mp4', 'name': '1080p WEB-DL', 'title': 'Spider-Man: Brand New Day (2026) 1080p WEB-DL x264'},
        {'url': 'https://cdn.example/spider.mkv', 'name': '4K BluRay', 'title': 'Spider-Man 2160p REMUX HEVC'},
        {'url': 'https://cdn.example/trailerpark-s01e01.mp4', 'name': '1080p WEB', 'title': 'Trailer Park Boys S01E01 1080p'},
        {'url': 'https://cdn.example/live.m3u8', 'name': '720p', 'title': 'Spider-Man live channel'},
      ];
      for (final json in real) {
        final c = _cand(json);
        expect(c.isTrailer, isFalse, reason: '$json');
        expect(c.playable, isTrue, reason: '$json');
        expect(c.unsupportedReason, isNull);
      }
      expect(StreamRanker.looksLikeTrailerOrSample('Trailer Park Boys S01E01'), isFalse);
      expect(StreamRanker.looksLikeTrailerOrSample(''), isFalse);
    });

    test('YouTube trailer streams still report the YouTube reason; trailers are never auto-picked', () {
      final yt = _cand({'ytId': 'abc123', 'name': 'Trailer'});
      expect(yt.playable, isFalse);
      expect(yt.unsupportedReason, contains('YouTube'));
      expect(yt.isTrailer, isFalse);

      final ranked = StreamRanker.rank([
        _cand({'url': 'https://cdn.example/real-720p.mp4', 'name': '720p WEB', 'title': 'Spider-Man 720p'}),
        _cand({'url': 'https://cdn.example/trailer-4k.mp4', 'name': '4K REMUX', 'title': 'Spider-Man Official Trailer 2160p REMUX'}),
      ]);
      expect(ranked.first.playable, isTrue);
      expect(ranked.first.isTrailer, isFalse);
      expect(ranked.last.isTrailer, isTrue);
      expect(ranked.last.playable, isFalse);
      final order = StreamRanker.autoPickOrder(ranked);
      expect(order.map((c) => c.isTrailer), everyElement(isFalse));
      expect(order, hasLength(1));

      final prefs = StreamRanker.applyPreferences(ranked, preferredQuality: '1080p', allowCam: false);
      expect(prefs.where((c) => c.playable).map((c) => c.isTrailer), everyElement(isFalse));
    });
  });

  group('libmpv-first hint (M50)', () {
    test('non-AVPlayer containers prefer libmpv; natively supported ones do not', () {
      for (final path in [
        'https://cdn.example/movie.mkv',
        'https://cdn.example/movie.1080p.WEB-DL.x264.mkv',
        '/private/var/mobile/Clip.MKV',
        'https://cdn.example/video.avi',
        'https://cdn.example/video.webm',
        'https://cdn.example/video.flv',
        'https://cdn.example/video.ts',
        'https://cdn.example/video.wmv',
        'https://cdn.example/video.mpg?token=abc',
      ]) {
        expect(preferLibmpvForPath(path), isTrue, reason: path);
      }
      for (final path in [
        'https://cdn.example/movie.mp4',
        'https://cdn.example/movie.1080p.web-dl.MP4?token=abc',
        'https://cdn.example/clip.m4v',
        'https://cdn.example/clip.mov',
        'https://cdn.example/live/stream.m3u8',
        'https://cdn.example/song.mp3',
        'https://cdn.example/audio.m4a',
        'https://addon.example/stream/movie/tt123',
        'https://addon.example/play/12345',
        '',
      ]) {
        expect(preferLibmpvForPath(path), isFalse, reason: path);
      }
    });
  });

  test('fetchStreams(grace:) returns after the first addon + grace instead of waiting for a slow addon', () async {
    const fast = 'https://fast.addon.test';
    const slow = 'https://slow.addon.test';
    SharedPreferences.setMockInitialValues({
      'vela.addons.v1': jsonEncode([
        {'url': fast, 'enabled': true},
        {'url': slow, 'enabled': true},
      ]),
    });
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'speed@example.com', name: 'Owner', password: 'password123');
    final client = _TimedAddonClient(
      delays: {fast: const Duration(milliseconds: 10), slow: const Duration(milliseconds: 600)},
      streams: {
        fast: [
          {'url': 'https://fast.example/a.mp4', 'name': '720p WEB', 'title': 'Spider-Man (2026) 720p WEB'},
        ],
        slow: [
          {'url': 'https://slow.example/b.mp4', 'name': '1080p WEB-DL', 'title': 'Spider-Man (2026) 1080p WEB-DL'},
          {'url': 'https://slow.example/trailer.mp4', 'name': 'Trailer', 'title': 'Spider-Man Official Trailer'},
        ],
      },
    );
    final state = AppState(Storage(prefs), accounts, addonClient: client, autoSyncAfterSignIn: false);
    await state.init();
    addTearDown(state.dispose);
    expect(await _waitFor(() => state.manifests.length == 2), isTrue);

    // Grace 120 ms: the fast addon answers at ~10 ms, the slow one at ~600 ms
    // must not delay the start.
    final sw = Stopwatch()..start();
    final quick = await state.fetchStreams('movie', 'tt1', grace: const Duration(milliseconds: 120));
    sw.stop();
    expect(quick.map((c) => c.addonName).toList(), ['Addon $fast']);
    expect(quick.single.playable, isTrue);
    expect(sw.elapsedMilliseconds, lessThan(450));

    // Default (no grace): waits for every addon — the Sources sheet path.
    final swAll = Stopwatch()..start();
    final full = await state.fetchStreams('movie', 'tt1');
    swAll.stop();
    expect(swAll.elapsedMilliseconds, greaterThanOrEqualTo(550));
    // The slow 1080p source ranks first; the trailer is kept but non-playable.
    expect(full.first.title, contains('1080p'));
    final trailer = full.singleWhere((c) => c.isTrailer);
    expect(trailer.playable, isFalse);
    expect(trailer.unsupportedReason, contains('Trailer or sample'));
    expect(full.where((c) => c.playable).length, 2);

    // Grace long enough to catch the slow addon includes both playable sources.
    final both = await state.fetchStreams('movie', 'tt1', grace: const Duration(milliseconds: 900));
    expect(both.where((c) => c.playable).length, 2);
    expect(both.any((c) => c.isTrailer), isTrue);
  });
}
