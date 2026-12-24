import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';
import 'package:vela/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    VelaColors.applyTheme('dark');
    VelaColors.applyAccent('ember');
  });

  test('AppSettings theme defaults to dark, round-trips and rejects unknown values', () {
    expect(const AppSettings().theme, 'dark');
    expect(AppSettings.fromJson(const AppSettings(theme: 'amoled').toJson()).theme, 'amoled');
    expect(AppSettings.fromJson(const AppSettings(theme: 'light').toJson()).theme, 'light');
    expect(AppSettings.fromJson({'theme': 'neon'}).theme, 'dark');
    expect(AppSettings.fromJson({'theme': 42}).theme, 'dark');
    expect(const AppSettings().copyWith(theme: 'light').theme, 'light');
    expect(const AppSettings(theme: 'light').copyWith(accent: 'ocean').theme, 'light');
    // Legacy JSON without a theme key falls back to dark.
    expect(AppSettings.fromJson({'accent': 'ocean'}).theme, 'dark');
  });

  test('palettes and theme data switch between dark, AMOLED and light', () {
    VelaColors.applyTheme('dark');
    expect(VelaColors.isLight, isFalse);
    expect(VelaColors.isAmoled, isFalse);
    expect(VelaColors.bg, const Color(0xFF0A0B10));
    expect(buildVelaTheme().brightness, Brightness.dark);
    expect(buildVelaTheme().scaffoldBackgroundColor, const Color(0xFF0A0B10));
    expect(VelaColors.tint(0.1), Colors.white.withValues(alpha: 0.1));

    VelaColors.applyTheme('amoled');
    expect(VelaColors.isAmoled, isTrue);
    expect(VelaColors.isLight, isFalse);
    expect(VelaColors.bg, const Color(0xFF000000));
    expect(VelaColors.surface, const Color(0xFF0B0B0F));
    expect(buildVelaTheme().brightness, Brightness.dark);
    expect(buildVelaTheme().scaffoldBackgroundColor, Colors.black);

    VelaColors.applyTheme('light');
    expect(VelaColors.isLight, isTrue);
    expect(VelaColors.bg, const Color(0xFFF5F2ED));
    expect(VelaColors.text, const Color(0xFF1A1B22));
    expect(VelaColors.tint(0.1), Colors.black.withValues(alpha: 0.135));
    final theme = buildVelaTheme();
    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, const Color(0xFFF5F2ED));
    expect(theme.colorScheme.onSurface, const Color(0xFF1A1B22));
    expect(theme.colorScheme.primary, const Color(0xFFFF6B3D));

    // Unknown ids fall back to dark; accent text adapts in light mode.
    VelaColors.applyTheme('bogus');
    expect(VelaColors.mode, VelaThemeMode.dark);
    VelaColors.applyTheme('light');
    VelaColors.applyAccent('ocean');
    expect(VelaColors.accent2, isNot(const Color(0xFF79C6FF)));
    expect(VelaColors.accentText, Color.lerp(const Color(0xFF3BA7FF), Colors.black, 0.22));
    expect(VelaColors.danger, const Color(0xFFC0392B));
    VelaColors.applyTheme('dark');
    expect(VelaColors.accent2, const Color(0xFF79C6FF));
    expect(VelaColors.danger, const Color(0xFFFF6B6B));
  });

  test('AppState.setTheme persists, validates and restores the palette on relaunch', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts);
    await state.init();
    await state.createAccount(email: 'theme@example.com', name: 'Avery', password: 'password123');
    expect(state.settings.theme, 'dark');
    expect(VelaColors.mode, VelaThemeMode.dark);

    await state.setTheme('amoled');
    expect(state.settings.theme, 'amoled');
    expect(VelaColors.mode, VelaThemeMode.amoled);
    expect(Storage(prefs).loadSettings().theme, 'amoled');

    // Invalid ids fall back to dark rather than persisting garbage.
    await state.setTheme('ultraviolet');
    expect(state.settings.theme, 'dark');
    expect(VelaColors.mode, VelaThemeMode.dark);

    await state.setTheme('light');
    final reopened = AppState(Storage(await SharedPreferences.getInstance()), accounts);
    await reopened.init();
    expect(reopened.settings.theme, 'light');
    expect(VelaColors.mode, VelaThemeMode.light);

    // A fresh process starts from the default palette; init applies the saved one.
    VelaColors.applyTheme('dark');
    final again = AppState(Storage(await SharedPreferences.getInstance()), accounts);
    await again.init();
    expect(VelaColors.mode, VelaThemeMode.light);
  });
}
