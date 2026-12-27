import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/biometric_auth.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/main.dart' as app;
import 'package:vela/models/models.dart';
import 'package:vela/screens/player_screen.dart';
import 'package:vela/state/app_state.dart';
import 'package:vela/theme.dart';
import 'package:vela/widgets/common.dart';
import 'package:vela/widgets/focus_ring.dart';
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

/// Starts the real app for a flow. These flows assume a portrait phone layout;
/// portrait is re-asserted after `main()` so a simulator/emulator left in
/// landscape (for example by a previous flow's player) never leaks into the
/// next flow. The player itself still rotates to landscape while open.
/// Waits until [finder] is on screen and hit-testable (sheet/page animations
/// finished), then taps it. A tap issued the instant a sheet starts sliding in
/// lands outside the screen on a busy emulator/simulator.
Future<void> _tapWhenReady(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 10)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 120));
    final hit = finder.hitTestable();
    if (hit.evaluate().isNotEmpty) {
      await tester.tap(hit.first);
      await tester.pump();
      return;
    }
  }
  throw TestFailure('Timed out waiting for a tappable $finder');
}

/// Waits until the detail page's Play button is visible and actually tappable,
/// then taps it. The page's zoom transition wraps the incoming route in an
/// IgnorePointer, so tapping the instant the text appears can miss on a busy
/// emulator/simulator.
Future<void> _tapPlay(WidgetTester tester, {Duration timeout = const Duration(seconds: 10)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 120));
    final play = find.text('Play').hitTestable();
    if (play.evaluate().isNotEmpty) {
      await tester.tap(play.first);
      await tester.pump();
      return;
    }
  }
  throw TestFailure('Timed out waiting for a tappable Play button');
}

