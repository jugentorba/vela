import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vela/core/playback_support.dart';

void main() {
  test('video playback is available on the platforms with a video_player implementation', () {
    expect(videoPlaybackAvailable(platform: TargetPlatform.android), isTrue);
    expect(videoPlaybackAvailable(platform: TargetPlatform.iOS), isTrue);
    expect(videoPlaybackAvailable(platform: TargetPlatform.macOS), isTrue);
    expect(videoPlaybackAvailable(platform: TargetPlatform.windows, isWeb: true), isTrue);
  });

  test('Windows and Linux have no video playback yet (app still runs for sync/sources)', () {
    expect(videoPlaybackAvailable(platform: TargetPlatform.windows), isFalse);
    expect(videoPlaybackAvailable(platform: TargetPlatform.linux), isFalse);
    expect(videoPlaybackAvailable(platform: TargetPlatform.fuchsia), isFalse);
  });

  test('HLS URLs are detected for the explicit VideoFormat.hls hint', () {
    expect(isHlsUrl('https://cdn.example.com/live/stream.m3u8'), isTrue);
    expect(isHlsUrl('https://cdn.example.com/live/stream.M3U8?token=abc'), isTrue);
    expect(isHlsUrl('http://host:8080/live/user/pass/123.m3u8'), isTrue);
    expect(isHlsUrl('https://cdn.example.com/movie.mp4'), isFalse);
    expect(isHlsUrl('https://cdn.example.com/stream?type=m3u_plus'), isFalse);
    expect(isHlsUrl(''), isFalse);
  });

  test('platform-view fallback only on iOS/macOS when the stream reports no video size', () {
    expect(needsPlatformViewFallback(platform: TargetPlatform.iOS, videoWidth: 0, videoHeight: 0), isTrue);
    expect(needsPlatformViewFallback(platform: TargetPlatform.iOS, videoWidth: 1920, videoHeight: 0), isTrue);
    expect(needsPlatformViewFallback(platform: TargetPlatform.iOS, videoWidth: 1280, videoHeight: 720), isFalse);
    expect(needsPlatformViewFallback(platform: TargetPlatform.macOS, videoWidth: 0, videoHeight: 0), isTrue);
    expect(needsPlatformViewFallback(platform: TargetPlatform.android, videoWidth: 0, videoHeight: 0), isFalse);
    expect(needsPlatformViewFallback(platform: TargetPlatform.windows, videoWidth: 0, videoHeight: 0), isFalse);
  });
}
