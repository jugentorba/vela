import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/download_policy.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/local_media_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/screens/local_media_screen.dart';
import 'package:vela/state/app_state.dart';

/// Client whose response stream is fed by the test, so cancellation can be
/// exercised mid-download. [close] ends the stream (like aborting a socket).
class _StreamingClient extends http.BaseClient {
  final StreamController<List<int>> controller = StreamController<List<int>>();
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(
      controller.stream,
      200,
      contentLength: 10000,
      headers: {'content-type': 'video/mp4'},
    );
  }

  @override
  void close() {
    closed = true;
    if (!controller.isClosed) unawaited(controller.close());
  }
}

/// Serves canned responses with explicit status/headers/content-length so the
/// error branches (HTTP errors, HTML pages, oversized files) can be tested.
class _CannedClient extends http.BaseClient {
  _CannedClient(this.handler);

  final http.StreamedResponse Function(http.BaseRequest request) handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async => handler(request);
}

Future<({AppState state, SharedPreferences prefs, LocalMediaStore store, Directory tmp})> _setup(
  http.Client Function() factory,
) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final tmp = await Directory.systemTemp.createTemp('vela_download_test_');
  final accounts = AccountStore(prefs, iterations: 25);
  await accounts.createAccount(email: 'downloads@example.com', name: 'Owner', password: 'password123');
  final store = LocalMediaStore(Directory('${tmp.path}/support'));
  final state = AppState(
    Storage(prefs),
    accounts,
    localMediaStore: store,
    downloadClientFactory: factory,
    autoSyncAfterSignIn: false,
  );
  await state.init();
  addTearDown(() async {
    state.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });
  return (state: state, prefs: prefs, store: store, tmp: tmp);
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

  group('download policy (M46)', () {
    test('only direct http(s) video file links are downloadable', () {
      expect(isDownloadableVideoUrl('https://files.example.com/media/My%20Clip.mp4'), isTrue);
      expect(isDownloadableVideoUrl('http://host:8080/clip.webm?token=abc'), isTrue);
      expect(isDownloadableVideoUrl('https://cdn.example.com/VIDEO.MKV'), isTrue);
      expect(isDownloadableVideoUrl('https://cdn.example.com/movie.m4v'), isTrue);
      expect(isDownloadableVideoUrl('https://cdn.example.com/archive.avi'), isTrue);

      // Playlists, stream manifests, addon endpoints and web pages are not files.
      expect(isDownloadableVideoUrl('https://cdn.example.com/live/stream.m3u8'), isFalse);
      expect(isDownloadableVideoUrl('https://cdn.example.com/playlist.m3u'), isFalse);
      expect(isDownloadableVideoUrl('https://cdn.example.com/manifest.mpd'), isFalse);
      expect(isDownloadableVideoUrl('https://cdn.example.com/video.ism/manifest'), isFalse);
      expect(isDownloadableVideoUrl('https://addon.example.com/stream/movie/tt123.json'), isFalse);
      expect(isDownloadableVideoUrl('https://example.com/watch?v=mp4'), isFalse);
      expect(isDownloadableVideoUrl('https://example.com/page.html'), isFalse);
      expect(isDownloadableVideoUrl('ftp://host/clip.mp4'), isFalse);
      expect(isDownloadableVideoUrl('/local/clip.mp4'), isFalse);
      expect(isDownloadableVideoUrl(''), isFalse);
      expect(isDownloadableVideoUrl('https://host/.mp4'), isFalse);
    });

    test('downloadFileNameFromUrl decodes the last path segment', () {
      expect(downloadFileNameFromUrl('https://host/media/My%20Clip.mp4?token=1'), 'My Clip.mp4');
      expect(downloadFileNameFromUrl('https://host/a/b/c.webm'), 'c.webm');
      expect(downloadFileNameFromUrl('https://host/'), '');
      expect(downloadFileNameFromUrl('not a url'), '');
    });
  });

  test('startDownload saves a direct video file as a playable local file', () async {
    final bytes = List<int>.generate(6000, (i) => i % 251);
    final requests = <String>[];
    final d = await _setup(() => MockClient((req) async {
          requests.add(req.url.toString());
          return http.Response.bytes(bytes, 200, headers: {'content-type': 'video/mp4', 'content-length': '${bytes.length}'});
        }));

    final task = await d.state.startDownload('https://files.example.com/My%20Clip.mp4?token=abc', name: 'Holiday');
    expect(task, isNotNull);
    expect(task!.name, 'Holiday.mp4');
    expect(task.status, DownloadStatus.downloading);
    expect(await _waitFor(() => requests.isNotEmpty), isTrue);
    expect(requests, ['https://files.example.com/My%20Clip.mp4?token=abc']);

    expect(await _waitFor(() => d.state.downloads.first.status != DownloadStatus.downloading), isTrue);
    final done = d.state.downloads.first;
    expect(done.status, DownloadStatus.done);
    expect(done.error, isNull);
    expect(done.receivedBytes, bytes.length);
    expect(done.totalBytes, bytes.length);
    expect(done.progress, 1.0);

    final saved = d.state.localMedia.single;
    expect(saved.name, 'Holiday.mp4');
    expect(saved.sizeBytes, bytes.length);
    expect(done.mediaId, saved.id);
    expect(await File(saved.path).readAsBytes(), bytes);
    // Persisted in the device-local library (never in the synced settings).
    expect(Storage(d.prefs).loadLocalMedia().single.id, saved.id);
    // Playable offline through the local-file queue helper.
    final target = localFileTarget(saved);
    expect(target.preCandidates!.single.localPath, saved.path);

    // A finished task can be dismissed without touching the saved file.
    d.state.dismissDownload(done.id);
    expect(d.state.downloads, isEmpty);
    expect(d.state.localMedia.single.id, saved.id);
    expect(await File(saved.path).exists(), isTrue);
  });

  test('default name comes from the URL; duplicate names get their own file', () async {
    final d = await _setup(() => MockClient((req) async => http.Response.bytes([1, 2, 3], 200, headers: {'content-type': 'video/mp4'})));
    final first = await d.state.startDownload('https://files.example.com/My%20Clip.mp4');
    expect(first!.name, 'My Clip.mp4');
    final second = await d.state.startDownload('https://files.example.com/My%20Clip.mp4');
    expect(second!.name, 'My Clip.mp4');
    expect(await _waitFor(() => d.state.downloads.every((t) => t.status == DownloadStatus.done)), isTrue);
    expect(d.state.localMedia, hasLength(2));
    expect(d.state.localMedia[0].id, isNot(d.state.localMedia[1].id));
    expect(d.state.localMedia[0].path, isNot(d.state.localMedia[1].path));
  });

  test('non-video URLs are rejected before any request is made', () async {
    var requested = 0;
    final d = await _setup(() => MockClient((req) async {
          requested++;
          return http.Response('', 200);
        }));
    expect(await d.state.startDownload('https://cdn.example.com/live/stream.m3u8'), isNull);
    expect(await d.state.startDownload('https://addon.example.com/stream/series/1'), isNull);
    expect(requested, 0);
    expect(d.state.downloads, isEmpty);
  });

  test('HTTP errors, HTML pages and oversized files fail with a clear message', () async {
    var mode = '404';
    final d = await _setup(() => _CannedClient((req) {
          switch (mode) {
            case '404':
              return http.StreamedResponse(Stream.value(utf8.encode('not found')), 404);
            case 'html':
              return http.StreamedResponse(Stream.value(utf8.encode('<html><body>Login</body></html>')), 200, headers: {'content-type': 'text/html; charset=utf-8'});
            case 'playlist':
              return http.StreamedResponse(Stream.value(utf8.encode('#EXTM3U')), 200, headers: {'content-type': 'application/vnd.apple.mpegurl'});
            default:
              return http.StreamedResponse(const Stream.empty(), 200, contentLength: LocalMediaStore.maxFileBytes + 1, headers: {'content-type': 'video/mp4'});
          }
        }));

    await d.state.startDownload('https://files.example.com/a.mp4');
    expect(await _waitFor(() => d.state.downloads.first.status != DownloadStatus.downloading), isTrue);
    expect(d.state.downloads.first.status, DownloadStatus.failed);
    expect(d.state.downloads.first.error, contains('HTTP 404'));

    mode = 'html';
    await d.state.startDownload('https://files.example.com/b.mp4');
    expect(await _waitFor(() => d.state.downloads.first.status != DownloadStatus.downloading), isTrue);
    expect(d.state.downloads.first.status, DownloadStatus.failed);
    expect(d.state.downloads.first.error, contains('did not return a video file'));

    mode = 'playlist';
    await d.state.startDownload('https://files.example.com/c.mp4');
    expect(await _waitFor(() => d.state.downloads.first.status != DownloadStatus.downloading), isTrue);
    expect(d.state.downloads.first.status, DownloadStatus.failed);
    expect(d.state.downloads.first.error, contains('did not return a video file'));

    mode = 'huge';
    await d.state.startDownload('https://files.example.com/d.mp4');
    expect(await _waitFor(() => d.state.downloads.first.status != DownloadStatus.downloading), isTrue);
    expect(d.state.downloads.first.status, DownloadStatus.failed);
    expect(d.state.downloads.first.error, contains('too large'));
    expect(d.state.localMedia, isEmpty);
    expect(d.state.downloads, hasLength(4));

    // Failed tasks can be dismissed one by one.
    d.state.dismissDownload(d.state.downloads.first.id);
    expect(d.state.downloads, hasLength(3));
  });

  test('cancelDownload aborts an active download and removes the partial file', () async {
    final client = _StreamingClient();
    final d = await _setup(() => client);
    final task = await d.state.startDownload('https://files.example.com/big.mp4');
    expect(task, isNotNull);
    await _waitFor(() => client.controller.hasListener);
    client.controller.add(List<int>.filled(2048, 7));
    expect(await _waitFor(() => d.state.downloads.first.receivedBytes == 2048), isTrue);
    expect(d.state.downloads.first.status, DownloadStatus.downloading);

    d.state.cancelDownload(task!.id);
    expect(d.state.downloads.first.status, DownloadStatus.canceled);
    expect(client.closed, isTrue);
    expect(await _waitFor(() => d.state.downloads.first.isActive == false), isTrue);
    expect(d.state.downloads.first.status, DownloadStatus.canceled);
    // The partial file is removed once the aborted download finishes unwinding.
    var clean = false;
    for (var i = 0; i < 400 && !clean; i++) {
      final dir = Directory('${d.store.baseDir.path}/local_media');
      clean = !await dir.exists() || await dir.list(recursive: true).where((e) => e is File).toList().then((l) => l.isEmpty);
      if (!clean) await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(clean, isTrue);
    expect(d.state.localMedia, isEmpty);
    expect(d.state.downloads.first.status, DownloadStatus.canceled);

    // Canceling/dismissing again is harmless.
    d.state.cancelDownload(task.id);
    d.state.dismissDownload(task.id);
    expect(d.state.downloads, isEmpty);
  });
}
