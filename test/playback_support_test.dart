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
}
