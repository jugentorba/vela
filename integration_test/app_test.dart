import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player/video_player.dart';

/// End-to-end smoke test of the real first-run flow. Requires the local dev
/// test addon server (`node tools/test_addon/server.mjs`).
///
/// iOS Simulator:
///   flutter test integration_test/app_test.dart -d SIMULATOR_UDID
/// Android emulator:
///   flutter test integration_test/app_test.dart -d emulator-5554 \
///     --dart-define=VELA_TEST_ADDON=http://10.0.2.2:8899
///
/// Flow: fresh install → Create account (login gate before onboarding) →
/// onboarding → add test addon with rights confirmation → Home catalogs →
/// movie detail → Play (auto-pick + fast-start) → player initialized →
/// Subtitles sheet → English SRT loaded.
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
  throw TestFailure(
    'Timed out waiting for $finder\n'
    '${tester.allWidgets.whereType<Text>().map((t) => t.data).where((t) => t != null).take(50).toList()}',
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first run: login gate -> onboarding -> addon -> play -> subtitles', (tester) async {
    const addonUrl = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');

    // Start from a completely fresh install state.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    app.main();
    await tester.pump();

    // 1. Login comes first (no account yet → create account).
    await _pumpUntil(tester, find.byKey(const Key('auth-submit')), timeout: const Duration(seconds: 15));
    expect(find.textContaining('Create your'), findsOneWidget);
    expect(find.text('Add your first source'), findsNothing);
    await tester.enterText(find.byKey(const Key('auth-name')), 'Tester');
    await tester.enterText(find.byKey(const Key('auth-email')), 'tester@example.com');
    await tester.enterText(find.byKey(const Key('auth-password')), 'password123');
    // Submit from the password field's Done action (works whether or not the
    // simulator's software keyboard covers the button).
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    // 2. After account creation the onboarding asks for a source, not a login.
    await _pumpUntil(tester, find.text('Add your first source'), timeout: const Duration(seconds: 20));
    // Let the AnimatedSwitcher finish removing the login screen.
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('auth-submit')), findsNothing);
    await tester.tap(find.text('Add your first source'));
    await _pumpUntil(tester, find.byKey(const Key('addon-url')), timeout: const Duration(seconds: 10));

    // 3. Add the local test addon URL with the rights checkbox.
    await tester.enterText(find.byKey(const Key('addon-url')), addonUrl);
    await tester.tap(find.byKey(const Key('addon-rights')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Add source'));

    // 4. Home loads catalogs from the addon.
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));
    expect(find.text('The Quiet Orbit'), findsWidgets);

    // 5. Open movie detail and press Play (auto-pick on by default).
    await tester.tap(find.text('More info'));
    await _pumpUntil(tester, find.text('Play'));
    await tester.tap(find.text('Play'));

    // 6. Player obtains a source and initializes a video.
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));

    // 7. Controls are visible when the player becomes ready — open Subtitles.
    await tester.tap(find.byTooltip('Subtitles'));
    await _pumpUntil(tester, find.text('English'), timeout: const Duration(seconds: 10));
    expect(find.text('English'), findsOneWidget);

    // 8. Pick English: SRT is fetched from the addon and rendered by the app.
    await tester.tap(find.text('English'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1200)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(VideoPlayer), findsOneWidget);
  });
}
