import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('IntroMarker validates ranges and round-trips through JSON', () {
    const marker = IntroMarker(startMs: 5000, endMs: 25000);
    expect(marker.isValid, isTrue);
    final parsed = IntroMarker.fromJson(marker.toJson());
    expect(parsed.startMs, 5000);
    expect(parsed.endMs, 25000);
    expect(const IntroMarker(startMs: 5000, endMs: 5000).isValid, isFalse);
    expect(const IntroMarker(startMs: 6000, endMs: 5000).isValid, isFalse);
    expect(const IntroMarker(startMs: -1, endMs: 5000).isValid, isFalse);
    expect(IntroMarker.fromJson(const {}).isValid, isFalse);
  });

  test('autoSkipIntro defaults off and round-trips on', () {
    expect(const AppSettings().autoSkipIntro, isFalse);
    expect(const AppSettings().toJson()['autoSkipIntro'], isFalse);
    final on = AppSettings.fromJson(const AppSettings(autoSkipIntro: true).toJson());
    expect(on.autoSkipIntro, isTrue);
    expect(AppSettings.fromJson(const {}).autoSkipIntro, isFalse);
  });

  test('AppState saves, persists and clears per-series intro markers', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'intro@example.com', name: 'Owner', password: 'password123');
    final state = AppState(Storage(prefs), accounts);
    await state.init();

    expect(state.introMarkerFor('series:vela-show'), isNull);
    // Invalid markers are ignored.
    await state.saveIntroMarker('series:vela-show', const IntroMarker(startMs: 5000, endMs: 2000));
    await state.saveIntroMarker('', const IntroMarker(startMs: 1000, endMs: 5000));
    expect(state.introMarkerFor('series:vela-show'), isNull);

    await state.saveIntroMarker('series:vela-show', const IntroMarker(startMs: 5000, endMs: 25000));
    expect(state.introMarkerFor('series:vela-show')?.endMs, 25000);
    expect(prefs.getString('vela.intro.markers.v1'), contains('25000'));

    final reopened = AppState(Storage(await SharedPreferences.getInstance()), accounts);
    await reopened.init();
    expect(reopened.introMarkerFor('series:vela-show')?.startMs, 5000);
    expect(reopened.introMarkerFor('series:other'), isNull);

    await reopened.clearIntroMarker('series:vela-show');
    expect(reopened.introMarkerFor('series:vela-show'), isNull);

    await reopened.setAutoSkipIntro(true);
    expect(reopened.settings.autoSkipIntro, isTrue);
    await reopened.setAutoSkipIntro(false);
    expect(reopened.settings.autoSkipIntro, isFalse);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    state.dispose();
    reopened.dispose();
  });
}
