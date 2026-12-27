import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vela/core/vela_video_controller.dart';
import 'package:video_player/video_player.dart';

/// iOS-only engine smoke test (libmpv is bundled for iOS). On other platforms
/// there is nothing to check, so the test passes without doing anything.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const url = 'http://127.0.0.1:8899/media/vela-orbit-720.mp4';

  testWidgets('iOS: libmpv engine initializes and plays the test stream', (tester) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    final controller = VelaVideoController.networkUrl(Uri.parse(url), preferMpv: true);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: SizedBox(width: 320, height: 180, child: VelaVideoView(controller: controller))),
      ),
    ));
    Object? error;
    var done = false;
    unawaited(controller.initialize().then<void>((_) { done = true; }).catchError((Object e) {
      error = e;
      done = true;
    }));
    // The UI keeps drawing frames while the player shows its loading spinner;
    // pump frames the same way so media_kit's video controller can attach.
    for (var i = 0; i < 150 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(error, isNull);
    expect(done, isTrue);
    expect(controller.engineLabel, contains('mpv'));
    expect(controller.value.isInitialized, isTrue);
    expect(controller.value.size.width, 1280);
    expect(controller.value.size.height, 720);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(VideoPlayer), findsNothing, reason: 'mpv engine renders media_kit Video, not the native widget');

    await controller.play();
    for (var i = 0; i < 40 && controller.value.position.inMilliseconds < 1500; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(controller.value.position.inMilliseconds, greaterThan(1000));
    expect(controller.value.isPlaying, isTrue);
    await controller.pause();
    await controller.seekTo(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    expect(controller.value.position.inMilliseconds, greaterThan(9000));
    await controller.setPlaybackSpeed(1.5);
    await controller.setVolume(0.5);
    await controller.close();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('iOS: native AVPlayer path stays the default for compatible streams', (tester) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    final controller = VelaVideoController.networkUrl(Uri.parse(url));
    Object? error;
    var done = false;
    unawaited(controller.initialize().then<void>((_) { done = true; }).catchError((Object e) {
      error = e;
      done = true;
    }));
    for (var i = 0; i < 150 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(error, isNull);
    expect(done, isTrue);
    expect(controller.engineLabel, 'AVPlayer');
    expect(controller.isMpv, isFalse);
    expect(controller.value.size.width, greaterThan(0));
    await controller.close();
  });
}