Future<void> _launchApp(WidgetTester tester) async {
  await app.main();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await tester.pump();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first run: login gate -> onboarding -> addon -> play -> subtitles', (tester) async {
    const addonUrl = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');

    // Start from a completely fresh install state.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();

    await _launchApp(tester);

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
    // On shorter screens the primary CTA can sit right at the fold: scroll it
    // fully into view like a user would before tapping.
    await tester.ensureVisible(find.text('Add your first source'));
    await tester.pump(const Duration(milliseconds: 250));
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
    await _tapPlay(tester);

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

  testWidgets('M3U playlist -> Live TV channels -> favourites -> channel playback', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final playlistUrl = '$addonBase/playlist.m3u';

    // Seed a signed-in, onboarded account with no sources yet.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'tester@example.com', name: 'Tester', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await tester.pump(const Duration(milliseconds: 400));

    // Open the Live TV tab from the bottom navigation.
    await _pumpUntil(tester, find.text('Live TV'), timeout: const Duration(seconds: 10));
    await tester.tap(find.text('Live TV').last);
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.text('No live sources yet'), timeout: const Duration(seconds: 10));

    // Add the dev M3U playlist through the sheet (with rights confirmation).
    await tester.tap(find.text('Add M3U playlist'));
    await _pumpUntil(tester, find.byKey(const Key('playlist-url')), timeout: const Duration(seconds: 10));
    await tester.enterText(find.byKey(const Key('playlist-name')), 'Test IPTV');
    await tester.enterText(find.byKey(const Key('playlist-url')), playlistUrl);
    await tester.tap(find.byKey(const Key('playlist-rights')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Add playlist'));

    // Channels and groups load; EPG is picked up from the playlist header.
    await _pumpUntil(tester, find.text('Aurora News'), timeout: const Duration(seconds: 20));
    expect(find.text('6 channels · 1 playlist'), findsOneWidget);
    expect(find.text('Sports'), findsWidgets);
    await _pumpUntil(tester, find.textContaining('Now · '), timeout: const Duration(seconds: 15));
    expect(find.textContaining('Next · '), findsWidgets);

    // Favourite one channel and verify the Favourites filter.
    await tester.tap(find.byTooltip('Add to favourites').first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Remove from favourites'), findsOneWidget);
    await tester.tap(find.text('★ Favourites'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Aurora News'), findsOneWidget);
    expect(find.text('Sport One'), findsNothing);
    await tester.tap(find.text('All'));
    await tester.pump(const Duration(milliseconds: 300));

    // Open the TV guide timeline, then switch back to the channel list.
    await tester.tap(find.byTooltip('TV guide'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('tv-guide')), findsOneWidget);
    expect(find.textContaining('–'), findsWidgets);
    await tester.tap(find.byTooltip('Channel list'));
    await tester.pump(const Duration(milliseconds: 400));

    // Play a channel → HLS stream initializes in the live player.
    await tester.tap(find.text('Aurora News'));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    expect(find.byType(VideoPlayer), findsOneWidget);
    expect(find.text('LIVE'), findsWidgets);
  });

  testWidgets('Xtream account -> channels, EPG and playback', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');

    // Signed-in, onboarded account with no sources yet.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'tester@example.com', name: 'Tester', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await tester.pump(const Duration(milliseconds: 400));

    // Open Live TV from the bottom navigation.
    await _pumpUntil(tester, find.text('Live TV'), timeout: const Duration(seconds: 10));
    await tester.tap(find.text('Live TV').last);
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.text('No live sources yet'), timeout: const Duration(seconds: 10));

    // Add an Xtream-compatible account (mock API on the dev test server).
    await tester.tap(find.text('Add Xtream account'));
    await _pumpUntil(tester, find.byKey(const Key('xtream-server')), timeout: const Duration(seconds: 10));
    await tester.ensureVisible(find.byKey(const Key('xtream-rights')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('xtream-rights')));
    await tester.ensureVisible(find.byKey(const Key('xtream-name')));
    await tester.enterText(find.byKey(const Key('xtream-name')), 'Mock Provider');
    await tester.ensureVisible(find.byKey(const Key('xtream-server')));
    await tester.enterText(find.byKey(const Key('xtream-server')), addonBase);
    await tester.ensureVisible(find.byKey(const Key('xtream-username')));
    await tester.enterText(find.byKey(const Key('xtream-username')), 'demo');
    await tester.ensureVisible(find.byKey(const Key('xtream-password')));
    await tester.enterText(find.byKey(const Key('xtream-password')), 'secret');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    // Channels load, account chip count updates, EPG arrives via xmltv.php.
    await _pumpUntil(tester, find.text('Aurora News'), timeout: const Duration(seconds: 25));
    expect(find.text('6 channels · 1 account'), findsOneWidget);
    expect(find.text('Sport One'), findsOneWidget);
    await _pumpUntil(tester, find.textContaining('Now · '), timeout: const Duration(seconds: 20));
    expect(find.textContaining('Next · '), findsWidgets);

    // Play a channel → HLS stream through the Xtream live URL initializes.
    await tester.tap(find.text('Aurora News'));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    expect(find.byType(VideoPlayer), findsOneWidget);
    expect(find.text('LIVE'), findsWidgets);
  });

  testWidgets('series episode ends -> Up next card -> auto-switches to next episode', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'autoplay-tester@example.com', name: 'Autoplay Tester', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.addons.v1', jsonEncode([
      {'url': addonBase, 'enabled': true},
    ]));

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));

    // Open search and find the test series.
    await tester.tap(find.byTooltip('Search'));
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.byType(TextField), timeout: const Duration(seconds: 10));
    await tester.enterText(find.byType(TextField), 'Vela Test Show');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await _pumpUntil(tester, find.byType(PosterCard), timeout: const Duration(seconds: 15));
    final showResult = find.descendant(of: find.byType(PosterCard), matching: find.text('Vela Test Show'));
    expect(showResult, findsOneWidget);
    await tester.tap(showResult);
    await _pumpUntil(tester, find.text('Pilot'), timeout: const Duration(seconds: 15));
    expect(find.text('Episodes'), findsOneWidget);

    // Play episode 1 (test addon serves a 4-second clip for series episodes).
    await tester.tap(find.text('Play'));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));

    // Episode ends → Up next card for episode 2 appears with countdown.
    await _pumpUntil(tester, find.text('UP NEXT'), timeout: const Duration(seconds: 20));
    expect(find.textContaining('Playing automatically in'), findsOneWidget);
    expect(find.textContaining('S01E02'), findsOneWidget);

    // Without tapping anything, the player switches to episode 2.
    final end = DateTime.now().add(const Duration(seconds: 35));
    var switched = false;
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 500));
      if (find.text('UP NEXT').evaluate().isEmpty && find.textContaining('S01E02').evaluate().isNotEmpty) {
        switched = true;
        break;
      }
    }
    expect(switched, isTrue);
    expect(find.textContaining('S01E02'), findsWidgets);
  });

  testWidgets('accent color: pick Ocean in Settings -> applies app-wide & persists', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'accent-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    expect(VelaColors.activeAccent.id, 'ember');

    // Bottom navigation -> Settings (tap the gear; the word "Settings" also
    // exists as the Settings page title and in the nav bar).
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await _pumpUntil(tester, find.byIcon(Icons.settings_rounded), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Accent color'), 220, scrollable: scrollable);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Accent color'));
    await _pumpUntil(tester, find.text('Ocean'), timeout: const Duration(seconds: 10));
    expect(find.text('Ember'), findsOneWidget);
    expect(find.text('Emerald'), findsOneWidget);
    await _tapWhenReady(tester, find.text('Ocean'));
    await tester.pump(const Duration(milliseconds: 700));

    // Theme, in-memory state and persisted SharedPreferences all switched.
    expect(VelaColors.activeAccent.id, 'ocean');
    expect(VelaColors.accent, const Color(0xFF3BA7FF));
    final state = tester.element(find.byType(Scaffold).first).read<AppState>();
    expect(state.settings.accent, 'ocean');
    final persisted = jsonDecode(prefs.getString('vela.settings.v1')!) as Map<String, dynamic>;
    expect(persisted['accent'], 'ocean');
    expect(persisted['accent'], state.settings.accent);
  });

  testWidgets('profiles: add profile via avatar, isolated data/settings, switch back', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'profiles-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));

    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.profiles.map((p) => p.name).toList(), ['Main']);
    expect(state.activeProfileId, Profile.defaultId);

    // Main profile customization lands in the legacy settings key.
    await state.setAccent('ocean');
    await tester.pump(const Duration(milliseconds: 400));
    expect(prefs.getString('vela.settings.v1'), contains('"accent":"ocean"'));

    // Avatar opens Profiles; add a new profile → it becomes active.
    await tester.tap(find.byKey(const Key('home-avatar')).first);
    await _pumpUntil(tester, find.text('New profile'), timeout: const Duration(seconds: 10));
    await tester.tap(find.text('New profile'));
    await _pumpUntil(tester, find.byKey(const Key('profile-name-input')), timeout: const Duration(seconds: 10));
    await tester.enterText(find.byKey(const Key('profile-name-input')), 'Kids');
    await tester.tap(find.byKey(const Key('profile-name-save')));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 500));

    expect(state.profiles.map((p) => p.name).toList(), ['Main', 'Kids']);
    final kids = state.activeProfile;
    expect(kids.name, 'Kids');
    expect(kids.id, isNot(Profile.defaultId));
    expect(VelaColors.activeAccent.id, 'ember');
    expect(state.library, isEmpty);
    // Avatar shows the active profile's initial.
    expect(find.descendant(of: find.byKey(const Key('home-avatar')).first, matching: find.text('K')), findsOneWidget);

    // Kids gets its own accent, playback setting and library.
    await state.setAccent('violet');
    await state.setAutoplayNext(false);
    await state.addToLibrary(const MediaItem(id: 'kids-pick', type: 'movie', name: 'Kids Pick'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(VelaColors.activeAccent.id, 'violet');
    expect(prefs.getString('vela.settings.v1.${kids.id}'), contains('"accent":"violet"'));
    expect(prefs.getString('vela.settings.v1.${kids.id}'), contains('"autoplayNext":false'));
    expect(prefs.getString('vela.library.v1.${kids.id}'), contains('Kids Pick'));
    expect(prefs.getString('vela.library.v1'), isNull);
    expect(prefs.getString('vela.settings.v1'), contains('"accent":"ocean"'));

    // Switch back to Main through the avatar → Profiles, tapping the tile.
    await tester.tap(find.byKey(const Key('home-avatar')).first);
    await _pumpUntil(tester, find.text('Main'), timeout: const Duration(seconds: 10));
    await tester.tap(find.text('Main'));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 500));

    expect(state.activeProfileId, Profile.defaultId);
    expect(VelaColors.activeAccent.id, 'ocean');
    expect(state.settings.accent, 'ocean');
    expect(state.settings.autoplayNext, isTrue);
    expect(state.library, isEmpty);
    expect(find.descendant(of: find.byKey(const Key('home-avatar')).first, matching: find.text('M')), findsOneWidget);
  });

  testWidgets('profile PIN: lock Kids, wrong PIN rejected, right PIN switches, lock screen on relaunch', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'pin-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));

    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    final kids = await state.addProfile('Kids');
    expect(kids, isNotNull);
    await tester.pump(const Duration(milliseconds: 400));
    // Go back to Main so switching to Kids will cross the lock.
    expect(await state.switchProfile(Profile.defaultId), isTrue);
    await tester.pump(const Duration(milliseconds: 400));

    // Avatar -> Profiles -> lock icon on Kids.
    await tester.tap(find.byKey(const Key('home-avatar')).first);
    await _pumpUntil(tester, find.text('New profile'), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(ValueKey('pin-profile-${kids!.id}')));
    await _pumpUntil(tester, find.text('Set profile PIN'), timeout: const Duration(seconds: 10));
    await tester.enterText(find.byKey(const Key('profile-pin-new')), '2468');
    await tester.enterText(find.byKey(const Key('profile-pin-confirm')), '2468');
    await tester.tap(find.byKey(const Key('profile-pin-save')));
    final pinSaved = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(pinSaved) && find.byKey(const Key('profile-pin-save')).evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('profile-pin-save')), findsNothing);
    final lockedKids = state.profiles.firstWhere((p) => p.id == kids.id);
    expect(lockedKids.hasPin, isTrue);
    expect(prefs.getString('vela.profiles.v1'), contains('"pinHash"'));
    expect(prefs.getString('vela.profiles.v1'), isNot(contains('2468')));

    // Tapping the locked Kids tile asks for the PIN.
    await tester.tap(find.byKey(ValueKey('profile-tile-${kids.id}')));
    await _pumpUntil(tester, find.byKey(const Key('profile-pin-verify-input')), timeout: const Duration(seconds: 10));
    expect(find.text('Enter PIN'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('profile-pin-verify-input')), '0000');
    await tester.tap(find.byKey(const Key('profile-pin-verify-button')));
    await _pumpUntil(tester, find.text('Wrong PIN. Try again.'), timeout: const Duration(seconds: 10));
    expect(state.activeProfileId, Profile.defaultId);

    // Correct PIN switches to Kids and returns Home with the K avatar.
    await tester.enterText(find.byKey(const Key('profile-pin-verify-input')), '2468');
    await tester.tap(find.byKey(const Key('profile-pin-verify-button')));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 500));
    expect(state.activeProfileId, kids.id);
    expect(state.activeProfile.name, 'Kids');
    expect(state.isActiveProfileLocked, isFalse);
    expect(state.canManageProfiles, isFalse);
    expect(find.descendant(of: find.byKey(const Key('home-avatar')).first, matching: find.text('K')), findsOneWidget);

    // Kids (not Main) gets a switch-only Profiles screen: no admin controls.
    await tester.tap(find.byKey(const Key('home-avatar')).first);
    await _pumpUntil(tester, find.byKey(const Key('profiles-owner-notice')), timeout: const Duration(seconds: 10));
    expect(find.text('New profile'), findsNothing);
    expect(find.byKey(ValueKey('pin-profile-${kids.id}')), findsNothing);
    expect(find.byKey(ValueKey('rename-profile-${kids.id}')), findsNothing);
    expect(find.byKey(ValueKey('delete-profile-${kids.id}')), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));

    // Relaunch the app: the active profile (Kids) is locked until the PIN is entered.
    await app.main();
    await tester.pump();
    await _pumpUntil(tester, find.byKey(const Key('lock-pin-input')), timeout: const Duration(seconds: 25));
    expect(find.text('This profile is locked'), findsOneWidget);
    expect(find.text('Your shelf is empty'), findsNothing);
    // Only Main offers password/email recovery; Kids' lock gate can only route to Main.
    expect(find.byKey(const Key('lock-forgot-pin')), findsNothing);
    expect(find.byKey(const Key('lock-recover-email')), findsNothing);
    expect(find.byKey(const Key('lock-go-main')), findsOneWidget);

    // Wrong PIN stays on the lock screen.
    await tester.enterText(find.byKey(const Key('lock-pin-input')), '1111');
    await tester.tap(find.byKey(const Key('lock-unlock-button')));
    await _pumpUntil(tester, find.text('Wrong PIN. Try again.'), timeout: const Duration(seconds: 10));
    expect(find.byKey(const Key('lock-pin-input')), findsOneWidget);

    // Correct PIN unlocks and shows the app again.
    await tester.enterText(find.byKey(const Key('lock-pin-input')), '2468');
    await tester.tap(find.byKey(const Key('lock-unlock-button')));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 15));
    final relaunched = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(relaunched.activeProfile.name, 'Kids');
    expect(relaunched.isActiveProfileLocked, isFalse);
  });

  testWidgets('Main PIN recovery: reset with account password on the lock gate', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'recover-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(await state.setProfilePin(Profile.defaultId, '1357'), isTrue);
    await tester.pump(const Duration(milliseconds: 400));
    final storedBefore = prefs.getString('vela.profiles.v1') ?? '';
    expect(storedBefore, contains('"pinHash"'));
    expect(storedBefore, isNot(contains('1357')));

    // Relaunch: Main's lock gate offers account-password recovery.
    await app.main();
    await tester.pump();
    await _pumpUntil(tester, find.byKey(const Key('lock-pin-input')), timeout: const Duration(seconds: 25));
    expect(find.byKey(const Key('lock-forgot-pin')), findsOneWidget);
    expect(find.byKey(const Key('lock-recover-email')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lock-forgot-pin')));
    await _pumpUntil(tester, find.byKey(const Key('reset-pin-account-password')), timeout: const Duration(seconds: 10));

    // Wrong account password is rejected and the app stays locked.
    await tester.enterText(find.byKey(const Key('reset-pin-account-password')), 'wrongpass1');
    await tester.enterText(find.byKey(const Key('reset-pin-new')), '2468');
    await tester.enterText(find.byKey(const Key('reset-pin-confirm')), '2468');
    await tester.tap(find.byKey(const Key('reset-pin-save')));
    await _pumpUntil(tester, find.text('Wrong account password.'), timeout: const Duration(seconds: 10));
    expect(find.byKey(const Key('reset-pin-save')), findsOneWidget);

    // Correct account password + new PIN resets Main and unlocks.
    await tester.enterText(find.byKey(const Key('reset-pin-account-password')), 'password123');
    await tester.tap(find.byKey(const Key('reset-pin-save')));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 20));
    final unlocked = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(unlocked.activeProfile.name, 'Main');
    expect(unlocked.isActiveProfileLocked, isFalse);
    final storedAfter = prefs.getString('vela.profiles.v1') ?? '';
    expect(storedAfter, isNot(storedBefore));
    expect(storedAfter, contains('"pinHash"'));
    expect(storedAfter, isNot(contains('2468')));
    expect(storedAfter, isNot(contains('1357')));

    // Relaunch again: the old PIN fails, the new PIN unlocks.
    await app.main();
    await tester.pump();
    await _pumpUntil(tester, find.byKey(const Key('lock-pin-input')), timeout: const Duration(seconds: 25));
    await tester.enterText(find.byKey(const Key('lock-pin-input')), '1357');
    await tester.tap(find.byKey(const Key('lock-unlock-button')));
    await _pumpUntil(tester, find.text('Wrong PIN. Try again.'), timeout: const Duration(seconds: 10));
    await tester.enterText(find.byKey(const Key('lock-pin-input')), '2468');
    await tester.tap(find.byKey(const Key('lock-unlock-button')));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 20));
    final finalState = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(finalState.isActiveProfileLocked, isFalse);
  });

  testWidgets('forgot password: reset account password with email on sign-in screen', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'forgot-tester@example.com', name: 'Avery', password: 'password123');
    await accounts.signOut();

    await _launchApp(tester);
    await _pumpUntil(tester, find.byKey(const Key('auth-submit')), timeout: const Duration(seconds: 15));
    expect(find.textContaining('Welcome'), findsOneWidget);
    expect(find.byKey(const Key('forgot-password-button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('forgot-password-button')));
    await _pumpUntil(tester, find.byKey(const Key('reset-email')), timeout: const Duration(seconds: 10));
    expect(find.textContaining('no email is sent'), findsOneWidget);

    Future<void> submitReset() async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.ensureVisible(find.byKey(const Key('reset-password-submit')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.byKey(const Key('reset-password-submit')));
    }

    // Wrong email is rejected.
    await tester.enterText(find.byKey(const Key('reset-email')), 'someone-else@example.com');
    await tester.enterText(find.byKey(const Key('reset-new-password')), 'newpass456');
    await tester.enterText(find.byKey(const Key('reset-confirm-password')), 'newpass456');
    await submitReset();
    await _pumpUntil(tester, find.textContaining('match the account'), timeout: const Duration(seconds: 10));
    expect(find.byKey(const Key('reset-email')), findsOneWidget);

    // Mismatched confirmation is rejected locally.
    await tester.enterText(find.byKey(const Key('reset-email')), 'forgot-tester@example.com');
    await tester.enterText(find.byKey(const Key('reset-new-password')), 'newpass456');
    await tester.enterText(find.byKey(const Key('reset-confirm-password')), 'different99');
    await submitReset();
    await _pumpUntil(tester, find.text('Passwords do not match.'), timeout: const Duration(seconds: 10));

    // Cancel, reopen the dialog, then reset with the correct email + matching password.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('forgot-password-button')));
    await _pumpUntil(tester, find.byKey(const Key('reset-email')), timeout: const Duration(seconds: 10));
    await tester.enterText(find.byKey(const Key('reset-email')), 'forgot-tester@example.com');
    await tester.enterText(find.byKey(const Key('reset-new-password')), 'newpass456');
    await tester.enterText(find.byKey(const Key('reset-confirm-password')), 'newpass456');
    await submitReset();
    await _pumpUntil(tester, find.text('Add your first source'), timeout: const Duration(seconds: 20));
    await tester.pump(const Duration(milliseconds: 700));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.signedIn, isTrue);
    expect(state.account?.email, 'forgot-tester@example.com');
    expect(find.byKey(const Key('auth-submit')), findsNothing);
    await prefs.reload();
    final stored = prefs.getString('vela.account.v1') ?? '';
    expect(stored, isNot(contains('newpass456')));
    expect(stored, isNot(contains('password123')));

    // Old password no longer works; the new one does.
    final fresh = AccountStore(prefs, iterations: 25);
    await expectLater(
      fresh.signIn(email: 'forgot-tester@example.com', password: 'password123'),
      throwsA(isA<AuthException>()),
    );
    final signed = await fresh.signIn(email: 'forgot-tester@example.com', password: 'newpass456');
    expect(signed.email, 'forgot-tester@example.com');
  });

  testWidgets('guest mode: continue as guest, local Settings entries, resume and create account', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();

    await _launchApp(tester);
    await _pumpUntil(tester, find.byKey(const Key('auth-submit')), timeout: const Duration(seconds: 15));

    // First open: Sign in / Sign up switcher and Continue as guest are visible.
    expect(find.byKey(const Key('auth-tab-signin')), findsOneWidget);
    expect(find.byKey(const Key('auth-tab-signup')), findsOneWidget);
    expect(find.byKey(const Key('auth-guest')), findsOneWidget);
    expect(find.text('Continue as guest'), findsOneWidget);

    // Sign in is available on a new device before any account exists here.
    await _tapWhenReady(tester, find.byKey(const Key('auth-tab-signin')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Welcome'), findsOneWidget);
    expect(find.byKey(const Key('auth-new-device-hint')), findsOneWidget);
    expect(find.byKey(const Key('auth-name')), findsNothing);
    // Forgot password (email reset code) is available on a new phone too.
    expect(find.byKey(const Key('forgot-password-button')), findsOneWidget);
    await _tapWhenReady(tester, find.byKey(const Key('auth-tab-signup')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Create your'), findsOneWidget);
    expect(find.byKey(const Key('auth-name')), findsOneWidget);

    // Continue as guest → onboarding, then Home without any account.
    await tester.ensureVisible(find.byKey(const Key('auth-guest')));
    await tester.pump(const Duration(milliseconds: 200));
    await _tapWhenReady(tester, find.byKey(const Key('auth-guest')));
    await _pumpUntil(tester, find.text('Add your first source'), timeout: const Duration(seconds: 25));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.ensureVisible(find.text('Skip for now'));
    await tester.pump(const Duration(milliseconds: 200));
    await _tapWhenReady(tester, find.text('Skip for now'));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 20));
    await tester.pump(const Duration(milliseconds: 600));

    var state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.guest, isTrue);
    expect(state.signedIn, isFalse);
    expect(state.hasSession, isTrue);
    expect(state.account, isNull);
    expect(prefs.getBool('vela.guest.v1'), isTrue);
    expect(state.onboarded, isTrue);

    // Guest data stays local and needs no sync backend.
    await state.setAccent('ocean');
    await tester.pump(const Duration(milliseconds: 400));

    // Reopening the app keeps the guest session (no auth screen).
    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    expect(find.byKey(const Key('auth-submit')), findsNothing);
    state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.guest, isTrue);
    expect(state.settings.accent, 'ocean');

    // Settings → Account shows Guest + Sign in/Create account, no sign out/delete.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await _pumpUntil(tester, find.text('Guest'), timeout: const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Local to this device · not synced'), findsOneWidget);
    expect(find.byKey(const Key('settings-guest-sign-in')), findsOneWidget);
    expect(find.byKey(const Key('settings-guest-create')), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
    expect(find.text('Delete account & local data'), findsNothing);

    // The Sync card explains how to enable sync for guests (no broken button).
    await tester.scrollUntilVisible(
      find.textContaining('Sign in or create an account to turn on end-to-end encrypted sync.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Turn on encrypted sync'), findsNothing);

    // Back to the top: Sign in entry opens the auth screen on the Sign in tab.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1400));
    await tester.pump(const Duration(milliseconds: 500));
    await _tapWhenReady(tester, find.byKey(const Key('settings-guest-sign-in')));
    await _pumpUntil(tester, find.byKey(const Key('auth-submit')), timeout: const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Welcome'), findsOneWidget);
    expect(find.byKey(const Key('auth-new-device-hint')), findsOneWidget);

    // Returning to guest keeps the local data (ocean accent).
    await tester.ensureVisible(find.byKey(const Key('auth-guest')));
    await tester.pump(const Duration(milliseconds: 200));
    await _tapWhenReady(tester, find.byKey(const Key('auth-guest')));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 20));
    await tester.pump(const Duration(milliseconds: 600));
    expect(VelaColors.activeAccent.id, 'ocean');
    state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.guest, isTrue);

    // From Settings, Create account opens the Create tab; signing up adopts the guest data.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await _pumpUntil(tester, find.byKey(const Key('settings-guest-create')), timeout: const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 400));
    await _tapWhenReady(tester, find.byKey(const Key('settings-guest-create')));
    await _pumpUntil(tester, find.byKey(const Key('auth-submit')), timeout: const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Create your'), findsOneWidget);
    expect(find.byKey(const Key('auth-guest')), findsOneWidget); // still no local account

    await tester.enterText(find.byKey(const Key('auth-name')), 'Avery');
    await tester.enterText(find.byKey(const Key('auth-email')), 'guest-flow@example.com');
    await tester.enterText(find.byKey(const Key('auth-password')), 'password123');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.ensureVisible(find.byKey(const Key('auth-submit')));
    await tester.pump(const Duration(milliseconds: 150));
    await _tapWhenReady(tester, find.byKey(const Key('auth-submit')));
    // Auto-sync targets the dead test loopback (VELA_SYNC_SERVER) and stays
    // silent, so the account is created locally and keeps the guest data.
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 40));
    await tester.pump(const Duration(milliseconds: 800));
    state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.signedIn, isTrue);
    expect(state.guest, isFalse);
    expect(state.hasSession, isTrue);
    expect(state.account!.email, 'guest-flow@example.com');
    expect(state.onboarded, isTrue);
    expect(state.settings.accent, 'ocean');
    expect(prefs.getBool('vela.guest.v1'), isNot(true));
    expect(prefs.getString('vela.account.v1') ?? '', contains('guest-flow@example.com'));
    // Let the background auto-sync attempt (dead loopback) settle.
    await tester.pump(const Duration(milliseconds: 3000));
  });

  testWidgets('accounts: create a different email (replace confirm) and remove account from this device', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'old-account@example.com', name: 'Old', password: 'password123');
    await accounts.signOut();
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.settings.v1', jsonEncode({'accent': 'ocean'}));

    await _launchApp(tester);
    await _pumpUntil(tester, find.byKey(const Key('auth-submit')), timeout: const Duration(seconds: 15));
    // A local account exists → Sign in is the default tab, Sign up is one tap away.
    expect(find.textContaining('Welcome'), findsOneWidget);
    expect(find.byKey(const Key('auth-guest')), findsNothing);
    await _tapWhenReady(tester, find.byKey(const Key('auth-tab-signup')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Create your'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('auth-name')), 'New');
    await tester.enterText(find.byKey(const Key('auth-email')), 'new-account@example.com');
    await tester.enterText(find.byKey(const Key('auth-password')), 'password456');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.ensureVisible(find.byKey(const Key('auth-submit')));
    await tester.pump(const Duration(milliseconds: 150));
    await _tapWhenReady(tester, find.byKey(const Key('auth-submit')));

    // Existing account on this phone → confirmation before replacing it.
    await _pumpUntil(tester, find.byKey(const Key('replace-account-dialog')), timeout: const Duration(seconds: 10));
    expect(find.textContaining('old-account@example.com'), findsOneWidget);
    expect(find.textContaining('encrypted cloud backup stays'), findsOneWidget);
    await _tapWhenReady(tester, find.byKey(const Key('replace-account-cancel')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(prefs.getString('vela.account.v1') ?? '', contains('old-account@example.com'));
    expect(prefs.getString('vela.account.v1') ?? '', isNot(contains('new-account@example.com')));

    // Confirm: old local account removed (cloud copy not touched by the dead
    // test loopback), new account created with its own fresh local data.
    await _tapWhenReady(tester, find.byKey(const Key('auth-submit')));
    await _pumpUntil(tester, find.byKey(const Key('replace-account-dialog')), timeout: const Duration(seconds: 10));
    await _tapWhenReady(tester, find.byKey(const Key('replace-account-confirm')));
    await _pumpUntil(tester, find.text('Add your first source'), timeout: const Duration(seconds: 45));
    await tester.pump(const Duration(milliseconds: 700));
    var state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.signedIn, isTrue);
    expect(state.account!.email, 'new-account@example.com');
    expect(state.onboarded, isFalse); // fresh account: old data was cleared
    expect(state.settings.accent, 'ember');
    await prefs.reload();
    expect(prefs.getString('vela.account.v1') ?? '', contains('new-account@example.com'));
    expect(prefs.getString('vela.settings.v1'), isNull);

    // Finish onboarding → Home → Settings → Remove account from this device.
    await tester.ensureVisible(find.text('Skip for now'));
    await tester.pump(const Duration(milliseconds: 200));
    await _tapWhenReady(tester, find.text('Skip for now'));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 20));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await _pumpUntil(tester, find.byKey(const Key('settings-remove-account')), timeout: const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Remove account from this device'), findsOneWidget);
    await _tapWhenReady(tester, find.byKey(const Key('settings-remove-account')));
    await _pumpUntil(tester, find.byKey(const Key('remove-account-dialog')), timeout: const Duration(seconds: 10));
    expect(find.textContaining('encrypted cloud backup stays'), findsOneWidget);
    await _tapWhenReady(tester, find.byKey(const Key('remove-account-confirm')));
    await _pumpUntil(tester, find.byKey(const Key('auth-submit')), timeout: const Duration(seconds: 20));
    await tester.pump(const Duration(milliseconds: 700));
    // No local account any more → Sign up is the default again, guest is back.
    expect(find.textContaining('Create your'), findsOneWidget);
    expect(find.byKey(const Key('auth-guest')), findsOneWidget);
    await prefs.reload();
    expect(prefs.getString('vela.account.v1'), isNull);
    expect(prefs.getBool('vela.onboarded.v1'), isNot(true));
    state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.signedIn, isFalse);
    expect(state.hasSession, isFalse);
    expect(state.hasLocalAccount, isFalse);
    expect(state.account, isNull);
    // Let the background auto-sync attempt (dead loopback) settle.
    await tester.pump(const Duration(milliseconds: 3000));
  });

  testWidgets('forgot PIN & password: Main recovered with account email on lock gate', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'recover-pin@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(await state.setProfilePin(Profile.defaultId, '1357'), isTrue);
    await tester.pump(const Duration(milliseconds: 400));

    // Relaunch: Main's lock gate offers email recovery too.
    await app.main();
    await tester.pump();
    await _pumpUntil(tester, find.byKey(const Key('lock-pin-input')), timeout: const Duration(seconds: 25));
    expect(find.byKey(const Key('lock-recover-email')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lock-recover-email')));
    await _pumpUntil(tester, find.byKey(const Key('recover-email')), timeout: const Duration(seconds: 10));
    expect(find.textContaining('no email is sent'), findsOneWidget);

    // Wrong email is rejected and nothing changes.
    await tester.enterText(find.byKey(const Key('recover-email')), 'wrong@example.com');
    await tester.enterText(find.byKey(const Key('recover-new-password')), 'newpass456');
    await tester.enterText(find.byKey(const Key('recover-new-pin')), '2468');
    await tester.enterText(find.byKey(const Key('recover-confirm-pin')), '2468');
    await tester.tap(find.byKey(const Key('recover-submit')));
    await _pumpUntil(tester, find.textContaining('match the account'), timeout: const Duration(seconds: 10));
    expect(find.byKey(const Key('recover-submit')), findsOneWidget);

    // Correct email + new password + matching new PIN recovers Main and unlocks.
    await tester.enterText(find.byKey(const Key('recover-email')), 'recover-pin@example.com');
    await tester.tap(find.byKey(const Key('recover-submit')));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 20));
    final unlocked = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(unlocked.isActiveProfileLocked, isFalse);
    await prefs.reload();
    final storedAccount = prefs.getString('vela.account.v1') ?? '';
    expect(storedAccount, isNot(contains('newpass456')));
    expect(storedAccount, isNot(contains('password123')));
    final storedProfiles = prefs.getString('vela.profiles.v1') ?? '';
    expect(storedProfiles, contains('"pinHash"'));
    expect(storedProfiles, isNot(contains('2468')));
    expect(storedProfiles, isNot(contains('1357')));

    // Relaunch: old PIN fails, new PIN unlocks; the account password changed too.
    await app.main();
    await tester.pump();
    await _pumpUntil(tester, find.byKey(const Key('lock-pin-input')), timeout: const Duration(seconds: 25));
    await tester.enterText(find.byKey(const Key('lock-pin-input')), '1357');
    await tester.tap(find.byKey(const Key('lock-unlock-button')));
    await _pumpUntil(tester, find.text('Wrong PIN. Try again.'), timeout: const Duration(seconds: 10));
    await tester.enterText(find.byKey(const Key('lock-pin-input')), '2468');
    await tester.tap(find.byKey(const Key('lock-unlock-button')));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 20));
    final fresh = AccountStore(prefs, iterations: 25);
    await expectLater(
      fresh.signIn(email: 'recover-pin@example.com', password: 'password123'),
      throwsA(isA<AuthException>()),
    );
    final signed = await fresh.signIn(email: 'recover-pin@example.com', password: 'newpass456');
    expect(signed.email, 'recover-pin@example.com');
  });

  testWidgets('security: background re-lock and PIN cooldown lockout (persisted)', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'security-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    var state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(await state.setProfilePin(Profile.defaultId, '1357'), isTrue);
    await tester.pump(const Duration(milliseconds: 400));

    // Relaunch onto Main's lock gate, then unlock once.
    await app.main();
    await tester.pump();
    await _pumpUntil(tester, find.byKey(const Key('lock-pin-input')), timeout: const Duration(seconds: 25));
    await tester.enterText(find.byKey(const Key('lock-pin-input')), '1357');
    await tester.tap(find.byKey(const Key('lock-unlock-button')));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.isActiveProfileLocked, isFalse);

    // Leaving the app re-locks Main (default on).
    expect(state.settings.relockOnBackground, isTrue);
    state.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.byKey(const Key('lock-pin-input')), timeout: const Duration(seconds: 10));
    expect(find.text('Your shelf is empty'), findsNothing);
    await tester.enterText(find.byKey(const Key('lock-pin-input')), '1357');
    await tester.tap(find.byKey(const Key('lock-unlock-button')));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));

    // Turning the setting off keeps the session unlocked across background pauses.
    await state.setRelockOnBackground(false);
    await tester.pump(const Duration(milliseconds: 300));
    state.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('lock-pin-input')), findsNothing);
    expect(find.text('Your shelf is empty'), findsOneWidget);

    // Turn it back on → background pauses lock again.
    await state.setRelockOnBackground(true);
    await tester.pump(const Duration(milliseconds: 300));
    state.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.byKey(const Key('lock-pin-input')), timeout: const Duration(seconds: 10));

    // Five wrong PIN attempts start a 30 s cooldown.
    for (var i = 0; i < 5; i++) {
      await tester.enterText(find.byKey(const Key('lock-pin-input')), '0000');
      await tester.tap(find.byKey(const Key('lock-unlock-button')));
      if (i < 4) {
        await _pumpUntil(tester, find.text('Wrong PIN. Try again.'), timeout: const Duration(seconds: 10));
      } else {
        await _pumpUntil(tester, find.byKey(const Key('lock-cooldown')), timeout: const Duration(seconds: 10));
      }
    }
    expect(find.textContaining('Too many attempts. Try again in'), findsOneWidget);
    final locked = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(locked.pinCooldownRemaining(Profile.defaultId), greaterThan(0));
    expect(await locked.unlockProfile('1357'), isFalse); // correct PIN refused during cooldown
    expect(locked.isActiveProfileLocked, isTrue);

    // Cooldown persists across a relaunch.
    await app.main();
    await tester.pump();
    await _pumpUntil(tester, find.byKey(const Key('lock-cooldown')), timeout: const Duration(seconds: 25));
    expect(find.textContaining('Too many attempts. Try again in'), findsOneWidget);
    final relaunched = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(relaunched.pinCooldownRemaining(Profile.defaultId), greaterThan(0));
    expect(await relaunched.unlockProfile('1357'), isFalse);
    expect(relaunched.isActiveProfileLocked, isTrue);
  });

  testWidgets('player: playback speed and sleep timer presets', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'player-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.addons.v1', jsonEncode([
      {'url': addonBase, 'enabled': true},
    ]));

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));
    await tester.tap(find.text('More info'));
    await _tapPlay(tester);
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 600));

    // Default speed is 1.0; no chips are shown.
    var player = tester.widget<VideoPlayer>(find.byType(VideoPlayer));
    expect(player.controller.value.playbackSpeed, closeTo(1.0, 0.001));
    expect(find.byKey(const Key('player-speed-chip')), findsNothing);
    expect(find.byKey(const Key('player-sleep-chip')), findsNothing);

    // Open speed sheet and pick 1.5×.
    await tester.tap(find.byTooltip('Playback speed'));
    await _pumpUntil(tester, find.text('Playback speed'), timeout: const Duration(seconds: 10));
    expect(find.text('0.5×'), findsOneWidget);
    expect(find.text('2×'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('player-speed-1.5')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('player-speed-1.5')));
    await tester.pump(const Duration(milliseconds: 600));
    await _pumpUntil(tester, find.byKey(const Key('player-speed-chip')), timeout: const Duration(seconds: 10));
    player = tester.widget<VideoPlayer>(find.byType(VideoPlayer));
    expect(player.controller.value.playbackSpeed, closeTo(1.5, 0.001));
    expect(find.descendant(of: find.byKey(const Key('player-speed-chip')), matching: find.text('1.5×')), findsOneWidget);

    // Open sleep timer sheet and pick 15 minutes → chip with countdown.
    await tester.tap(find.byKey(const Key('player-sleep-button')));
    await _pumpUntil(tester, find.text('Sleep timer'), timeout: const Duration(seconds: 10));
    expect(find.text('End of episode'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('player-sleep-15')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('player-sleep-15')));
    await _pumpUntil(tester, find.byKey(const Key('player-sleep-chip')), timeout: const Duration(seconds: 10));
    final sleepChipText = tester
        .widget<Text>(find.descendant(of: find.byKey(const Key('player-sleep-chip')), matching: find.byType(Text)))
        .data ?? '';
    expect(sleepChipText, startsWith('Sleep 1'));
    expect(sleepChipText, contains(':'));

    // Cancel the timer via the sheet (Off) → sleep chip disappears; speed chip stays.
    await tester.tap(find.byKey(const Key('player-sleep-button')));
    await _pumpUntil(tester, find.text('Sleep timer'), timeout: const Duration(seconds: 10));
    await tester.ensureVisible(find.byKey(const ValueKey('player-sleep-off')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('player-sleep-off')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('player-sleep-chip')), findsNothing);
    expect(find.byKey(const Key('player-speed-chip')), findsOneWidget);
  });

  testWidgets('sleep timer: End of episode pauses instead of autoplaying next', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'sleep-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.addons.v1', jsonEncode([
      {'url': addonBase, 'enabled': true},
    ]));

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));

    // Open the test series and play episode 1 (a 4-second clip).
    await tester.tap(find.byTooltip('Search'));
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.byType(TextField), timeout: const Duration(seconds: 10));
    await tester.enterText(find.byType(TextField), 'Vela Test Show');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await _pumpUntil(tester, find.byType(PosterCard), timeout: const Duration(seconds: 15));
    final showResult = find.descendant(of: find.byType(PosterCard), matching: find.text('Vela Test Show'));
    await tester.tap(showResult);
    await _pumpUntil(tester, find.text('Pilot'), timeout: const Duration(seconds: 15));
    await tester.tap(find.text('Play'));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 400));

    // Set the sleep timer to End of episode while episode 1 plays.
    await tester.tap(find.byKey(const Key('player-sleep-button')));
    await _pumpUntil(tester, find.text('Sleep timer'), timeout: const Duration(seconds: 10));
    await tester.ensureVisible(find.byKey(const ValueKey('player-sleep-end')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('player-sleep-end')));
    await tester.pump(const Duration(milliseconds: 300));

    // Episode ends → UP NEXT card without a countdown or autoplay.
    await _pumpUntil(tester, find.text('UP NEXT'), timeout: const Duration(seconds: 20));
    expect(find.textContaining('Playing automatically in'), findsNothing);
    expect(find.textContaining('Sleep timer ended'), findsWidgets);

    // Wait beyond the normal 8-second autoplay window: still not switched.
    final waitUntil = DateTime.now().add(const Duration(seconds: 9));
    while (DateTime.now().isBefore(waitUntil)) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.text('UP NEXT'), findsOneWidget);
    expect(find.textContaining('Sleep timer ended'), findsWidgets);

    // Manual "Play next" still moves to episode 2.
    await tester.tap(find.text('Play next'));
    final end = DateTime.now().add(const Duration(seconds: 20));
    var switched = false;
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 500));
      if (find.text('UP NEXT').evaluate().isEmpty && find.textContaining('S01E02').evaluate().isNotEmpty) {
        switched = true;
        break;
      }
    }
    expect(switched, isTrue);
  });

  testWidgets('player: Skip Intro button and next-episode preview', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'intro-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.addons.v1', jsonEncode([
      {'url': addonBase, 'enabled': true},
    ]));
    // Intro marker for the test series: 0.4s – 2.6s (auto-skip stays off).
    await prefs.setString('vela.intro.markers.v1', jsonEncode({
      'series:vela-show': {'startMs': 400, 'endMs': 2600},
    }));
    await prefs.setString('vela.settings.v1', jsonEncode({'autoSkipIntro': false}));

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));

    await tester.tap(find.byTooltip('Search'));
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.byType(TextField), timeout: const Duration(seconds: 10));
    await tester.enterText(find.byType(TextField), 'Vela Test Show');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await _pumpUntil(tester, find.byType(PosterCard), timeout: const Duration(seconds: 15));
    final showResult = find.descendant(of: find.byType(PosterCard), matching: find.text('Vela Test Show'));
    await tester.tap(showResult);
    await _pumpUntil(tester, find.text('Pilot'), timeout: const Duration(seconds: 15));
    await tester.tap(find.text('Play'));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));

    // Next-episode preview pill appears near the end of the 4s episode.
    await _pumpUntil(tester, find.byKey(const Key('player-next-preview')), timeout: const Duration(seconds: 10));
    expect(
      find.descendant(of: find.byKey(const Key('player-next-preview')), matching: find.textContaining('S01E02')),
      findsOneWidget,
    );

    // Skip Intro appears once playback enters 0.4s–2.6s; tapping jumps to the intro end.
    await _pumpUntil(tester, find.byKey(const Key('player-skip-intro')), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(const Key('player-skip-intro')));
    await tester.pump(const Duration(milliseconds: 350));
    final player = tester.widget<VideoPlayer>(find.byType(VideoPlayer));
    expect(player.controller.value.position.inMilliseconds, greaterThanOrEqualTo(2400));
    expect(find.byKey(const Key('player-skip-intro')), findsNothing);
  });

  testWidgets('player: set and clear intro markers from the Intro markers sheet', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'intro-setter@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.addons.v1', jsonEncode([
      {'url': addonBase, 'enabled': true},
    ]));

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));

    await tester.tap(find.byTooltip('Search'));
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.byType(TextField), timeout: const Duration(seconds: 10));
    await tester.enterText(find.byType(TextField), 'Vela Test Show');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await _pumpUntil(tester, find.byType(PosterCard), timeout: const Duration(seconds: 15));
    await tester.tap(find.descendant(of: find.byType(PosterCard), matching: find.text('Vela Test Show')));
    await _pumpUntil(tester, find.text('Pilot'), timeout: const Duration(seconds: 15));
    await tester.tap(find.text('Play'));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 400));

    // Pause so the position is stable, then mark the intro start.
    var player = tester.widget<VideoPlayer>(find.byType(VideoPlayer));
    await player.controller.pause();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('Intro markers'));
    await _pumpUntil(tester, find.byKey(const Key('intro-set-start')), timeout: const Duration(seconds: 10));
    expect(find.textContaining('No saved intro'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('intro-set-start')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('intro-set-start')));
    await tester.pump(const Duration(milliseconds: 500));

    // Resume for ~0.9s, pause, then mark the intro end.
    player = tester.widget<VideoPlayer>(find.byType(VideoPlayer));
    await player.controller.play();
    await tester.pump(const Duration(milliseconds: 900));
    await player.controller.pause();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('Intro markers'));
    await _pumpUntil(tester, find.byKey(const Key('intro-set-end')), timeout: const Duration(seconds: 10));
    expect(find.textContaining('Pending start:'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('intro-set-end')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('intro-set-end')));
    await tester.pump(const Duration(milliseconds: 600));

    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    final marker = state.introMarkerFor('series:vela-show');
    expect(marker, isNotNull);
    expect(marker!.isValid, isTrue);
    expect(marker.endMs - marker.startMs, greaterThanOrEqualTo(250));
    expect(prefs.getString('vela.intro.markers.v1'), contains('"endMs"'));

    // Reopen the sheet and clear the marker.
    await tester.tap(find.byTooltip('Intro markers'));
    await _pumpUntil(tester, find.byKey(const Key('intro-clear')), timeout: const Duration(seconds: 10));
    await tester.ensureVisible(find.byKey(const Key('intro-clear')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('intro-clear')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(state.introMarkerFor('series:vela-show'), isNull);
    expect(prefs.getString('vela.intro.markers.v1'), isNot(contains('endMs')));
  });

  testWidgets('Xtream account edit in place + live channel zapping', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'xtream-edit@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    final account = await state.addXtreamAccount(server: addonBase, username: 'demo', password: 'secret', name: 'Old name');
    expect(state.xtreamAccounts.single.name, 'Old name');
    expect(state.countChannelsForXtream(account), 6);
    await tester.pump(const Duration(milliseconds: 500));

    // Settings → scroll to the Xtream account tile → edit in place.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(milliseconds: 500));
    final editKey = ValueKey('edit-xtream-${account.key}');
    await tester.scrollUntilVisible(find.byKey(editKey), 200, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(editKey));
    await _pumpUntil(tester, find.text('Edit Xtream account'), timeout: const Duration(seconds: 10));
    expect(tester.widget<TextField>(find.byKey(const Key('xtream-name'))).controller?.text, 'Old name');
    expect(tester.widget<TextField>(find.byKey(const Key('xtream-server'))).controller?.text, addonBase);
    await tester.enterText(find.byKey(const Key('xtream-name')), 'Living Room');
    await tester.ensureVisible(find.byKey(const Key('xtream-submit')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('xtream-submit')));
    final deadline = DateTime.now().add(const Duration(seconds: 20));
    while (DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 300));
      if (state.xtreamAccounts.length == 1 &&
          state.xtreamAccounts.single.name == 'Living Room' &&
          find.byKey(const Key('xtream-submit')).evaluate().isEmpty) {
        break;
      }
    }
    expect(state.xtreamAccounts.single.name, 'Living Room');
    expect(state.xtreamAccounts.single.key, account.key);
    expect(state.countChannelsForXtream(account), 6);
    await _pumpUntil(tester, find.textContaining('Saved Living Room'), timeout: const Duration(seconds: 10));
    expect(prefs.getString('vela.xtream.v1'), isNull);
    final secureXtream = await const FlutterSecureStorage().read(key: 'vela.xtream.v1');
    expect(secureXtream, contains('Living Room'));

    // Live TV → play a channel; zapping buttons switch to next / previous.
    await tester.tap(find.text('Live TV').last);
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.text('Aurora News'), timeout: const Duration(seconds: 20));
    await tester.tap(find.text('Aurora News'));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('player-next-channel')), findsOneWidget);
    expect(find.byKey(const Key('player-prev-channel')), findsOneWidget);
    expect(find.text('Aurora News'), findsWidgets);

    await tester.tap(find.byKey(const Key('player-next-channel')));
    await tester.pump(const Duration(milliseconds: 400));
    final zapEnd = DateTime.now().add(const Duration(seconds: 20));
    var moved = false;
    while (DateTime.now().isBefore(zapEnd)) {
      await tester.pump(const Duration(milliseconds: 300));
      if (find.byType(VideoPlayer).evaluate().isNotEmpty && find.text('Aurora News').evaluate().isEmpty) {
        moved = true;
        break;
      }
    }
    expect(moved, isTrue);

    await tester.tap(find.byKey(const Key('player-prev-channel')));
    await tester.pump(const Duration(milliseconds: 400));
    final backEnd = DateTime.now().add(const Duration(seconds: 20));
    var returned = false;
    while (DateTime.now().isBefore(backEnd)) {
      await tester.pump(const Duration(milliseconds: 300));
      if (find.byType(VideoPlayer).evaluate().isNotEmpty && find.text('Aurora News').evaluate().isNotEmpty) {
        returned = true;
        break;
      }
    }
    expect(returned, isTrue);
  });

  testWidgets('local M3U import: paste playlist -> channels, EPG and live Now/Next player', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'local-m3u@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));

    // Live TV → Add M3U playlist → Local file or text tab.
    await tester.tap(find.text('Live TV').last);
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.text('No live sources yet'), timeout: const Duration(seconds: 10));
    await tester.tap(find.text('Add M3U playlist'));
    await _pumpUntil(tester, find.byKey(const Key('playlist-url')), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(const Key('playlist-mode-local')));
    await _pumpUntil(tester, find.byKey(const Key('playlist-local-content')), timeout: const Duration(seconds: 10));
    expect(find.byKey(const Key('playlist-pick-file')), findsOneWidget);
    expect(find.byKey(const Key('playlist-url')), findsNothing);

    final m3u = '#EXTM3U x-tvg-url="$addonBase/epg.xml"\n'
        '#EXTINF:-1 tvg-id="aurora-news" tvg-name="Aurora News" group-title="News",Local News One\n'
        '$addonBase/hls/vela.m3u8\n'
        '#EXTINF:-1 tvg-id="sport-one" tvg-name="Sport One" group-title="Sports",Local Sports Two\n'
        '$addonBase/hls/vela.m3u8\n';
    await tester.enterText(find.byKey(const Key('playlist-name')), 'Local List');
    await tester.enterText(find.byKey(const Key('playlist-local-content')), m3u);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.ensureVisible(find.byKey(const Key('playlist-rights')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('playlist-rights')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.ensureVisible(find.text('Add playlist'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Add playlist'));

    // Channels load from the local content; EPG comes from the header x-tvg-url.
    await _pumpUntil(tester, find.text('Local News One'), timeout: const Duration(seconds: 20));
    expect(find.text('Local Sports Two'), findsOneWidget);
    expect(find.text('2 channels · 1 playlist'), findsOneWidget);
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    final cfg = state.playlists.single;
    expect(cfg.isLocal, isTrue);
    expect(cfg.content, contains('#EXTM3U'));
    expect(state.countChannelsForPlaylist(cfg.url), 2);
    await prefs.reload();
    expect(prefs.getString('vela.playlists.v1'), isNull);
    final securePlaylists = await const FlutterSecureStorage().read(key: 'vela.playlists.v1');
    expect(securePlaylists, contains('Local News One'));
    await _pumpUntil(tester, find.textContaining('Now · '), timeout: const Duration(seconds: 15));

    // Play a local-playlist channel: Now/Next strip + channel number + zapping.
    await tester.tap(find.text('Local News One'));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    await _pumpUntil(tester, find.byKey(const Key('live-player-now-next')), timeout: const Duration(seconds: 10));
    expect(find.textContaining('Now · '), findsWidgets);
    expect(find.textContaining('Next · '), findsWidgets);
    expect(find.byKey(const Key('player-next-channel')), findsOneWidget);
    await tester.tap(find.byKey(const Key('player-next-channel')));
    final end = DateTime.now().add(const Duration(seconds: 20));
    var switched = false;
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 300));
      if (find.byType(VideoPlayer).evaluate().isNotEmpty && find.textContaining('#2 · ').evaluate().isNotEmpty) {
        switched = true;
        break;
      }
    }
    expect(switched, isTrue);
  });

  testWidgets('local files: import video -> Home section -> local playback -> remove', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'local-files@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);

    // Download a sample test video and import it through the app's public API.
    final client = HttpClient();
    final req = await client.getUrl(Uri.parse('$addonBase/media/vela-orbit-720.mp4'));
    final resp = await req.close();
    final bytes = <int>[];
    await for (final chunk in resp) {
      bytes.addAll(chunk);
    }
    client.close();
    expect(bytes.length, greaterThan(1000));
    final tmpFile = File('${Directory.systemTemp.path}/vela-local-sample.mp4');
    await tmpFile.writeAsBytes(bytes);
    final saved = await state.importLocalMediaFile(tmpFile.path, name: 'Local Sample.mp4');
    expect(saved, isNotNull);
    await tester.pump(const Duration(milliseconds: 500));

    // Home switches from the empty shelf to the Local files section.
    await _pumpUntil(tester, find.text('Local files'), timeout: const Duration(seconds: 10));
    await _pumpUntil(tester, find.text('Local Sample.mp4'), timeout: const Duration(seconds: 10));
    expect(find.text('1 on this device'), findsOneWidget);
    expect(find.text('Your shelf is empty'), findsNothing);

    // Tap it → local file plays in the player and doesn't touch watch progress.
    await tester.tap(find.text('Local Sample.mp4'));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    final player = tester.widget<VideoPlayer>(find.byType(VideoPlayer));
    expect(player.controller.value.isInitialized, isTrue);
    expect(player.controller.value.duration.inMilliseconds, greaterThan(1000));
    expect(prefs.getString('vela.progress.v1'), isNull);

    // Back to Home → Settings → Local files → remove.
    await tester.tap(find.byTooltip('Back'));
    await _pumpUntil(tester, find.text('Local files'), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.scrollUntilVisible(find.text('Local files (1)'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Local files (1)'));
    await _pumpUntil(tester, find.text('Local Sample.mp4'), timeout: const Duration(seconds: 10));
    // Let the page slide-in transition finish before tapping the delete icon
    // at the right edge of the row.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(ValueKey('local-delete-${saved!.id}')));
    await _pumpUntil(tester, find.byKey(const Key('confirm-delete-local')), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(const Key('confirm-delete-local')));
    await _pumpUntil(tester, find.byKey(const Key('local-empty')), timeout: const Duration(seconds: 10));
    expect(state.localMedia, isEmpty);
    expect(await File(saved.path).exists(), isFalse);
    expect(await tmpFile.exists(), isTrue);
    expect(prefs.getString('vela.local.media.v1'), '[]');
  });

  testWidgets('WebDAV server: add, browse folders, play a file, remove', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'webdav-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);

    // Settings → Add WebDAV server.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.scrollUntilVisible(find.text('Add WebDAV server'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Add WebDAV server'));
    await _pumpUntil(tester, find.byKey(const Key('webdav-url')), timeout: const Duration(seconds: 10));

    // Fill the WebDAV sheet and connect (auth errors are covered by unit tests).
    await tester.enterText(find.byKey(const Key('webdav-name')), 'Home NAS');
    await tester.enterText(find.byKey(const Key('webdav-url')), '$addonBase/dav');
    await tester.enterText(find.byKey(const Key('webdav-username')), 'demo');
    await tester.enterText(find.byKey(const Key('webdav-password')), 'secret');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byKey(const Key('webdav-rights')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('webdav-rights')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.ensureVisible(find.byKey(const Key('webdav-submit')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('webdav-submit')));
    final connectDeadline = DateTime.now().add(const Duration(seconds: 20));
    while (DateTime.now().isBefore(connectDeadline)) {
      await tester.pump(const Duration(milliseconds: 300));
      if (state.mediaServers.length == 1 && find.byKey(const Key('webdav-submit')).evaluate().isEmpty) break;
    }
    expect(state.mediaServers.length, 1);
    expect(state.mediaServers.single.name, 'Home NAS');
    expect(state.mediaServers.single.url, '$addonBase/dav');
    await prefs.reload();
    expect(prefs.getString('vela.media_servers.v1'), isNull);
    final secureServers = await const FlutterSecureStorage().read(key: 'vela.media_servers.v1');
    expect(secureServers, contains('Home NAS'));
    expect(secureServers, contains('secret'));

    // Tile appears in Settings → open browser → folders and videos only.
    final server = state.mediaServers.single;
    final tileKey = ValueKey('webdav-tile-${server.id}');
    await tester.scrollUntilVisible(find.byKey(tileKey), 200, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(tileKey));
    await _pumpUntil(tester, find.text('Movies'), timeout: const Duration(seconds: 15));
    expect(find.text('Shows'), findsOneWidget);
    expect(find.text('readme.txt'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('webdav-folder-Movies')));
    await _pumpUntil(tester, find.text('The Quiet Orbit.mp4'), timeout: const Duration(seconds: 15));
    await tester.tap(find.byKey(const ValueKey('webdav-file-The Quiet Orbit.mp4')));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    final player = tester.widget<VideoPlayer>(find.byType(VideoPlayer));
    expect(player.controller.value.isInitialized, isTrue);
    expect(prefs.getString('vela.progress.v1'), isNull);

    // Back through the browser to Settings and remove the server.
    await tester.tap(find.byKey(const Key('player-back')));
    await _pumpUntil(tester, find.text('The Quiet Orbit.mp4'), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('Up'));
    await _pumpUntil(tester, find.text('Shows'), timeout: const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('Back'));
    await _pumpUntil(tester, find.byKey(tileKey), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    // Make sure the remove icon is fully on screen (the restored scroll
    // position can leave the tile at the very top edge).
    await tester.ensureVisible(find.byKey(ValueKey('webdav-remove-${server.id}')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(ValueKey('webdav-remove-${server.id}')));
    await _pumpUntil(tester, find.byKey(const Key('confirm-remove-media-server')), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(const Key('confirm-remove-media-server')));
    final removeDeadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(removeDeadline) && state.mediaServers.isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(state.mediaServers, isEmpty);
    expect(await const FlutterSecureStorage().read(key: 'vela.media_servers.v1'), '[]');
  });

  testWidgets('Jellyfin / Emby server: add Jellyfin, browse movies & episodes, play, remove', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'jellyfin-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);

    // Settings → Add Jellyfin / Emby server.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.scrollUntilVisible(find.text('Add Jellyfin / Emby server'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Add Jellyfin / Emby server'));
    await _pumpUntil(tester, find.byKey(const Key('jellyfin-url')), timeout: const Duration(seconds: 10));
    expect(find.byKey(const Key('jellyfin-kind-jellyfin')), findsOneWidget);
    expect(find.byKey(const Key('jellyfin-kind-emby')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('jellyfin-name')), 'Home Jellyfin');
    await tester.enterText(find.byKey(const Key('jellyfin-url')), '$addonBase/jellyfin');
    await tester.enterText(find.byKey(const Key('jellyfin-username')), 'demo');
    await tester.enterText(find.byKey(const Key('jellyfin-password')), 'secret');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byKey(const Key('jellyfin-rights')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('jellyfin-rights')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.ensureVisible(find.byKey(const Key('jellyfin-submit')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('jellyfin-submit')));
    final connectDeadline = DateTime.now().add(const Duration(seconds: 20));
    while (DateTime.now().isBefore(connectDeadline)) {
      await tester.pump(const Duration(milliseconds: 300));
      if (state.mediaServers.length == 1 && find.byKey(const Key('jellyfin-submit')).evaluate().isEmpty) break;
    }
    expect(state.mediaServers.length, 1);
    final server = state.mediaServers.single;
    expect(server.kind, 'jellyfin');
    expect(server.name, 'Home Jellyfin');
    expect(server.id, startsWith('jf'));
    await prefs.reload();
    expect(prefs.getString('vela.media_servers.v1'), isNull);
    final secureServers = await const FlutterSecureStorage().read(key: 'vela.media_servers.v1');
    expect(secureServers, contains('Home Jellyfin'));
    expect(secureServers, contains('secret'));

    // Tile opens the Jellyfin browser with movies and episodes.
    final tileKey = ValueKey('webdav-tile-${server.id}');
    await tester.scrollUntilVisible(find.byKey(tileKey), 200, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(tileKey));
    await _pumpUntil(tester, find.text('The Quiet Orbit'), timeout: const Duration(seconds: 15));
    expect(find.text('Vela Test Show · S01E01 · Pilot'), findsOneWidget);
    expect(find.text('Movie · 2024'), findsOneWidget);

    // Play the movie; server playback skips watch progress.
    await tester.tap(find.byKey(const ValueKey('jellyfin-item-movie-1')));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    final player = tester.widget<VideoPlayer>(find.byType(VideoPlayer));
    expect(player.controller.value.isInitialized, isTrue);
    expect(prefs.getString('vela.progress.v1'), isNull);

    // Back to Settings and remove the server.
    await tester.tap(find.byKey(const Key('player-back')));
    await _pumpUntil(tester, find.text('The Quiet Orbit'), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('jellyfin-back')));
    await _pumpUntil(tester, find.byKey(tileKey), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    // Make sure the remove icon is fully on screen (the restored scroll
    // position can leave the tile at the very top edge).
    await tester.ensureVisible(find.byKey(ValueKey('webdav-remove-${server.id}')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(ValueKey('webdav-remove-${server.id}')));
    await _pumpUntil(tester, find.byKey(const Key('confirm-remove-media-server')), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(const Key('confirm-remove-media-server')));
    final removeDeadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(removeDeadline) && state.mediaServers.isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(state.mediaServers, isEmpty);
    expect(await const FlutterSecureStorage().read(key: 'vela.media_servers.v1'), '[]');
  });

  testWidgets('Xtream VOD & series: movies, categories, episodes, playback', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'xtream-vod@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    final account = await state.addXtreamAccount(server: addonBase, username: 'demo', password: 'secret', name: 'Home IPTV');
    await tester.pump(const Duration(milliseconds: 500));

    // Settings → tap the Xtream tile → opens the movies & series library.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(milliseconds: 500));
    final tileKey = ValueKey('xtream-tile-${account.key}');
    await tester.scrollUntilVisible(find.byKey(tileKey), 200, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(tileKey).first);
    await _pumpUntil(tester, find.text('The Quiet Orbit'), timeout: const Duration(seconds: 20));
    expect(find.text('Ember Coast'), findsOneWidget);
    expect(find.text('Films'), findsOneWidget);
    expect(find.text('Sci-Fi'), findsOneWidget);

    // Category filter narrows the list.
    await tester.tap(find.byKey(const ValueKey('xtream-category-2')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Ember Coast'), findsOneWidget);
    expect(find.text('The Quiet Orbit'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('xtream-category-all')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('The Quiet Orbit'), findsOneWidget);

    // Play a movie directly from the VOD list.
    await tester.tap(find.byKey(const ValueKey('xtream-vod-201')));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    final moviePlayer = tester.widget<VideoPlayer>(find.byType(VideoPlayer));
    expect(moviePlayer.controller.value.isInitialized, isTrue);
    expect(prefs.getString('vela.progress.v1'), isNull);
    await tester.tap(find.byKey(const Key('player-back')));
    await _pumpUntil(tester, find.text('The Quiet Orbit'), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));

    // Series → episodes sheet → play an episode.
    await tester.tap(find.byKey(const Key('xtream-mode-series')));
    await _pumpUntil(tester, find.text('Vela Test Show'), timeout: const Duration(seconds: 20));
    await tester.tap(find.byKey(const ValueKey('xtream-series-301')));
    await _pumpUntil(tester, find.byKey(const ValueKey('xtream-episode-401')), timeout: const Duration(seconds: 15));
    // Let the episode sheet finish its slide-in animation before tapping a row.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('S01E01 · Pilot'), findsOneWidget);
    expect(find.text('S01E02 · Second Signal'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('xtream-episode-402')));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    final epPlayer = tester.widget<VideoPlayer>(find.byType(VideoPlayer));
    expect(epPlayer.controller.value.isInitialized, isTrue);
    expect(prefs.getString('vela.progress.v1'), isNull);
  });

  testWidgets('live TV: channel numbers, in-player mini guide & number jump', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'live-guide@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    await state.addXtreamAccount(server: addonBase, username: 'demo', password: 'secret', name: 'Home IPTV');
    await tester.pump(const Duration(milliseconds: 400));

    // Live TV list shows channel numbers and EPG.
    await tester.tap(find.text('Live TV').last);
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.text('Aurora News'), timeout: const Duration(seconds: 20));
    await _pumpUntil(tester, find.textContaining('Now · '), timeout: const Duration(seconds: 20));
    expect(find.text('#1'), findsOneWidget);
    expect(find.text('#6'), findsOneWidget);

    // Play a channel → open the in-player channel guide.
    await tester.tap(find.text('Aurora News'));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    await _pumpUntil(tester, find.byKey(const Key('player-live-guide')), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(const Key('player-live-guide')));
    await _pumpUntil(tester, find.byKey(const Key('live-guide-search')), timeout: const Duration(seconds: 10));
    expect(find.text('Channel guide'), findsOneWidget);
    expect(find.byKey(const ValueKey('live-guide-entry-0')), findsOneWidget);
    expect(find.byType(ListView), findsWidgets);
    expect(find.textContaining('Now · '), findsWidgets);

    // Typing channel number 5 + Go jumps to channel #5.
    await tester.enterText(find.byKey(const Key('live-guide-search')), '5');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pump(const Duration(milliseconds: 400));
    await _pumpUntil(tester, find.textContaining('#5 · '), timeout: const Duration(seconds: 20));
    expect(find.byType(VideoPlayer), findsOneWidget);
    expect(find.text('Aurora News'), findsNothing);

    // Reopen the guide and pick another channel by tap (search by name).
    await tester.tap(find.byKey(const Key('player-live-guide')));
    await _pumpUntil(tester, find.byKey(const Key('live-guide-search')), timeout: const Duration(seconds: 10));
    await tester.enterText(find.byKey(const Key('live-guide-search')), 'Aurora');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Aurora News').last);
    await tester.pump(const Duration(milliseconds: 400));
    final readyEnd = DateTime.now().add(const Duration(seconds: 20));
    var ready = false;
    while (DateTime.now().isBefore(readyEnd)) {
      await tester.pump(const Duration(milliseconds: 300));
      if (find.byType(VideoPlayer).evaluate().isNotEmpty && find.text('Aurora News').evaluate().isNotEmpty) {
        ready = true;
        break;
      }
    }
    expect(ready, isTrue);
  });

  testWidgets('theme: switch Dark / AMOLED / Light in Settings -> applies app-wide & persists', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'theme-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    expect(VelaColors.mode, VelaThemeMode.dark);

    // Settings -> Customization -> Theme.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await _pumpUntil(tester, find.byIcon(Icons.settings_rounded), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Theme'), 220, scrollable: scrollable);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Theme'));
    await _pumpUntil(tester, find.byKey(const Key('theme-sheet')), timeout: const Duration(seconds: 10));
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('AMOLED'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);

    // AMOLED -> true black surfaces, persisted in settings JSON.
    await tester.tap(find.byKey(const ValueKey('theme-option-amoled')));
    await tester.pump(const Duration(milliseconds: 700));
    // setTheme persists first, then notifies: pump one more frame so the
    // rebuilt MaterialApp theme is in the tree before reading it.
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('theme-sheet')), findsNothing);
    expect(VelaColors.mode, VelaThemeMode.amoled);
    final state = tester.element(find.byType(Scaffold).first).read<AppState>();
    expect(state.settings.theme, 'amoled');
    var persisted = jsonDecode(prefs.getString('vela.settings.v1')!) as Map<String, dynamic>;
    expect(persisted['theme'], 'amoled');
    expect(Theme.of(tester.element(find.byType(Scaffold).first)).scaffoldBackgroundColor, const Color(0xFF000000));

    // Light -> paper palette + light color scheme.
    await tester.scrollUntilVisible(find.text('Theme'), 220, scrollable: scrollable);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Theme'));
    await _pumpUntil(tester, find.byKey(const ValueKey('theme-option-light')), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(const ValueKey('theme-option-light')));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 200));
    expect(VelaColors.mode, VelaThemeMode.light);
    final state2 = tester.element(find.byType(Scaffold).first).read<AppState>();
    expect(state2.settings.theme, 'light');
    persisted = jsonDecode(prefs.getString('vela.settings.v1')!) as Map<String, dynamic>;
    expect(persisted['theme'], 'light');
    final lightTheme = Theme.of(tester.element(find.byType(Scaffold).first));
    expect(lightTheme.brightness, Brightness.light);
    expect(lightTheme.scaffoldBackgroundColor, const Color(0xFFF5F2ED));

    // Back to Dark (the default).
    await tester.scrollUntilVisible(find.text('Theme'), 220, scrollable: scrollable);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Theme'));
    await _pumpUntil(tester, find.byKey(const ValueKey('theme-option-dark')), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(const ValueKey('theme-option-dark')));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 200));
    expect(VelaColors.mode, VelaThemeMode.dark);
    final state3 = tester.element(find.byType(Scaffold).first).read<AppState>();
    expect(state3.settings.theme, 'dark');
    expect(Theme.of(tester.element(find.byType(Scaffold).first)).scaffoldBackgroundColor, const Color(0xFF0A0B10));
  });

  testWidgets('subtitle appearance: settings sheet preview -> player subtitles use the style', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'subs-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.addons.v1', jsonEncode([
      {'url': addonBase, 'enabled': true},
    ]));

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));

    // Settings → Playback → Subtitle appearance.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await _pumpUntil(tester, find.byIcon(Icons.settings_rounded), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Subtitle appearance'), 220, scrollable: scrollable);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Subtitle appearance'));
    await _pumpUntil(tester, find.byKey(const Key('subtitle-style-sheet')), timeout: const Duration(seconds: 10));

    Text previewText() => tester.widget<Text>(find.byKey(const Key('subtitle-preview-text')));
    Container previewBox() => tester.widget<Container>(find.byKey(const Key('subtitle-preview-box')));
    // Defaults: medium size, medium background, white text.
    expect(previewText().style!.fontSize, 18);
    expect(previewText().style!.color, const Color(0xFFFFFFFF));
    expect((previewBox().decoration as BoxDecoration).color, Colors.black.withValues(alpha: 0.62));

    // Choose Extra large, Strong background, Yellow text — preview updates live.
    await tester.ensureVisible(find.byKey(const ValueKey('subtitle-size-xlarge')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('subtitle-size-xlarge')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byKey(const ValueKey('subtitle-bg-high')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('subtitle-bg-high')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byKey(const ValueKey('subtitle-color-yellow')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('subtitle-color-yellow')));
    await tester.pump(const Duration(milliseconds: 300));

    expect(previewText().style!.fontSize, 27);
    expect(previewText().style!.color, const Color(0xFFFFE082));
    expect((previewBox().decoration as BoxDecoration).color, Colors.black.withValues(alpha: 0.85));
    final persisted = jsonDecode(prefs.getString('vela.settings.v1')!) as Map<String, dynamic>;
    expect(persisted['subtitleSize'], 'xlarge');
    expect(persisted['subtitleBackground'], 'high');
    expect(persisted['subtitleColor'], 'yellow');

    // Close the sheet.
    Navigator.of(tester.element(find.byKey(const Key('subtitle-style-sheet')))).pop();
    await tester.pump(const Duration(milliseconds: 500));

    // Play The Quiet Orbit, pick English subtitles and wait for a rendered cue.
    await tester.tap(find.text('Home').last);
    await tester.pump(const Duration(milliseconds: 400));
    await _pumpUntil(tester, find.text('More info'), timeout: const Duration(seconds: 10));
    await tester.tap(find.text('More info'));
    await _tapPlay(tester);
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.byTooltip('Subtitles'));
    await _pumpUntil(tester, find.text('English'), timeout: const Duration(seconds: 10));
    // M45: subtitle delay controls — shift later twice, then reset to 0.
    expect(find.byKey(const Key('player-subtitle-delay-value')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('player-subtitle-delay-value'))).data, 'Subtitle delay: 0.0 s');
    await tester.tap(find.byKey(const Key('subtitle-delay-plus')));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.byKey(const Key('subtitle-delay-plus')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.widget<Text>(find.byKey(const Key('player-subtitle-delay-value'))).data, 'Subtitle delay: +1.0 s');
    final withDelay = jsonDecode(prefs.getString('vela.settings.v1')!) as Map<String, dynamic>;
    expect(withDelay['subtitleDelayMs'], 1000);
    await tester.tap(find.byKey(const Key('subtitle-delay-reset')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.widget<Text>(find.byKey(const Key('player-subtitle-delay-value'))).data, 'Subtitle delay: 0.0 s');
    await tester.tap(find.text('English'));
    await _pumpUntil(tester, find.byKey(const Key('player-subtitle-text')), timeout: const Duration(seconds: 20));
    final cue = tester.widget<Text>(find.byKey(const Key('player-subtitle-text')));
    expect(cue.style!.fontSize, 27);
    expect(cue.style!.color, const Color(0xFFFFE082));
    final box = tester.widget<Container>(find.byKey(const Key('player-subtitle-box')));
    expect((box.decoration as BoxDecoration).color, Colors.black.withValues(alpha: 0.85));
    expect(box.padding, const EdgeInsets.symmetric(horizontal: 18, vertical: 9));
  });

  testWidgets('biometric unlock: settings toggle, lock gate failure/success, switch to locked profile', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'biometric-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);
    final fakeBio = _TestBiometricAuthenticator();
    BiometricAuth.overrideForTesting = fakeBio;
    addTearDown(() {
      BiometricAuth.overrideForTesting = null;
    });

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.settings.biometricUnlock, isFalse);
    expect(state.canUseBiometrics, isFalse);

    // Settings → Playback → toggle "Unlock with biometrics" on.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await _pumpUntil(tester, find.byIcon(Icons.settings_rounded), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Unlock with biometrics'), 220, scrollable: scrollable);
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.biometricAvailability.available, isTrue); // probed at launch via the fake authenticator
    await tester.tap(find.text('Unlock with biometrics'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(state.settings.biometricUnlock, isTrue);
    expect(state.canUseBiometrics, isTrue);
    final persisted = jsonDecode(prefs.getString('vela.settings.v1')!) as Map<String, dynamic>;
    expect(persisted['biometricUnlock'], isTrue);

    // Give Main a PIN and re-lock it through the background pause hook.
    expect(await state.setProfilePin(Profile.defaultId, '1357'), isTrue);
    state.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.byKey(const Key('lock-pin-input')), timeout: const Duration(seconds: 10));
    expect(find.byKey(const Key('lock-biometric-button')), findsOneWidget);
    expect(find.text('Unlock with biometrics'), findsOneWidget);

    // Failed biometric attempt keeps the gate and explains the PIN fallback.
    // Wait for the lock-gate switcher transition to settle so the button is
    // actually hit-testable (iOS can still be fading in).
    final bioReadyDeadline = DateTime.now().add(const Duration(seconds: 6));
    while (DateTime.now().isBefore(bioReadyDeadline) && find.byKey(const Key('lock-biometric-button')).hitTestable().evaluate().isEmpty) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    fakeBio.outcome = BiometricOutcome.failed;
    await tester.tap(find.byKey(const Key('lock-biometric-button')));
    await _pumpUntil(tester, find.text('Biometric unlock failed. Use your PIN instead.'), timeout: const Duration(seconds: 10));
    expect(find.byKey(const Key('lock-pin-input')), findsOneWidget);
    expect(state.isActiveProfileLocked, isTrue);

    // Successful biometric unlock opens the app.
    fakeBio.outcome = BiometricOutcome.success;
    await tester.tap(find.byKey(const Key('lock-biometric-button')));
    // Unlocking returns to whichever tab was open before the lock (Settings here).
    final unlockDeadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(unlockDeadline) && find.byKey(const Key('lock-pin-input')).evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('lock-pin-input')), findsNothing);
    expect(state.isActiveProfileLocked, isFalse);
    expect(fakeBio.calls, 2);
    expect(fakeBio.reasons.last, contains('Main'));

    // Create "Kids" with a PIN, then switch back to Main (owner) and go Home.
    final kids = await state.addProfile('Kids');
    expect(kids, isNotNull);
    expect(await state.switchProfile(Profile.defaultId, pin: '1357'), isTrue);
    expect(await state.setProfilePin(kids!.id, '2468'), isTrue);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Home').last);
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 10));

    // Avatar → Profiles → Kids tile → PIN dialog offers "Use biometrics".
    await tester.tap(find.byKey(const Key('home-avatar')).first);
    await _pumpUntil(tester, find.text('New profile'), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(ValueKey('profile-tile-${kids.id}')));
    await _pumpUntil(tester, find.byKey(const Key('profile-pin-verify-input')), timeout: const Duration(seconds: 10));
    expect(find.byKey(const Key('profile-pin-biometric-button')), findsOneWidget);
    fakeBio.outcome = BiometricOutcome.success;
    await tester.tap(find.byKey(const Key('profile-pin-biometric-button')));
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 15));
    expect(state.activeProfile.id, kids.id);
    expect(state.activeProfile.name, 'Kids');
    expect(fakeBio.reasons.last, contains('Kids'));
    expect(fakeBio.calls, 3);
    // Kids has its own (default off) biometric setting → not offered in Kids' session.
    expect(state.canUseBiometrics, isFalse);
  });


  testWidgets('player keyboard controls: Space pause/play, arrows seek, M mute, Esc back', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'keyboard-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.addons.v1', jsonEncode([
      {'url': addonBase, 'enabled': true},
    ]));

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));
    await tester.tap(find.text('More info'));
    await _tapPlay(tester);
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 900));
    final controller = tester.widget<VideoPlayer>(find.byType(VideoPlayer)).controller;
    expect(controller.value.isPlaying, isTrue);

    // Space toggles play/pause.
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 400));
    expect(controller.value.isPlaying, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 600));
    expect(controller.value.isPlaying, isTrue);

    // ArrowRight seeks forward ~10s, ArrowLeft back ~10s (click is 24s long).
    final before = controller.value.position.inMilliseconds;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 700));
    final afterFwd = controller.value.position.inMilliseconds;
    expect(afterFwd - before, greaterThan(7000));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump(const Duration(milliseconds: 700));
    final afterBack = controller.value.position.inMilliseconds;
    expect(afterFwd - afterBack, greaterThan(7000));

    // M mutes and unmutes.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
    await tester.pump(const Duration(milliseconds: 400));
    expect(controller.value.volume, 0.0);
    expect(find.text('Muted'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
    await tester.pump(const Duration(milliseconds: 400));
    expect(controller.value.volume, closeTo(1.0, 0.001));

    // Escape leaves the player (back to the detail page); the pop transition
    // keeps the VideoPlayer in the tree for a few frames.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    final popDeadline = DateTime.now().add(const Duration(seconds: 6));
    while (DateTime.now().isBefore(popDeadline) && find.byType(VideoPlayer).evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(VideoPlayer), findsNothing);
    await _pumpUntil(tester, find.text('Play'), timeout: const Duration(seconds: 10));
  });


  testWidgets('language: switch to Español -> shell, Settings and lock gate translate; back to English', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'language-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    expect(find.text('Home'), findsWidgets);
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.settings.language, 'system');

    // Settings → Customization → Language → Español.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await _pumpUntil(tester, find.byIcon(Icons.settings_rounded), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.byKey(const Key('language-row')), 200, scrollable: scrollable);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('language-row')));
    await _pumpUntil(tester, find.byKey(const Key('language-sheet')), timeout: const Duration(seconds: 10));
    expect(find.text('Language'), findsWidgets);
    expect(find.text('System default'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('language-option-es')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('language-option-es')));
    await tester.pump(const Duration(milliseconds: 700));

    // Shell + Settings home are now Spanish and the choice is persisted.
    expect(state.settings.language, 'es');
    final persisted = jsonDecode(prefs.getString('vela.settings.v1')!) as Map<String, dynamic>;
    expect(persisted['language'], 'es');
    expect(find.text('Inicio'), findsWidgets);
    expect(find.text('TV en vivo'), findsWidgets);
    expect(find.text('Biblioteca'), findsWidgets);
    expect(find.text('Ajustes'), findsWidgets);
    expect(find.text('Idioma'), findsOneWidget); // Customization row
    expect(find.text('Perfiles'), findsOneWidget);

    // The lock gate is translated too (wrong PIN message included).
    expect(await state.setProfilePin(Profile.defaultId, '1357'), isTrue);
    state.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.byKey(const Key('lock-pin-input')), timeout: const Duration(seconds: 10));
    expect(find.text('Este perfil está bloqueado'), findsOneWidget);
    expect(find.textContaining('Introduce el PIN de 4 dígitos para ver contenido como Main.'), findsOneWidget);
    expect(find.text('Desbloquear'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('lock-pin-input')), '0000');
    await tester.tap(find.byKey(const Key('lock-unlock-button')));
    await _pumpUntil(tester, find.text('PIN incorrecto. Inténtalo de nuevo.'), timeout: const Duration(seconds: 10));
    await tester.enterText(find.byKey(const Key('lock-pin-input')), '1357');
    await tester.tap(find.byKey(const Key('lock-unlock-button')));
    final unlockDeadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(unlockDeadline) && find.byKey(const Key('lock-pin-input')).evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('lock-pin-input')), findsNothing);

    // Back on Settings: switch to English, then back to System default.
    final scrollable2 = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.byKey(const Key('language-row')), 160, scrollable: scrollable2);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('language-row')));
    await _pumpUntil(tester, find.byKey(const Key('language-sheet')), timeout: const Duration(seconds: 10));
    await tester.ensureVisible(find.byKey(const ValueKey('language-option-en')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('language-option-en')));
    await tester.pump(const Duration(milliseconds: 700));
    expect(state.settings.language, 'en');
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Profiles'), findsOneWidget);
    expect(find.text('Settings'), findsWidgets);
    expect(jsonDecode(prefs.getString('vela.settings.v1')!)['language'], 'en');

    await tester.tap(find.byKey(const Key('language-row')));
    await _pumpUntil(tester, find.byKey(const Key('language-sheet')), timeout: const Duration(seconds: 10));
    await tester.ensureVisible(find.byKey(const ValueKey('language-option-system')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('language-option-system')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(state.settings.language, 'system');
    expect(jsonDecode(prefs.getString('vela.settings.v1')!)['language'], 'system');
  });


  testWidgets('keyboard: 1-4 switch tabs, Tab traversal shows focus rings, digits ignored while searching', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'keys-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));

    // 4 jumps straight to Settings.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await _pumpUntil(tester, find.byIcon(Icons.settings_rounded), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Settings'), findsWidgets);

    bool focusRingActive() {
      final rings = find.byType(VelaFocusRing);
      for (final ring in rings.evaluate()) {
        final boxes = find.descendant(
          of: find.byElementPredicate((e) => e == ring),
          matching: find.byType(DecoratedBox),
        );
        for (final c in boxes.evaluate()) {
          final border = ((c.widget as DecoratedBox).decoration as BoxDecoration?)?.border;
          if (border is Border && border.top.color == VelaColors.accent) return true;
        }
      }
      return false;
    }

    // Tab walks the visible Settings rows; a focused custom row paints its accent ring.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 150));
    final visited = <FocusNode>[];
    var sawRing = false;
    for (var i = 0; i < 30 && !(sawRing && visited.length >= 3); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump(const Duration(milliseconds: 40));
      final node = FocusManager.instance.primaryFocus;
      if (node != null && !visited.contains(node)) visited.add(node);
      // Let the 110 ms focus-ring tween reach the accent colour.
      await tester.pump(const Duration(milliseconds: 150));
      sawRing = focusRingActive();
    }
    expect(visited.length, greaterThanOrEqualTo(3));
    expect(sawRing, isTrue, reason: 'a focused Settings row should paint its accent focus ring');

    // 3 = Library (Home is offstage).
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await _pumpUntil(tester, find.textContaining('Nothing saved yet'), timeout: const Duration(seconds: 10));
    expect(find.textContaining('Nothing saved yet'), findsOneWidget);
    expect(find.text('Your shelf is empty'), findsNothing);

    // 2 = Live TV; while its search field has focus, digits stay text.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await _pumpUntil(tester, find.byTooltip('Search channels'), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('Search channels'));
    await _pumpUntil(tester, find.byKey(const Key('live-search')), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('live-search')), findsOneWidget);
    expect(find.text('Your shelf is empty'), findsNothing);

    // Leaving the field makes 1 go back Home.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 10));
    expect(find.text('Your shelf is empty'), findsOneWidget);
  });

  testWidgets('language: Spanish sign-in copy, localized errors, and Spanish profiles dialogs (persists across sign-out)', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'es-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Your shelf is empty'), timeout: const Duration(seconds: 25));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    await state.setLanguage('es');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Inicio'), findsWidgets);

    // Signing out keeps Spanish on the sign-in screen (device-level choice).
    await state.signOut();
    await _pumpUntil(tester, find.byKey(const Key('auth-submit')), timeout: const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Bienvenido'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsWidgets);
    expect(find.text('Correo electrónico'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
    expect(find.text('Crear cuenta'), findsNothing);
    expect(jsonDecode(prefs.getString('vela.settings.v1')!)['language'], 'es');
    expect(prefs.getString('vela.language.v1'), 'es');

    // Wrong password shows the localized AccountStore error.
    await tester.enterText(find.byKey(const Key('auth-email')), 'es-tester@example.com');
    await tester.enterText(find.byKey(const Key('auth-password')), 'wrongpass123');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.ensureVisible(find.byKey(const Key('auth-submit')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('auth-submit')));
    await _pumpUntil(tester, find.text('El correo o la contraseña son incorrectos.'), timeout: const Duration(seconds: 20));

    // Correct password signs in and restores the Spanish shell. Tap the field
    // first so the device reconnects text input after the failed submit.
    await tester.ensureVisible(find.byKey(const Key('auth-password')));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.byKey(const Key('auth-password')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.enterText(find.byKey(const Key('auth-password')), 'password123');
    await tester.pump(const Duration(milliseconds: 250));
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.ensureVisible(find.byKey(const Key('auth-submit')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('auth-submit')));
    await _pumpUntil(tester, find.text('Inicio'), timeout: const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('TV en vivo'), findsWidgets);
    expect(find.text('Biblioteca'), findsWidgets);
    expect(find.text('Ajustes'), findsWidgets);

    // Live TV empty state is Spanish too (reached with the 2 shortcut).
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await _pumpUntil(tester, find.text('Aún no hay fuentes en vivo'), timeout: const Duration(seconds: 10));
    expect(find.text('Añadir lista M3U'), findsOneWidget);
    expect(find.text('Añadir cuenta Xtream'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await _pumpUntil(tester, find.text('Tu estantería está vacía'), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));

    // Avatar → Perfiles; tiles and the new-profile / set-PIN dialogs are Spanish.
    await tester.tap(find.byKey(const Key('home-avatar')).first);
    await _pumpUntil(tester, find.text('Perfiles'), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Perfiles'), findsOneWidget);
    expect(find.text('Viendo ahora'), findsOneWidget);
    expect(find.textContaining('Cada perfil mantiene su propia biblioteca'), findsOneWidget);
    expect(find.text('Nuevo perfil'), findsOneWidget);
    await tester.tap(find.text('Nuevo perfil'));
    await _pumpUntil(tester, find.byKey(const Key('profile-name-input')), timeout: const Duration(seconds: 10));
    expect(find.text('Nombre del perfil'), findsOneWidget);
    expect(find.text('Guardar'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    // The dialog stays in the tree until its pop transition finishes.
    final cancelDeadline = DateTime.now().add(const Duration(seconds: 5));
    while (DateTime.now().isBefore(cancelDeadline) && find.byKey(const Key('profile-name-input')).evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(find.byKey(const Key('profile-name-input')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('pin-profile-${Profile.defaultId}')));
    await _pumpUntil(tester, find.text('Establecer PIN del perfil'), timeout: const Duration(seconds: 10));
    expect(find.textContaining('Se pedirá un PIN de 4 dígitos para abrir Main'), findsOneWidget);
    expect(find.text('Confirmar nuevo PIN'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    final pinCancelDeadline = DateTime.now().add(const Duration(seconds: 5));
    while (DateTime.now().isBefore(pinCancelDeadline) && find.text('Establecer PIN del perfil').evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(find.text('Establecer PIN del perfil'), findsNothing);

    // The back arrow tooltip is translated as well; returns to the Spanish Home.
    await tester.tap(find.byTooltip('Atrás'));
    await _pumpUntil(tester, find.text('Tu estantería está vacía'), timeout: const Duration(seconds: 10));
    expect(find.text('Tu estantería está vacía'), findsOneWidget);
    expect(find.text('Añadir una fuente'), findsOneWidget);
  });


  testWidgets('player: landscape-first + rotate, lighter auto-pick, source switcher, hidden edge gestures (HUD, double-tap seek, hold 2x)', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'player-sources@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.addons.v1', jsonEncode([
      {'url': addonBase, 'enabled': true},
    ]));

    Future<void> wakeControls() async {
      final btn = find.byKey(const Key('player-sources-button'));
      if (btn.hitTestable().evaluate().isEmpty) {
    
    final size = MediaQuery.sizeOf(tester.element(find.byType(PlayerScreen)));
        await tester.tapAt(Offset(size.width / 2, size.height * 0.45));
        await tester.pump(const Duration(milliseconds: 450));
      }
    }

    Future<void> waitOrientation(Orientation expected) async {
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 200));
        if (find.byType(PlayerScreen).evaluate().isEmpty) break;
        if (MediaQuery.orientationOf(tester.element(find.byType(PlayerScreen))) == expected) return;
      }
      throw TestFailure('Orientation did not become $expected');
    }

    // Opens the More sheet even when the controls have auto-hidden.
    Future<void> openMoreSheet() async {
      for (var attempt = 0; attempt < 12; attempt++) {
        if (find.byKey(const Key('more-playback-sheet')).evaluate().isNotEmpty) return;
        final btn = find.byKey(const Key('player-more-button'));
        if (btn.hitTestable().evaluate().isNotEmpty) {
          await tester.tap(btn);
          final end = DateTime.now().add(const Duration(milliseconds: 1200));
          while (DateTime.now().isBefore(end)) {
            await tester.pump(const Duration(milliseconds: 150));
            if (find.byKey(const Key('more-playback-sheet')).evaluate().isNotEmpty) return;
          }
        } else {
          final s = MediaQuery.sizeOf(tester.element(find.byType(PlayerScreen)));
          await tester.tapAt(Offset(s.width / 2, s.height * 0.45));
          final wakeEnd = DateTime.now().add(const Duration(milliseconds: 1000));
          while (DateTime.now().isBefore(wakeEnd) && btn.hitTestable().evaluate().isEmpty) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }
      }
      throw TestFailure('Could not open the More playback sheet');
    }

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));
    await _pumpUntil(tester, find.text('More info'), timeout: const Duration(seconds: 10));
    await tester.tap(find.text('More info'));
    await _tapPlay(tester);
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 700));

    // The player starts in landscape; the rotate button switches to portrait.
    await waitOrientation(Orientation.landscape);
    expect(MediaQuery.orientationOf(tester.element(find.byType(PlayerScreen))), Orientation.landscape);
    await wakeControls();
    await tester.tap(find.byKey(const Key('player-rotate-button')));
    await waitOrientation(Orientation.portrait);
    expect(MediaQuery.orientationOf(tester.element(find.byType(PlayerScreen))), Orientation.portrait);
    await tester.pump(const Duration(milliseconds: 500));

    // Lighter auto-pick: the 720p source plays instead of the heavier 1080p/4K ones.
    await _pumpUntil(tester, find.textContaining('720p'), timeout: const Duration(seconds: 10));
    expect(find.textContaining('720p'), findsWidgets);
    expect(find.textContaining('1080p'), findsNothing);
    final controller = tester.widget<VideoPlayer>(find.byType(VideoPlayer)).controller;
    expect(controller.value.isPlaying, isTrue);

    // Brightness/volume HUDs are hidden until an edge is dragged.
    expect(find.byKey(const Key('player-volume-hud')), findsNothing);
    expect(find.byKey(const Key('player-brightness-hud')), findsNothing);

    // Source switcher: lists every source ordered by quality with provider info.
    await wakeControls();
    await tester.tap(find.byKey(const Key('player-sources-button')));
    await _pumpUntil(tester, find.byKey(const Key('player-sources-sheet')), timeout: const Duration(seconds: 10));
    final sheet = find.byKey(const Key('player-sources-sheet'));
    expect(find.text('Sources'), findsWidgets);
    expect(find.descendant(of: sheet, matching: find.text('Vela Test Addon')), findsNWidgets(4));
    expect(find.descendant(of: sheet, matching: find.textContaining('4K')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.textContaining('1080p')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.textContaining('720p')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.byKey(const ValueKey('source-row-0'))), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.byKey(const ValueKey('source-row-3'))), findsOneWidget);

    // Switch to the 1080p source (row 2; row 1 is the current 720p source):
    // playback continues from the same position.
    final beforeSwitchMs = controller.value.position.inMilliseconds;
    await tester.tap(find.byKey(const ValueKey('source-row-2')));
    await _pumpUntil(tester, find.text('Playing from Vela Test Addon'), timeout: const Duration(seconds: 20));
    await _pumpUntil(tester, find.textContaining('1080p'), timeout: const Duration(seconds: 20));
    final switched = tester.widget<VideoPlayer>(find.byType(VideoPlayer)).controller;
    expect(switched.value.isInitialized, isTrue);
    expect(switched.value.position.inMilliseconds, greaterThanOrEqualTo(beforeSwitchMs - 1500));
    expect(find.byKey(const Key('player-sources-sheet')), findsNothing);
    await tester.pump(const Duration(milliseconds: 400));

    final size = MediaQuery.sizeOf(tester.element(find.byType(PlayerScreen)));

    // Double-tap a side; retries when the emulator is slow and one tap lands
    // as a single tap instead of a double tap.
    Future<void> doubleTapSide(Offset p, {required bool forward}) async {
      for (var attempt = 0; attempt < 4; attempt++) {
        final before = switched.value.position.inMilliseconds;
        await tester.tapAt(p);
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tapAt(p);
        await tester.pump(const Duration(milliseconds: 150));
        if (find.byKey(const Key('player-seek-feedback')).evaluate().isEmpty) {
          await tester.pump(const Duration(milliseconds: 500));
          continue;
        }
        expect(find.byKey(const Key('player-seek-feedback')), findsOneWidget);
        final deadline = DateTime.now().add(const Duration(milliseconds: 1500));
        while (DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 120));
          final delta = switched.value.position.inMilliseconds - before;
          if (forward ? delta > 7000 : delta < -7000) return;
        }
        // Near the end/start the seek clamps; accept that as moved.
        final durationMs = switched.value.duration.inMilliseconds;
        if ((forward && before > durationMs - 11000) || (!forward && before < 11000)) return;
      }
      throw TestFailure('Double-tap side seek did not move the position');
    }

    // Double-tap on the right side seeks forward 10 s; left side seeks back 10 s.
    await doubleTapSide(Offset(size.width - 40, size.height * 0.5), forward: true);
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.byKey(const Key('player-seek-feedback')), findsNothing);
    await doubleTapSide(Offset(40, size.height * 0.5), forward: false);
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.byKey(const Key('player-seek-feedback')), findsNothing);

    // Hold the screen: plays at 2x while held, then restores the chosen speed.
    final hold = await tester.startGesture(Offset(size.width / 2, size.height * 0.45));
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byKey(const Key('player-speed-boost-indicator')), findsOneWidget);
    expect(switched.value.playbackSpeed, closeTo(2.0, 0.05));
    await hold.up();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('player-speed-boost-indicator')), findsNothing);
    expect(switched.value.playbackSpeed, closeTo(1.0, 0.05));

    // Volume: dragging the right edge down shows the HUD and lowers volume;
    // dragging up restores it; the HUD hides again after the drag.
    await tester.dragFrom(Offset(size.width - 20, size.height * 0.45), Offset(0, size.height * 0.2));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byKey(const Key('player-volume-hud')), findsOneWidget);
    final lowered = tester.widget<VideoPlayer>(find.byType(VideoPlayer)).controller.value.volume;
    expect(lowered, lessThan(0.95));
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byKey(const Key('player-volume-hud')), findsNothing);
    await tester.dragFrom(Offset(size.width - 20, size.height * 0.55), Offset(0, -size.height * 0.4));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.widget<VideoPlayer>(find.byType(VideoPlayer)).controller.value.volume, closeTo(1.0, 0.02));
    await tester.pump(const Duration(milliseconds: 1000));

    // Brightness: dragging the left edge down dims the video and shows the HUD;
    // dragging up restores full brightness.
    expect(find.byKey(const Key('player-brightness-overlay')), findsNothing);
    await tester.dragFrom(Offset(20, size.height * 0.45), Offset(0, size.height * 0.18));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byKey(const Key('player-brightness-hud')), findsOneWidget);
    expect(find.byKey(const Key('player-brightness-overlay')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byKey(const Key('player-brightness-hud')), findsNothing);
    await tester.dragFrom(Offset(20, size.height * 0.6), Offset(0, -size.height * 0.5));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('player-brightness-overlay')), findsNothing);
    await tester.pump(const Duration(milliseconds: 1000));

    // Video size: default Fit keeps the 16:9 picture inside the portrait
    // player; the other modes resize it. The top-bar button opens the sheet.
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    expect(state.settings.videoFit, 'fit');
    final fitSize = tester.getSize(find.byKey(const Key('player-video-picture')));
    expect(fitSize.width / fitSize.height, closeTo(16 / 9, 0.03));
    expect(fitSize.height, lessThan(size.height * 0.6));

    await wakeControls();
    await tester.tap(find.byKey(const Key('player-size-button')));
    await _pumpUntil(tester, find.byKey(const ValueKey('video-fit-fill')), timeout: const Duration(seconds: 10));
    expect(find.text('Video size'), findsWidgets);
    expect(find.text('Fit screen'), findsOneWidget);
    expect(find.text('Fill screen'), findsOneWidget);
    expect(find.text('Stretch'), findsOneWidget);
    expect(find.text('4:3'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('video-fit-fill')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(state.settings.videoFit, 'fill');
    // Fill covers the whole portrait player area and crops the sides.
    final fillSize = tester.getSize(find.byKey(const Key('player-video-picture')));
    expect(fillSize.width, closeTo(size.width, 1.5));
    expect(fillSize.height, greaterThan(fitSize.height + 80));
    expect(fillSize.width / fillSize.height, lessThan(16 / 9));
    expect(find.text('Video size: Fill screen'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2400));

    // 4:3 forces a classic TV shape (taller than the 16:9 fit).
    await wakeControls();
    await tester.tap(find.byKey(const Key('player-size-button')));
    await _pumpUntil(tester, find.byKey(const ValueKey('video-fit-ratio4x3')), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(const ValueKey('video-fit-ratio4x3')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(state.settings.videoFit, 'ratio4x3');
    final r43 = tester.getSize(find.byKey(const Key('player-video-picture')));
    expect(r43.width / r43.height, closeTo(4 / 3, 0.03));
    expect(r43.height, greaterThan(fitSize.height + 30));
    await tester.pump(const Duration(milliseconds: 2400));

    // Stretch fills the same area as Fill (ignoring the stream's shape).
    await wakeControls();
    await tester.tap(find.byKey(const Key('player-size-button')));
    await _pumpUntil(tester, find.byKey(const ValueKey('video-fit-stretch')), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(const ValueKey('video-fit-stretch')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(state.settings.videoFit, 'stretch');
    final stretchSize = tester.getSize(find.byKey(const Key('player-video-picture')));
    expect(stretchSize.width, closeTo(fillSize.width, 1.5));
    expect(stretchSize.height, closeTo(fillSize.height, 1.5));
    await tester.pump(const Duration(milliseconds: 2400));

    // 100%: one video pixel per physical screen pixel.
    await wakeControls();
    await tester.tap(find.byKey(const Key('player-size-button')));
    await _pumpUntil(tester, find.byKey(const ValueKey('video-fit-original')), timeout: const Duration(seconds: 10));
    await tester.ensureVisible(find.byKey(const ValueKey('video-fit-original')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('video-fit-original')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(state.settings.videoFit, 'original');
    final dpr = MediaQuery.devicePixelRatioOf(tester.element(find.byType(PlayerScreen)));
    final nativeSize = tester.getSize(find.byKey(const Key('player-video-picture')));
    expect(nativeSize.width, closeTo(switched.value.size.width / dpr, 1.5));
    expect(nativeSize.height, closeTo(switched.value.size.height / dpr, 1.5));
    await tester.pump(const Duration(milliseconds: 2400));

    // The More sheet exposes the same picker (row shows the current mode) and
    // switching back to Fit restores the letterboxed picture.
    await openMoreSheet();
    await _pumpUntil(tester, find.byKey(const Key('more-size-row')), timeout: const Duration(seconds: 10));
    await tester.ensureVisible(find.byKey(const Key('more-size-row')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.descendant(of: find.byKey(const Key('more-size-row')), matching: find.text('100%')), findsOneWidget);
    await tester.tap(find.byKey(const Key('more-size-row')));
    await _pumpUntil(tester, find.byKey(const ValueKey('video-fit-fit')), timeout: const Duration(seconds: 10));
    await tester.tap(find.byKey(const ValueKey('video-fit-fit')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(state.settings.videoFit, 'fit');
    final backToFit = tester.getSize(find.byKey(const Key('player-video-picture')));
    expect(backToFit.width / backToFit.height, closeTo(16 / 9, 0.03));
    expect(backToFit.height, closeTo(fitSize.height, 1.5));
    await tester.pump(const Duration(milliseconds: 2400));

    // Rotate back to landscape, then back to portrait before leaving so the
    // next flows start from a portrait device.
    await wakeControls();
    await tester.tap(find.byKey(const Key('player-rotate-button')));
    await waitOrientation(Orientation.landscape);
    await tester.pump(const Duration(milliseconds: 500));
    await wakeControls();
    await tester.tap(find.byKey(const Key('player-rotate-button')));
    await waitOrientation(Orientation.portrait);
    await tester.pump(const Duration(milliseconds: 500));
    await wakeControls();
    await tester.tap(find.byKey(const Key('player-back')));
    await _pumpUntil(tester, find.text('Play'), timeout: const Duration(seconds: 10));
  });

  testWidgets('player: preferred audio language auto-selects the Spanish track', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'player-audio-lang@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.addons.v1', jsonEncode([
      {'url': addonBase, 'enabled': true},
    ]));

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));
    await _pumpUntil(tester, find.text('Twin Voices'), timeout: const Duration(seconds: 15));
    final state = Provider.of<AppState>(tester.element(find.byType(Navigator).first), listen: false);
    await state.setAudioLanguage('es');
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Twin Voices').first);
    await _tapPlay(tester);
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    // Wait for the player to settle in landscape.
    final orientDeadline = DateTime.now().add(const Duration(seconds: 8));
    while (DateTime.now().isBefore(orientDeadline)) {
      await tester.pump(const Duration(milliseconds: 200));
      if (find.byType(PlayerScreen).evaluate().isNotEmpty &&
          MediaQuery.orientationOf(tester.element(find.byType(PlayerScreen))) == Orientation.landscape) {
        break;
      }
    }
    await tester.pump(const Duration(milliseconds: 400));
    // The player lists the stream's audio tracks and picks Spanish automatically.
    await _pumpUntil(tester, find.text('Audio: Spanish'), timeout: const Duration(seconds: 20));
    expect(find.text('Audio: Spanish'), findsOneWidget);
    expect(tester.widget<VideoPlayer>(find.byType(VideoPlayer)).controller.value.isPlaying, isTrue);

    // The More sheet shows the auto-selected track as the audio summary.
    // Controls may have auto-hidden (a single tap wakes them after the
    // double-tap window), so wake them first, then tap the visible button.
    for (var attempt = 0; attempt < 12 && find.byKey(const Key('more-playback-sheet')).evaluate().isEmpty; attempt++) {
      final btn = find.byKey(const Key('player-more-button'));
      if (btn.hitTestable().evaluate().isNotEmpty) {
        await tester.tap(btn);
        final end = DateTime.now().add(const Duration(milliseconds: 1500));
        while (DateTime.now().isBefore(end) && find.byKey(const Key('more-playback-sheet')).evaluate().isEmpty) {
          await tester.pump(const Duration(milliseconds: 150));
        }
      } else {
        final size = MediaQuery.sizeOf(tester.element(find.byType(PlayerScreen)));
        await tester.tapAt(Offset(size.width / 2, size.height * 0.45));
        final wakeEnd = DateTime.now().add(const Duration(milliseconds: 1400));
        while (DateTime.now().isBefore(wakeEnd) && btn.hitTestable().evaluate().isEmpty) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }
    }
    await _pumpUntil(tester, find.byKey(const Key('more-playback-sheet')), timeout: const Duration(seconds: 10));
    expect(find.text('Change source'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('more-audio-row')), matching: find.text('Spanish')), findsOneWidget);

    // The Audio track sheet lists language chips; picking English switches the
    // track on this source (manual audio language change).
    await tester.ensureVisible(find.byKey(const Key('more-audio-row')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('more-audio-row')));
    await _pumpUntil(tester, find.byKey(const Key('audio-tracks-sheet')), timeout: const Duration(seconds: 10));
    await _pumpUntil(tester, find.text('Spanish'), timeout: const Duration(seconds: 15));
    expect(find.byKey(const ValueKey('audio-language-pick-es')), findsOneWidget);
    expect(find.byKey(const ValueKey('audio-language-pick-en')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('audio-language-pick-en')));
    await _pumpUntil(tester, find.text('Audio track: English'), timeout: const Duration(seconds: 10));
    final sheetCloseDeadline = DateTime.now().add(const Duration(seconds: 5));
    while (DateTime.now().isBefore(sheetCloseDeadline) && find.byKey(const Key('audio-tracks-sheet')).evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(find.byKey(const Key('audio-tracks-sheet')), findsNothing);
    await state.setAudioLanguage('any');
  });

  testWidgets('playback extras: multi-audio picker, external handoff & PiP', (tester) async {
    const addonBase = String.fromEnvironment('VELA_TEST_ADDON', defaultValue: 'http://127.0.0.1:8899');
    // Tapping the More button while controls are hidden falls through to the
    // tap layer (which wakes them), so retry until the sheet opens.
    Future<void> openMore() async {
      for (var attempt = 0; attempt < 12; attempt++) {
        if (find.byKey(const Key('more-playback-sheet')).evaluate().isNotEmpty) return;
        final btn = find.byKey(const Key('player-more-button'));
        if (btn.hitTestable().evaluate().isNotEmpty) {
          await tester.tap(btn);
          final end = DateTime.now().add(const Duration(milliseconds: 1200));
          while (DateTime.now().isBefore(end)) {
            await tester.pump(const Duration(milliseconds: 150));
            if (find.byKey(const Key('more-playback-sheet')).evaluate().isNotEmpty) return;
          }
        } else {
          // Controls are hidden: a single tap on the video wakes them (after the
          // double-tap window). Wait until the button is actually hit-testable.
          final size = MediaQuery.sizeOf(tester.element(find.byType(PlayerScreen)));
          await tester.tapAt(Offset(size.width / 2, size.height * 0.45));
          final wakeEnd = DateTime.now().add(const Duration(milliseconds: 1000));
          while (DateTime.now().isBefore(wakeEnd) && btn.hitTestable().evaluate().isEmpty) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }
      }
      throw TestFailure('Could not open the More playback sheet');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await const FlutterSecureStorage().deleteAll();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'extras-tester@example.com', name: 'Avery', password: 'password123');
    await prefs.setBool('vela.onboarded.v1', true);
    await prefs.setString('vela.addons.v1', jsonEncode([
      {'url': addonBase, 'enabled': true},
    ]));

    await _launchApp(tester);
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 25));
    await _pumpUntil(tester, find.text('Twin Voices'), timeout: const Duration(seconds: 15));

    // The multi-audio test film plays from the addon catalog.
    await tester.tap(find.text('Twin Voices').first);
    await _tapPlay(tester);
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 700));
    final player = tester.widget<VideoPlayer>(find.byType(VideoPlayer));
    expect(player.controller.value.isInitialized, isTrue);

    // More sheet: audio track, external handoff (enabled for network streams),
    // and Picture-in-Picture only on Android.
    await openMore();
    await _pumpUntil(tester, find.byKey(const Key('more-playback-sheet')), timeout: const Duration(seconds: 10));
    expect(find.text('Audio track'), findsOneWidget);
    expect(find.text('Play in another app'), findsOneWidget);
    expect(find.text('Hand this stream to an external player'), findsOneWidget);
    if (Platform.isAndroid) {
      expect(find.byKey(const Key('more-pip-row')), findsOneWidget);
    } else {
      expect(find.byKey(const Key('more-pip-row')), findsNothing);
    }

    // Audio track picker lists both languages of the stream; English is selected first.
    await tester.ensureVisible(find.byKey(const Key('more-audio-row')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('more-audio-row')));
    await _pumpUntil(tester, find.byKey(const Key('audio-tracks-sheet')), timeout: const Duration(seconds: 10));
    await _pumpUntil(tester, find.text('Spanish'), timeout: const Duration(seconds: 15));
    expect(find.text('English'), findsWidgets);
    expect(find.byKey(const ValueKey('audio-track-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('audio-track-1')), findsOneWidget);
    final englishCheckedFirst = find.descendant(of: find.byKey(const ValueKey('audio-track-0')), matching: find.byIcon(Icons.check_circle_rounded)).evaluate().isNotEmpty;
    final spanishCheckedFirst = find.descendant(of: find.byKey(const ValueKey('audio-track-1')), matching: find.byIcon(Icons.check_circle_rounded)).evaluate().isNotEmpty;
    expect(englishCheckedFirst || spanishCheckedFirst, isTrue);

    // Switch to Spanish → sheet closes with confirmation snack.
    await tester.tap(find.byKey(const ValueKey('audio-track-1')));
    await _pumpUntil(tester, find.text('Audio track: Spanish'), timeout: const Duration(seconds: 10));
    // The sheet pop animation may still be running when the snack appears.
    final sheetCloseDeadline = DateTime.now().add(const Duration(seconds: 5));
    while (DateTime.now().isBefore(sheetCloseDeadline) && find.byKey(const Key('audio-tracks-sheet')).evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(find.byKey(const Key('audio-tracks-sheet')), findsNothing);

    // Let the snack bar expire, then reopen the More sheet (openMore wakes the
    // controls if they auto-hid in the meantime).
    await tester.pump(const Duration(seconds: 5));
    await openMore();
    await _pumpUntil(tester, find.byKey(const Key('more-playback-sheet')), timeout: const Duration(seconds: 10));
    expect(find.text('Spanish'), findsOneWidget); // audio row now summarizes the picked track

    // Reopen the picker: the platform reports the Spanish track as selected.
    await tester.tap(find.byKey(const Key('more-audio-row')));
    await _pumpUntil(tester, find.byKey(const Key('audio-tracks-sheet')), timeout: const Duration(seconds: 10));
    await _pumpUntil(tester, find.text('Spanish'), timeout: const Duration(seconds: 15));
    var spanishChecked = false;
    final checkDeadline = DateTime.now().add(const Duration(seconds: 8));
    while (DateTime.now().isBefore(checkDeadline)) {
      await tester.pump(const Duration(milliseconds: 250));
      spanishChecked = find.descendant(of: find.byKey(const ValueKey('audio-track-1')), matching: find.byIcon(Icons.check_circle_rounded)).evaluate().isNotEmpty;
      if (spanishChecked) break;
    }
    expect(spanishChecked, isTrue, reason: 'reopened picker should show Spanish selected');
    // Dismiss the sheet by tapping the barrier above it.
    await tester.tapAt(const Offset(200, 40));
    await tester.pump(const Duration(milliseconds: 500));

    // Leave the player (auto-hiding controls make the back arrow timing-dependent,
    // so pop the route directly) and leave the detail page.
    final rootNav = tester.state<NavigatorState>(find.byType(Navigator).first);
    rootNav.pop();
    await tester.pump(const Duration(milliseconds: 500));
    await _pumpUntil(tester, find.text('Play'), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('Back'));
    await _pumpUntil(tester, find.text('Vela Test Films'), timeout: const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 400));

    // External handoff: inject a launcher that records the URI handed off.
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    Uri? handedOff;
    final candidate = StreamCandidate(
      addonName: 'Vela Test',
      addonUrl: addonBase,
      url: '$addonBase/media/vela-multi-audio.mp4',
      name: 'Vela Test Multi-audio',
      title: 'Vela Multi-Audio Test 720p',
      score: 1,
      playable: true,
    );
    unawaited(nav.push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        item: const MediaItem(id: 'vela-multi', type: 'movie', name: 'Twin Voices'),
        type: 'movie',
        streamId: 'vela-multi',
        displayTitle: 'Twin Voices',
        preCandidates: [candidate],
        externalLauncher: (uri) async {
          handedOff = uri;
          return true;
        },
      ),
    )));
    await _pumpUntil(tester, find.byType(VideoPlayer), timeout: const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 600));
    await openMore();
    await _pumpUntil(tester, find.byKey(const Key('more-playback-sheet')), timeout: const Duration(seconds: 10));
    // Landscape sheets are scrollable; make sure the row is fully on screen.
    await tester.ensureVisible(find.byKey(const Key('more-external-row')));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.byKey(const Key('more-external-row')));
    final handoffDeadline = DateTime.now().add(const Duration(seconds: 8));
    while (DateTime.now().isBefore(handoffDeadline) && handedOff == null) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(handedOff.toString(), '$addonBase/media/vela-multi-audio.mp4');
    final handoffPlayer = tester.widget<VideoPlayer>(find.byType(VideoPlayer));
    expect(handoffPlayer.controller.value.isPlaying, isFalse); // paused before handing off

    if (Platform.isAndroid) {
      // Picture-in-Picture: enter from the More sheet; the native check confirms
      // the activity is in PiP and the Flutter controls hide themselves.
      // Playback was paused for the handoff, so the controls are still shown.
      await tester.pump(const Duration(seconds: 1));
      await openMore();
      await _pumpUntil(tester, find.byKey(const Key('more-playback-sheet')), timeout: const Duration(seconds: 10));
      expect(find.byKey(const Key('more-pip-row')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('more-pip-row')));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byKey(const Key('more-pip-row')));
      const pipChannel = MethodChannel('app.vela.vela/pip');
      var nativeInPip = false;
      final pipDeadline = DateTime.now().add(const Duration(seconds: 10));
      while (DateTime.now().isBefore(pipDeadline)) {
        await tester.pump(const Duration(milliseconds: 250));
        try {
          nativeInPip = await pipChannel.invokeMethod<bool>('isInPip') ?? false;
        } catch (_) {
          nativeInPip = false;
        }
        if (nativeInPip) break;
      }
      expect(nativeInPip, isTrue, reason: 'MainActivity should be in Picture-in-Picture mode');
      // The native -> Dart pipChanged callback hides the Flutter controls (may
      // take a while on a busy emulator while Android animates the PiP window).
      final hideDeadline = DateTime.now().add(const Duration(seconds: 25));
      while (DateTime.now().isBefore(hideDeadline) && find.byKey(const Key('player-back')).evaluate().isNotEmpty) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byKey(const Key('player-back')), findsNothing);
      expect(find.byType(VideoPlayer), findsOneWidget);
    }
  });


}

class _TestBiometricAuthenticator implements BiometricAuthenticator {
  BiometricAvailability avail = const BiometricAvailability(available: true, label: 'Fingerprint');
  BiometricOutcome outcome = BiometricOutcome.success;
  int calls = 0;
  final List<String> reasons = [];

  @override
  Future<BiometricAvailability> availability() async => avail;

  @override
  Future<BiometricOutcome> authenticate({required String reason}) async {
    calls++;
    reasons.add(reason);
    return outcome;
  }
}
