import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/biometric_auth.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/l10n/l10n.dart';
import 'package:vela/models/models.dart';
import 'package:vela/screens/auth_screen.dart';
import 'package:vela/screens/onboarding_screen.dart';
import 'package:vela/screens/profiles_screen.dart';
import 'package:vela/state/app_state.dart';
import 'package:vela/theme.dart';

Widget _localizedApp(AppState state, Widget home, {Locale locale = const Locale('es')}) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: velaLocalizationsDelegates,
      supportedLocales: AppL10n.supportedLocales,
      theme: buildVelaTheme(),
      home: home,
    ),
  );
}

void _usePhoneSurface(WidgetTester tester) {
  // Logical 390 x 844 phone so full-height screens (auth / onboarding) fit.
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

Future<void> _pumpUntil(WidgetTester tester, Finder finder, {int tries = 80}) async {
  for (var i = 0; i < tries; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timed out waiting for $finder');
}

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

  test('generated AppL10n exposes Spanish auth, onboarding and profiles strings with placeholders', () {
    final es = lookupAppL10n(const Locale('es'));
    final en = lookupAppL10n(const Locale('en'));
    expect(es.authHeadlineCreate, 'Crea tu\ncuenta.');
    expect(es.authHeadlineSignIn, 'Bienvenido\nde nuevo.');
    expect(es.authEmail, 'Correo electrónico');
    expect(es.authPassword, 'Contraseña');
    expect(es.authCreateAccount, 'Crear cuenta');
    expect(es.authSignIn, 'Iniciar sesión');
    expect(es.authForgotPassword, '¿Olvidaste tu contraseña?');
    expect(es.resetTitle, 'Restablecer contraseña de la cuenta');
    expect(es.resetMismatch, 'Las contraseñas no coinciden.');
    expect(es.onboardingTitleLead, 'Tu contenido,\n');
    expect(es.onboardingTitleAccent, 'tus fuentes.');
    expect(es.onboardingAddFirst, 'Añade tu primera fuente');
    expect(es.onboardingSkip, 'Omitir por ahora');
    expect(es.profilesTitle, 'Perfiles');
    expect(es.profilesWatchingNow, 'Viendo ahora');
    expect(es.profilesNew, 'Nuevo perfil');
    expect(es.profilesDeleteBody('Kids'), contains('Kids'));
    expect(es.profilesDeleteBody('Kids'), contains('sincronización en la nube'));
    expect(es.pinSwitchBody('Kids'), 'Kids está bloqueado. Introduce su PIN de 4 dígitos para cambiar.');
    expect(es.pinManageResetBody('Kids'), contains('Kids'));
    expect(es.pinManageSetBody('Kids'), contains('Kids'));
    expect(es.pinManageOwnerOnly, contains('Main'));
    // English stays byte-for-byte identical (current tests and copy rely on it).
    expect(en.authHeadlineCreate, 'Create your\naccount.');
    expect(en.authHeadlineSignIn, 'Welcome\nback.');
    expect(en.authForgotPassword, 'Forgot password?');
    expect(en.onboardingAddFirst, 'Add your first source');
    expect(en.profilesDeleteBody('Kids'), startsWith('This removes Kids’s library'));
    expect(en.pinSwitchTitle, 'Enter PIN');
    expect(en.pinUseBiometrics, 'Use biometrics');
  });

  test('localizedAuthError maps every AccountStore auth message to Spanish and passes others through', () {
    const messages = [
      'An account already exists on this device. Sign in or delete it first.',
      'Enter a valid email address.',
      'Use at least 8 characters for your password.',
      'No account exists on this device yet. Create one first.',
      'Email or password is incorrect.',
      'That email doesn’t match the account on this device.',
      'Use at least 8 characters for your new password.',
      'No account found.',
      'Name cannot be empty.',
    ];
    final en = lookupAppL10n(const Locale('en'));
    final es = lookupAppL10n(const Locale('es'));
    for (final message in messages) {
      expect(localizedAuthError(en, message), message, reason: 'English keeps the original message');
      final translated = localizedAuthError(es, message);
      expect(translated, isNot(message), reason: message);
      expect(translated, isNot(contains('the ')), reason: 'no English leakage for $message');
      expect(translated, isNot(contains('Enter a')), reason: message);
    }
    expect(localizedAuthError(es, 'Email or password is incorrect.'), 'El correo o la contraseña son incorrectos.');
    expect(localizedAuthError(es, 'Use at least 8 characters for your password.'), 'Usa al menos 8 caracteres para tu contraseña.');
    // Unknown messages (and the PIN-recovery ones from AppState) pass through.
    expect(localizedAuthError(es, 'PIN recovery is only available on the Main lock screen.'), 'PIN recovery is only available on the Main lock screen.');
    expect(localizedAuthError(es, 'something else'), 'something else');
  });

  test('device-level UI language survives sign-out and app restart, then follows the new choice', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts);
    await state.init();
    expect(state.settings.language, 'system');
    await state.createAccount(email: 'lang@example.com', name: 'Avery', password: 'password123');
    await state.setLanguage('es');
    expect(Storage(prefs).loadUiLanguage(), 'es');

    // Signing out keeps Spanish for the sign-in screen.
    await state.signOut();
    expect(state.account, isNull);
    expect(state.settings.language, 'es');

    // A fresh process that starts signed out also opens in Spanish.
    final reopened = AppState(Storage(await SharedPreferences.getInstance()), accounts);
    await reopened.init();
    expect(reopened.account, isNull);
    expect(reopened.settings.language, 'es');

    // Signing back in restores the profile's own language.
    await reopened.signIn(email: 'lang@example.com', password: 'password123');
    expect(reopened.settings.language, 'es');
    await reopened.setLanguage('system');
    await reopened.signOut();
    expect(reopened.settings.language, 'system');
    expect(Storage(prefs).loadUiLanguage(), 'system');
    reopened.dispose();
    state.dispose();
  });

  testWidgets('Spanish create-account screen renders translated copy and validation errors', (tester) async {
    _usePhoneSurface(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts);
    await state.init();
    await tester.pumpWidget(_localizedApp(state, const AuthScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Crea tu\ncuenta.'), findsOneWidget);
    expect(find.text('CUENTA'), findsOneWidget);
    expect(find.text('Nombre (opcional)'), findsOneWidget);
    expect(find.text('Correo electrónico'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('Al menos 8 caracteres'), findsOneWidget);
    expect(find.text('Crear cuenta'), findsOneWidget);
    expect(find.textContaining('Al continuar'), findsOneWidget);
    expect(find.text('Términos'), findsOneWidget);
    expect(find.text('Política de Privacidad'), findsOneWidget);
    expect(find.textContaining('Local primero'), findsOneWidget);

    // AccountStore validation errors are shown in Spanish.
    await tester.enterText(find.byKey(const Key('auth-email')), 'not-an-email');
    await tester.enterText(find.byKey(const Key('auth-password')), 'password123');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.byKey(const Key('auth-submit')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('auth-submit')));
    await _pumpUntil(tester, find.text('Introduce un correo electrónico válido.'));
    expect(find.text('Introduce un correo electrónico válido.'), findsOneWidget);

    // A real sign-up transitions to onboarding, which is Spanish too.
    await tester.enterText(find.byKey(const Key('auth-email')), 'nueva@example.com');
    await tester.enterText(find.byKey(const Key('auth-name')), 'Avery');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.byKey(const Key('auth-submit')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('auth-submit')));
    for (var i = 0; i < 100 && state.account == null; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(state.account?.email, 'nueva@example.com');
    state.dispose();
  });

  testWidgets('Spanish sign-in screen renders translated copy, forgot-password dialog and bad-credentials error', (tester) async {
    _usePhoneSurface(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'lang@example.com', name: 'Avery', password: 'password123');
    await accounts.signOut();
    final state = AppState(Storage(prefs), accounts);
    await state.init();
    await tester.pumpWidget(_localizedApp(state, const AuthScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Bienvenido\nde nuevo.'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
    expect(find.text('Crear cuenta'), findsNothing);

    // Wrong password -> localized error from AccountStore.
    await tester.enterText(find.byKey(const Key('auth-email')), 'lang@example.com');
    await tester.enterText(find.byKey(const Key('auth-password')), 'wrongpassword');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.byKey(const Key('auth-submit')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('auth-submit')));
    await _pumpUntil(tester, find.text('El correo o la contraseña son incorrectos.'), tries: 200);
    expect(find.text('El correo o la contraseña son incorrectos.'), findsOneWidget);

    // Forgot-password dialog is Spanish as well.
    await tester.ensureVisible(find.byKey(const Key('forgot-password-button')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('forgot-password-button')));
    await _pumpUntil(tester, find.text('Restablecer contraseña de la cuenta'));
    expect(find.text('Restablecer contraseña de la cuenta'), findsOneWidget);
    expect(find.text('Correo de la cuenta'), findsOneWidget);
    expect(find.text('Nueva contraseña (8+ caracteres)'), findsOneWidget);
    expect(find.text('Confirmar nueva contraseña'), findsOneWidget);
    expect(find.textContaining('La recuperación es local'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);
    expect(find.text('Restablecer contraseña'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    state.dispose();
  });

  testWidgets('Spanish onboarding screen shows every source option translated', (tester) async {
    _usePhoneSurface(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts);
    await state.init();
    await tester.pumpWidget(_localizedApp(state, const OnboardingScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('BIENVENIDO'), findsOneWidget);
    expect(find.text('Tu contenido,\ntus fuentes.', findRichText: true), findsOneWidget);
    expect(find.textContaining('No hay nada precargado'), findsOneWidget);
    expect(find.text('Enlace de addon'), findsOneWidget);
    expect(find.text('Pega la URL del manifiesto'), findsOneWidget);
    expect(find.text('Lista M3U'), findsOneWidget);
    expect(find.text('Enlace · Canales de TV en vivo'), findsOneWidget);
    expect(find.text('Cuenta Xtream'), findsOneWidget);
    expect(find.text('Servidor, usuario, contraseña · TV en vivo'), findsOneWidget);
    expect(find.text('Servidor WebDAV'), findsOneWidget);
    expect(find.text('Tu propio recurso de red · Películas y vídeos'), findsOneWidget);
    expect(find.text('Archivos locales'), findsOneWidget);
    expect(find.text('Elige vídeos de este dispositivo'), findsOneWidget);
    expect(find.text('Añade tu primera fuente'), findsOneWidget);
    expect(find.text('Omitir por ahora'), findsOneWidget);
    expect(find.text('Añade solo fuentes a las que tengas derecho a acceder.'), findsOneWidget);
    state.dispose();
  });

  testWidgets('Spanish profiles screen translates tiles, new-profile and PIN dialogs', (tester) async {
    _usePhoneSurface(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts);
    await state.init();
    await state.createAccount(email: 'profiles-lang@example.com', name: 'Avery', password: 'password123');
    await tester.pumpWidget(_localizedApp(state, const ProfilesScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Perfiles'), findsOneWidget);
    expect(find.textContaining('Cada perfil mantiene su propia biblioteca'), findsOneWidget);
    expect(find.textContaining('Main es el propietario de la cuenta'), findsOneWidget);
    expect(find.text('Main'), findsOneWidget);
    expect(find.text('Viendo ahora'), findsOneWidget);
    expect(find.text('Nuevo perfil'), findsOneWidget);
    expect(find.textContaining('Toca otro perfil para cambiar a él. Un perfil nuevo'), findsOneWidget);

    // New-profile dialog.
    await tester.tap(find.text('Nuevo perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Nombre del perfil'), findsOneWidget);
    expect(find.text('Guardar'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    // Set-PIN dialog for Main.
    final mainId = state.profiles.first.id;
    await tester.tap(find.byKey(ValueKey('pin-profile-$mainId')));
    await tester.pumpAndSettle();
    expect(find.text('Establecer PIN del perfil'), findsOneWidget);
    expect(find.textContaining('Se pedirá un PIN de 4 dígitos para abrir Main'), findsOneWidget);
    expect(find.text('PIN de 4 dígitos'), findsOneWidget);
    expect(find.text('Confirmar nuevo PIN'), findsOneWidget);
    expect(find.text('Guardar'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    state.dispose();
  });
}
