import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/subtitle_style.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SubtitleStyle defaults: medium size, medium background, white text', () {
    const style = SubtitleStyle();
    expect(style.size, SubtitleSize.medium);
    expect(style.background, SubtitleBackground.medium);
    expect(style.color, SubtitleColor.white);
    expect(style.fontScale, 1.0);
    expect(style.fontSize(), 18);
    expect(style.backgroundOpacity, 0.62);
    expect(style.textColor, const Color(0xFFFFFFFF));
    expect(style.needsShadow, isFalse);
  });

  test('enums parse ids and fall back to defaults on unknown values', () {
    expect(SubtitleSize.fromId('xlarge'), SubtitleSize.xlarge);
    expect(SubtitleSize.fromId('tiny'), SubtitleSize.medium);
    expect(SubtitleSize.fromId(null), SubtitleSize.medium);
    expect(SubtitleBackground.fromId('off'), SubtitleBackground.off);
    expect(SubtitleBackground.fromId('bogus'), SubtitleBackground.medium);
    expect(SubtitleColor.fromId('yellow'), SubtitleColor.yellow);
    expect(SubtitleColor.fromId('purple'), SubtitleColor.white);
    expect(SubtitleSize.ids, ['small', 'medium', 'large', 'xlarge']);
    expect(SubtitleBackground.ids, ['off', 'low', 'medium', 'high']);
    expect(SubtitleColor.ids, ['white', 'yellow', 'green']);
  });

  test('sizes, backgrounds, colors and settings resolution produce concrete values', () {
    expect(const SubtitleStyle(size: SubtitleSize.small).fontSize(), closeTo(14.4, 0.001));
    expect(const SubtitleStyle(size: SubtitleSize.large).fontSize(), closeTo(22.5, 0.001));
    expect(const SubtitleStyle(size: SubtitleSize.xlarge).fontSize(), 27);
    expect(const SubtitleStyle(size: SubtitleSize.xlarge).padH(), 18);
    expect(const SubtitleStyle(size: SubtitleSize.small).padV(), closeTo(4.8, 0.001));
    expect(const SubtitleStyle(background: SubtitleBackground.off).backgroundOpacity, 0.0);
    expect(const SubtitleStyle(background: SubtitleBackground.off).needsShadow, isTrue);
    expect(const SubtitleStyle(background: SubtitleBackground.low).needsShadow, isTrue);
    expect(const SubtitleStyle(background: SubtitleBackground.medium).needsShadow, isFalse);
    expect(const SubtitleStyle(background: SubtitleBackground.high).backgroundOpacity, 0.85);
    expect(const SubtitleStyle(color: SubtitleColor.yellow).textColor, const Color(0xFFFFE082));
    expect(const SubtitleStyle(color: SubtitleColor.green).textColor, const Color(0xFFB9F6CA));

    final resolved = SubtitleStyle.fromSettings(const AppSettings(subtitleSize: 'xlarge', subtitleBackground: 'off', subtitleColor: 'yellow'));
    expect(resolved.size, SubtitleSize.xlarge);
    expect(resolved.background, SubtitleBackground.off);
    expect(resolved.color, SubtitleColor.yellow);
    expect(resolved.copyWith(size: SubtitleSize.large).size, SubtitleSize.large);
    expect(resolved.copyWith(size: SubtitleSize.large).background, SubtitleBackground.off);
  });

  test('AppSettings subtitle fields default, round-trip and reject invalid values', () {
    const defaults = AppSettings();
    expect(defaults.subtitleSize, 'medium');
    expect(defaults.subtitleBackground, 'medium');
    expect(defaults.subtitleColor, 'white');

    const custom = AppSettings(subtitleSize: 'xlarge', subtitleBackground: 'high', subtitleColor: 'yellow');
    final decoded = AppSettings.fromJson(custom.toJson());
    expect(decoded.subtitleSize, 'xlarge');
    expect(decoded.subtitleBackground, 'high');
    expect(decoded.subtitleColor, 'yellow');

    // Legacy JSON without subtitle keys keeps the defaults.
    final legacy = AppSettings.fromJson({'accent': 'ocean'});
    expect(legacy.subtitleSize, 'medium');
    expect(legacy.subtitleBackground, 'medium');
    expect(legacy.subtitleColor, 'white');

    final invalid = AppSettings.fromJson({'subtitleSize': 'huge', 'subtitleBackground': 7, 'subtitleColor': 'pink'});
    expect(invalid.subtitleSize, 'medium');
    expect(invalid.subtitleBackground, 'medium');
    expect(invalid.subtitleColor, 'white');

    expect(defaults.copyWith(subtitleSize: 'small').subtitleSize, 'small');
    expect(defaults.copyWith(subtitleSize: 'small').subtitleBackground, 'medium');
  });

  test('AppState subtitle setters persist, validate and restore', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts);
    await state.init();
    await state.createAccount(email: 'subs@example.com', name: 'Avery', password: 'password123');
    expect(state.settings.subtitleSize, 'medium');
    expect(state.settings.subtitleBackground, 'medium');
    expect(state.settings.subtitleColor, 'white');

    await state.setSubtitleSize('xlarge');
    await state.setSubtitleBackground('off');
    await state.setSubtitleColor('yellow');
    expect(state.settings.subtitleSize, 'xlarge');
    expect(state.settings.subtitleBackground, 'off');
    expect(state.settings.subtitleColor, 'yellow');
    final stored = Storage(prefs).loadSettings();
    expect(stored.subtitleSize, 'xlarge');
    expect(stored.subtitleBackground, 'off');
    expect(stored.subtitleColor, 'yellow');

    // Invalid ids fall back to the defaults instead of persisting garbage.
    await state.setSubtitleSize('gigantic');
    await state.setSubtitleBackground('opaque');
    await state.setSubtitleColor('ultraviolet');
    expect(state.settings.subtitleSize, 'medium');
    expect(state.settings.subtitleBackground, 'medium');
    expect(state.settings.subtitleColor, 'white');

    await state.setSubtitleSize('large');
    final reopened = AppState(Storage(await SharedPreferences.getInstance()), accounts);
    await reopened.init();
    expect(reopened.settings.subtitleSize, 'large');
    reopened.dispose();
    state.dispose();
  });
}
