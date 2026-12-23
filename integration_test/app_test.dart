import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/main.dart' as app;
import 'package:video_player/video_player.dart';

/// End-to-end smoke test. Requires the local dev test addon:
///   node tools/test_addon/server.mjs
///
/// Run on the iOS Simulator (macOS):
///   flutter test integration_test/app_test.dart -d SIMULATOR_UDID
/// or on an Android emulator (use 10.0.2.2 in the URL below instead of 127.0.0.1).
Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 25),
  Duration step = const Duration(milliseconds: 250),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(step);
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timed out waiting for $finder\n${tester.allWidgets.whereType<Text>().map((t) => t.data).where((t) => t != null).take(40).toList()}');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home -> movie detail -> auto-play -> subtitles', (tester) async {
    const addonUrl = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');

    // Seed onboarding + the local dev addon, then start the real app.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.addons.v1', jsonEncode([
      {'url': addonUrl, 'enabled': true},
    ]));

    app.main();
    await tester.pump();

    // Home loads catalogs from the test addon.
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 20));
    expect(find.text('The Quiet Orbit'), findsWidgets);

    // Open movie detail and press Play (auto-pick on by default).
    await tester.tap(find.text('More info'));
    await _pumpUntil(tester, find.text('Play'));
    await tester.tap(find.text('Play'));

    // Wait for the player to obtain a source and initialize a video.
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));

    // Controls are shown as soon as the player is ready and auto-hide after a
    // few seconds, so open the subtitle sheet right away.
    await tester.tap(find.byTooltip('Subtitles'));
    await _pumpUntil(tester, find.text('English'), timeout: const Duration(seconds: 10));
    expect(find.text('English'), findsOneWidget);

    // Pick English; the app fetches the SRT from the addon and renders it.
    await tester.tap(find.text('English'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1200)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(VideoPlayer), findsOneWidget);
  });
}
