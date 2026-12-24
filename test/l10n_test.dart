import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/biometric_auth.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/l10n/l10n.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';

Map<String, String> _arb(String path) {
  final raw = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final e in raw.entries)
      if (!e.key.startsWith('@') && e.value is String) e.key: e.value as String,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('English and Spanish ARB files have the same keys, no empty values and matching placeholders', () {
    final en = _arb('lib/l10n/app_en.arb');
    final es = _arb('lib/l10n/app_es.arb');
    expect(en, isNotEmpty);
    expect(es.keys.toSet(), en.keys.toSet());
    for (final key in en.keys) {
      expect(en[key], isNotEmpty, reason: 'en $key');
      expect(es[key], isNotEmpty, reason: 'es $key');
      final placeholders = RegExp(r'\{(\w+)\}').allMatches(en[key]!).map((m) => m.group(1)).toSet();
      for (final ph in placeholders) {
        expect(es[key]!, contains('{$ph}'), reason: 'es $key keeps placeholder $ph');
      }
    }
    // Core surfaces are covered.
    for (final key in ['navHome', 'navLiveTv', 'navLibrary', 'navSettings', 'settingsTitle', 'settingsLanguage', 'lockTitle', 'lockBiometric', 'bioFailed', 'languageSheetTitle']) {
      expect(en.containsKey(key), isTrue, reason: key);
    }
  });

  test('generated AppL10n exposes English and Spanish strings', () {
    expect(AppL10n.supportedLocales.map((l) => l.languageCode).toList(), ['en', 'es']);
    final en = lookupAppL10n(const Locale('en'));
    final es = lookupAppL10n(const Locale('es'));
    expect(en.navHome, 'Home');
    expect(en.navSettings, 'Settings');
    expect(en.lockTitle, 'This profile is locked');
    expect(en.lockPrompt('Avery'), 'Enter the 4-digit PIN to watch as Avery.');
    expect(en.lockCooldown(30), 'Too many attempts. Try again in 30s.');

    expect(es.navHome, 'Inicio');
    expect(es.navLiveTv, 'TV en vivo');
    expect(es.navLibrary, 'Biblioteca');
    expect(es.navSettings, 'Ajustes');
    expect(es.settingsTitle, 'Ajustes');
    expect(es.sectionAccount, 'Cuenta');
    expect(es.sectionCustomization, 'Personalización');
    expect(es.sectionPlayback, 'Reproducción');
    expect(es.settingsLanguage, 'Idioma');
    expect(es.languageSystem, 'Predeterminado del sistema');
    expect(es.lockPrompt('Avery'), 'Introduce el PIN de 4 dígitos para ver contenido como Avery.');
    expect(es.lockCooldown(12), contains('12'));
    expect(es.lockUnlock, 'Desbloquear');
    expect(es.lockBiometric, 'Desbloquear con biometría');
    expect(es.lockNotYou, contains('Cierra sesión'));
    // Language names stay in their own language in both locales.
    expect(es.languageEnglish, 'English');
    expect(en.languageSpanish, 'Español');
  });

  test('biometric fallback messages are localized and keep the PIN hint', () {
    final en = lookupAppL10n(const Locale('en'));
    final es = lookupAppL10n(const Locale('es'));
    expect(biometricOutcomeText(en, BiometricOutcome.success), isEmpty);
    expect(biometricOutcomeText(en, BiometricOutcome.failed), 'Biometric unlock failed. Use your PIN instead.');
    expect(biometricOutcomeText(es, BiometricOutcome.failed), contains('PIN'));
    expect(biometricOutcomeText(es, BiometricOutcome.cancelled), contains('cancelado'));
    expect(biometricOutcomeText(es, BiometricOutcome.lockedOut), contains('bloqueada'));
    for (final outcome in [BiometricOutcome.failed, BiometricOutcome.cancelled, BiometricOutcome.lockedOut, BiometricOutcome.unavailable, BiometricOutcome.error]) {
      expect(biometricOutcomeText(en, outcome), contains('PIN'));
      expect(biometricOutcomeText(es, outcome), contains('PIN'));
    }
  });

  test('AppSettings language defaults to system, round-trips and rejects invalid values', () {
    expect(const AppSettings().language, 'system');
    expect(const AppSettings(language: 'es').toJson()['language'], 'es');
    expect(AppSettings.fromJson(const AppSettings(language: 'es').toJson()).language, 'es');
    expect(AppSettings.fromJson(const AppSettings(language: 'en').toJson()).language, 'en');
    expect(AppSettings.fromJson({'accent': 'ocean'}).language, 'system');
    expect(AppSettings.fromJson({'language': 'fr'}).language, 'system');
    expect(AppSettings.fromJson({'language': 42}).language, 'system');
    expect(const AppSettings().copyWith(language: 'es').language, 'es');
    expect(const AppSettings(language: 'es').copyWith(accent: 'ocean').language, 'es');
  });

  test('AppState.setLanguage persists, validates and restores', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts);
    await state.init();
    await state.createAccount(email: 'lang@example.com', name: 'Avery', password: 'password123');
    expect(state.settings.language, 'system');

    await state.setLanguage('es');
    expect(state.settings.language, 'es');
    expect(Storage(prefs).loadSettings().language, 'es');

    await state.setLanguage('klingon');
    expect(state.settings.language, 'system');

    await state.setLanguage('en');
    final reopened = AppState(Storage(await SharedPreferences.getInstance()), accounts);
    await reopened.init();
    expect(reopened.settings.language, 'en');
    reopened.dispose();
    state.dispose();
  });
}
