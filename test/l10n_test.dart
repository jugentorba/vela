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
import 'package:vela/screens/detail_screen.dart';
import 'package:vela/screens/home_screen.dart';
import 'package:vela/screens/library_screen.dart';
import 'package:vela/screens/live_tv_screen.dart';
import 'package:vela/screens/onboarding_screen.dart';
import 'package:vela/screens/player_screen.dart';
import 'package:vela/screens/profiles_screen.dart';
import 'package:vela/screens/search_screen.dart';
import 'package:vela/screens/settings_screen.dart';
import 'package:vela/state/app_state.dart';
import 'package:vela/theme.dart';
import 'package:vela/widgets/add_playlist_sheet.dart';
import 'package:vela/widgets/add_jellyfin_sheet.dart';
import 'package:vela/widgets/add_source_sheet.dart';
import 'package:vela/widgets/add_webdav_sheet.dart';
import 'package:vela/widgets/add_xtream_sheet.dart';
import 'package:vela/widgets/download_sheet.dart';
import 'package:vela/widgets/theme_sheet.dart';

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

void _useTallSurface(WidgetTester tester) {
  // Logical 390 x 5200 so a lazy ListView (Settings) builds every section.
  tester.view.physicalSize = const Size(1170, 15600);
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
    final state = AppState(Storage(prefs), accounts, autoSyncAfterSignIn: false);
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
    // Mode switcher (Iniciar sesión / Registrarse) + the primary button.
    expect(find.text('Iniciar sesión'), findsNWidgets(2));
    expect(find.text('Registrarse'), findsOneWidget);
    expect(find.byKey(const Key('auth-tab-signin')), findsOneWidget);
    expect(find.byKey(const Key('auth-tab-signup')), findsOneWidget);
    expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
    expect(find.text('Crear cuenta'), findsNothing);
    // Guest mode is not offered while a local account exists on the device.
    expect(find.byKey(const Key('auth-guest')), findsNothing);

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

  test('generated AppL10n exposes Spanish Settings, Home, Library, Search and Detail strings', () {
    final es = lookupAppL10n(const Locale('es'));
    final en = lookupAppL10n(const Locale('en'));
    expect(es.settingsSignOut, 'Cerrar sesión');
    expect(es.settingsDeleteAccountTitle, '¿Eliminar la cuenta?');
    expect(es.settingsEncryptedSync, 'Sincronización cifrada en la nube');
    expect(es.settingsSyncTurnOn, 'Activar sincronización cifrada');
    expect(es.settingsAddedChannels('Casa', 12), 'Se añadió Casa · 12 canales');
    expect(es.settingsRemoved('Casa'), 'Se quitó Casa');
    expect(es.settingsRemoveTitle('Casa'), '¿Quitar Casa?');
    expect(es.settingsChannelsHost(5, 'host'), '5 canales · host');
    expect(es.settingsDisabledServer('WebDAV', 'host'), 'Desactivado · WebDAV · host');
    expect(es.settingsLocalFilesCount(3), 'Archivos locales (3)');
    expect(es.settingsVersion('1.32.0 (M33)'), 'Versión 1.32.0 (M33)');
    expect(es.settingsPreferredQuality, 'Calidad preferida');
    expect(es.settingsQualityBest, 'Mejor disponible');
    expect(es.commonRemove, 'Quitar');
    expect(es.commonTurnOff, 'Desactivar');
    expect(es.commonWatchedPercent(42), '42% visto');
    expect(es.homeEmptyTitle, 'Tu estantería está vacía');
    expect(es.homeTitlesCount(7), '7 títulos');
    expect(es.homeMoreInfo, 'Más información');
    expect(es.libraryWatchlist, 'Lista de guardados');
    expect(es.librarySavedCount(2), '2 guardados');
    expect(es.searchHint, 'Busca películas, series…');
    expect(es.searchNoMatchSources('orbit'), 'Nada coincide con «orbit» en tus fuentes.');
    expect(es.detailCast('Ana, Luis'), 'Reparto: Ana, Luis');
    expect(es.detailSeason(2), 'Temporada 2');
    expect(es.commonEpisode, 'Episodio');
    // English stays identical.
    expect(en.settingsSignOut, 'Sign out');
    expect(en.settingsAddedChannels('Home', 4), 'Added Home · 4 channels');
    expect(en.homeEmptyTitle, 'Your shelf is empty');
    expect(en.libraryWatchlist, 'Watchlist');
    expect(en.searchNoMatchSources('orbit'), 'Nothing matched "orbit" in your sources.');
    expect(en.detailCast('Ana, Luis'), 'Cast: Ana, Luis');
    expect(en.commonWatchedPercent(42), '42% watched');
  });

  testWidgets('Spanish settings screen translates rows, playback switches, legal/about and dialogs', (tester) async {
    _useTallSurface(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts);
    await state.init();
    await state.createAccount(email: 'settings-lang@example.com', name: 'Avery', password: 'password123');
    await tester.pumpWidget(_localizedApp(state, const SettingsScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);

    for (final text in [
      'Ajustes',
      'CUENTA',
      'SINCRONIZACIÓN',
      'FUENTES',
      'PERSONALIZACIÓN',
      'REPRODUCCIÓN',
      'LEGAL',
      'ACERCA DE',
      'Editar nombre visible',
      'Cerrar sesión',
      'Eliminar cuenta y datos locales',
      'Sincronización cifrada en la nube',
      'Activar sincronización cifrada',
      'Añadir fuente',
      'Añadir lista M3U',
      'Añadir cuenta Xtream',
      'Añadir servidor WebDAV',
      'Añadir servidor Jellyfin / Emby',
      'Archivos locales',
      'Reproducir la mejor fuente automáticamente',
      'Inicio rápido',
      'Reproducir primero las fuentes más ligeras',
      'Idioma de audio preferido',
      'Reproducir el siguiente episodio automáticamente',
      'Saltar la intro automáticamente',
      'Volver a bloquear en segundo plano',
      'Desbloquear con biometría',
      'Permitir grabaciones CAM/TS',
      'Calidad preferida',
      'Mejor disponible',
      'Hasta 1080p',
      'Hasta 720p',
      'Apariencia de subtítulos',
      'Términos de uso',
      'Uso aceptable',
      'Política de privacidad',
      'Derechos de autor y retiradas',
      'Licencias de código abierto',
    ]) {
      expect(find.text(text), findsWidgets, reason: 'missing Spanish Settings text: $text');
    }
    // Version label is generated from pubspec; just check the localized prefix.
    expect(find.textContaining(RegExp(r'^Versión \d+\.\d+\.\d+ \(M\d+\)$')), findsOneWidget);
    expect(find.textContaining('Se activa automáticamente al iniciar sesión'), findsOneWidget);

    // Sign-out dialog is Spanish (title, body, Cancelar).
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('¿Cerrar sesión?'), findsOneWidget);
    expect(find.textContaining('Tus fuentes locales, tu biblioteca y tu progreso se quedan'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Cerrar sesión?'), findsNothing);

    // Delete-account dialog is Spanish too.
    await tester.tap(find.text('Eliminar cuenta y datos locales'));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar la cuenta?'), findsOneWidget);
    expect(find.text('Eliminar cuenta'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    state.dispose();
  });

  testWidgets('Spanish home, library, search and detail screens translate their main copy', (tester) async {
    _usePhoneSurface(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts);
    await state.init();
    await state.createAccount(email: 'screens-lang@example.com', name: 'Avery', password: 'password123');

    // Home — empty shelf.
    await tester.pumpWidget(_localizedApp(state, const HomeScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('Tu estantería está vacía'), findsOneWidget);
    expect(find.textContaining('Vela no trae nada dentro'), findsOneWidget);
    expect(find.text('Añadir una fuente'), findsOneWidget);

    // Library — empty watchlist + history hints.
    await tester.pumpWidget(_localizedApp(state, const LibraryScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('Biblioteca'), findsOneWidget);
    expect(find.text('0 guardados'), findsOneWidget);
    expect(find.text('Lista de guardados'), findsOneWidget);
    expect(find.text('Aún no hay nada guardado. Abre cualquier título y toca Biblioteca para guardarlo aquí.'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);
    expect(find.text('Las películas y episodios que reproduzcas aparecerán aquí con el punto donde lo dejaste.'), findsOneWidget);

    // Search — hint + empty state.
    await tester.pumpWidget(_localizedApp(state, const SearchScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('Busca películas, series…'), findsOneWidget);
    expect(find.text('Busca en tus fuentes'), findsOneWidget);
    expect(find.textContaining('Explora los catálogos de tus addons'), findsOneWidget);
    expect(find.byTooltip('Atrás'), findsOneWidget);

    // Detail — fallback metadata (no addons): PELÍCULA badge, Reproducir, Biblioteca, tooltips.
    await tester.pumpWidget(_localizedApp(state, const DetailScreen(item: MediaItem(id: 'demo-movie', type: 'movie', name: 'Demo'))));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('PELÍCULA'), findsOneWidget);
    expect(find.text('Reproducir'), findsOneWidget);
    expect(find.text('Biblioteca'), findsOneWidget);
    expect(find.byTooltip('Atrás'), findsOneWidget);
    expect(find.byTooltip('Elegir fuente'), findsOneWidget);
    state.dispose();
  });

  test('generated AppL10n exposes Spanish Live TV and player strings', () {
    final es = lookupAppL10n(const Locale('es'));
    final en = lookupAppL10n(const Locale('en'));
    expect(es.liveWatchChannel, 'Ver canal');
    expect(es.liveChannelsWith(8, '1 lista'), '8 canales · 1 lista');
    expect(es.liveSourcePlaylistMany(2), '2 listas');
    expect(es.liveSourceAccountOne, '1 cuenta');
    expect(es.liveNoSourcesTitle, 'Aún no hay fuentes en vivo');
    expect(es.liveNow('Noticias'), 'Ahora · Noticias');
    expect(es.liveNext('Cine'), 'A continuación · Cine');
    expect(es.liveFavourites, '★ Favoritos');
    expect(es.playerSubtitlesWith('Español'), 'Subtítulos · Español');
    expect(es.playerPlaybackOptions, 'Opciones de reproducción');
    expect(es.playerNowNextBoth('A', 'B'), 'Ahora · A   A continuación · B');
    expect(es.playerTriedSources(3), 'Se probaron 3 fuente(s).');
    expect(es.playerMinutes(30), '30 minutos');
    expect(es.playerIntroSaved('00:05', '00:40'), 'Marcador de intro guardado (00:05 – 00:40).');
    expect(es.playerAudioTrackPicked('Español'), 'Pista de audio: Español');
    expect(es.playerSleepChip('4:30'), 'Apagado 4:30');
    expect(es.playerChannelGuide, 'Guía de canales');
    expect(es.playerVideoSize, 'Tamaño del vídeo');
    expect(es.playerSizeFill, 'Rellenar pantalla');
    expect(es.playerSizeOriginal, '100%');
    expect(es.playerVideoSizePicked('Rellenar pantalla'), 'Tamaño del vídeo: Rellenar pantalla');
    expect(es.authTabSignIn, 'Iniciar sesión');
    expect(es.authTabSignUp, 'Registrarse');
    expect(es.authGuest, 'Continuar como invitado');
    expect(es.settingsGuestTitle, 'Invitado');
    expect(es.settingsRemoveAccount, 'Quitar cuenta de este dispositivo');
    expect(es.resetEmailTitle, 'Restablece tu contraseña');
    expect(es.resetSendCode, 'Enviar código');
    expect(es.resetErrWrongCode, contains('El código es incorrecto'));
    expect(es.playerDesktopUnsupported, contains('aún no está disponible en Windows'));
    expect(es.srcAddTitle, 'Añadir una fuente');
    expect(es.plTitle, 'Añadir lista M3U');
    expect(es.spNoSources, 'No se encontraron fuentes');
    expect(es.srcAddButton, 'Añadir fuente');
    expect(es.xtTitleAdd, 'Añadir cuenta Xtream');
    expect(es.wdTitle, 'Añadir servidor WebDAV');
    expect(es.jfTitle, 'Añadir servidor Jellyfin / Emby');
    expect(es.themeTitle, 'Tema');
    expect(es.subTitle, 'Aspecto de los subtítulos');
    expect(es.esTitle, 'Activar la sincronización cifrada');
    expect(es.cusTitle, 'Personalizar inicio');
    expect(es.localTitle, 'Archivos locales');
    expect(es.localAddedCount(1), 'Añadido 1 archivo local');
    expect(es.localAddedCount(3), 'Añadidos 3 archivos locales');
    expect(es.xtEpisodeCount(1), contains('1 episodio'));
    expect(es.xtEpisodesHint, 'Episodios · toca uno para reproducir');
    expect(es.playerSubtitleDelayValue('+0.5 s'), 'Retardo de subtítulos: +0.5 s');
    expect(es.playerCheckSources, 'Comprobar fuentes');
    expect(es.authSwitchTitle, '¿Sustituir la cuenta de este dispositivo?');
    expect(es.pinResetTitle, 'Restablecer PIN de Main');
    expect(es.pinResetErrWrongPassword, 'Contraseña de cuenta incorrecta.');
    expect(es.recoverTitle, 'Recuperar acceso a Main');
    expect(es.recoverSubmit, 'Restablecer contraseña y PIN');
    expect(es.cusSectionContinueSubtitle, 'Títulos que tienes a medias');
    expect(es.cusSectionCatalogSubtitle('Addon X'), 'Catálogo · Addon X');
    expect(es.syncMsgBackupCreated, 'Copia cifrada creada en la nube');
    expect(es.syncMsgMergedConflicts(2), contains('2 conflictos resueltos'));
    expect(localizedSyncMessage(es, 'Encrypted backup created in the cloud'), 'Copia cifrada creada en la nube');
    expect(localizedSyncMessage(es, 'Restored your data from the cloud · security upgraded'), 'Datos restaurados desde la nube · seguridad actualizada');
    expect(localizedSyncMessage(es, 'Up to date'), 'Al día');
    expect(localizedSyncMessage(es, 'Merged changes from another device · 1 conflict resolved'), contains('1 conflicto resuelto'));
    expect(localizedSyncMessage(es, 'Merged changes from another device · 3 conflicts resolved'), contains('3 conflictos resueltos'));
    expect(localizedSyncMessage(es, 'Sync server responded with an error (503).'), 'El servidor de sincronización respondió con un error (503).');
    expect(localizedSyncMessage(es, 'Password reset · new encrypted backup uploaded'), 'Contraseña restablecida · nueva copia cifrada subida');
    expect(localizedSyncMessage(es, 'Wrong passphrase for the existing cloud data on this account.'), contains('Frase de contraseña incorrecta'));
    expect(localizedSyncMessage(es, 'Could not sync right now. Check the sync server and your connection.'), contains('No se pudo sincronizar'));
    expect(localizedSyncMessage(es, 'Could not reach the sync server. Check the URL and your connection.'), contains('No se pudo conectar con el servidor'));
    expect(localizedSyncMessage(es, 'Could not reach the sync server. Check your connection and try again.'), es.authErrSyncUnreachable);
    expect(localizedSyncMessage(es, 'Some brand new message'), 'Some brand new message');
    expect(localizedAddonError(es, 'The addon responded with an error (429).'), 'El addon respondió con un error (429).');
    expect(localizedAddonError(es, 'Could not reach that addon. Check the link and your connection.'), es.addonErrUnreachable);
    expect(localizedAddonError(es, 'That link needs to start with http:// or https://'), 'Ese enlace debe empezar por http:// o https://');
    expect(localizedAddonError(es, 'That addon is already added.'), 'Ese addon ya está añadido.');
    expect(localizedAddonError(es, 'Something else'), 'Something else');
    expect(localizedDownloadError(es, 'The server returned HTTP 404.'), 'El servidor respondió HTTP 404.');
    expect(localizedDownloadError(es, 'That file is too large (max 4 GB).'), es.dlErrTooLarge);
    expect(localizedDownloadError(es, 'That link did not return a video file.'), es.dlErrNotVideo);
    expect(localizedDownloadError(es, 'Could not reach that link. Check the URL and your connection.'), es.dlErrUnreachable);
    expect(localizedDownloadError(es, 'Could not save the file on this device.'), es.dlErrSave);
    expect(localizedDownloadError(es, 'Other error'), 'Other error');
    expect(es.authSwitchAction, 'Quitar e iniciar sesión');
    expect(es.authSwitchBody('a@b.co', 'c@d.co'), contains('a@b.co'));
    expect(es.authSwitchNoBackupBody('a@b.co', 'c@d.co'), contains('c@d.co'));
    expect(es.playerTryMpv, 'Probar con el motor mpv');
    expect(es.playerStreamDetails, 'Detalles del stream');
    expect(es.playerStreamDetailsEngine('mpv (libmpv)'), 'Motor: mpv (libmpv)');
    expect(es.playerStreamDetailsCopied, 'Detalles copiados');
    expect(es.playerSubtitleDelayLess, '0,5 s antes');
    expect(es.playerSubtitleDelayMore, '0,5 s después');
    expect(es.playerSubtitleDelayReset, 'Restablecer retardo');
    expect(es.syncDetailsTitle, 'Detalles de sincronización');
    expect(es.syncDetailsPending, 'Cambios locales pendientes de sincronizar');
    expect(es.syncDetailsUpToDate, 'Todo está sincronizado');
    expect(es.syncDetailsEncryptionValue('210,000'), 'AES-256-GCM · PBKDF2 210,000 rondas');
    expect(es.syncDetailsLocalNote, contains('nunca se suben'));
    expect(es.downloadTitle, 'Descargar un vídeo');
    expect(es.downloadSubmit, 'Descargar');
    expect(es.downloadButton, 'Descargar desde enlace');
    expect(es.downloadErrNotVideo, contains('no se pueden descargar'));
    expect(es.downloadStarted('Clip.mp4'), 'Descargando Clip.mp4…');
    expect(es.downloadOfTotal('1.0 MB', '4.0 MB'), '1.0 MB de 4.0 MB');
    expect(es.downloadStatusSaved, 'Guardado en este dispositivo');
    expect(es.resetCodeSent('a@b.co'), contains('a@b.co'));
    expect(es.authReplaceTitle, '¿Crear una cuenta nueva en este teléfono?');
    expect(es.authReplaceBody('viejo@example.com'), contains('viejo@example.com'));
    expect(es.authReplaceAction, 'Quitar y crear');
    expect(es.authSignInNewDeviceHint, contains('Si este correo aún no tiene copia'));
    expect(es.commonOff, 'Desactivado');
    // English stays identical.
    expect(en.liveWatchChannel, 'Watch channel');
    expect(en.liveSourcePlaylistMany(2), '2 playlists');
    expect(en.liveChannelsNoSources(5), '5 channels · no active sources');
    expect(en.liveNow('News'), 'Now · News');
    expect(en.playerMuted, 'Muted');
    expect(en.playerPlaybackSpeed, 'Playback speed');
    expect(en.playerVideoSize, 'Video size');
    expect(en.playerSizeFit, 'Fit screen');
    expect(en.playerSizeFill, 'Fill screen');
    expect(en.playerSizeStretch, 'Stretch');
    expect(en.playerSize4x3, '4:3');
    expect(en.playerSizeOriginal, '100%');
    expect(en.playerVideoSizePicked('Fill screen'), 'Video size: Fill screen');
    expect(en.authTabSignIn, 'Sign in');
    expect(en.authTabSignUp, 'Sign up');
    expect(en.authGuest, 'Continue as guest');
    expect(en.settingsGuestTitle, 'Guest');
    expect(en.authSignInNewDeviceHint, contains('New device?'));
    expect(en.settingsRemoveAccount, 'Remove account from this device');
    expect(en.resetEmailTitle, 'Reset your password');
    expect(en.resetSendCode, 'Send code');
    expect(en.resetCodeSent('a@b.co'), contains('a@b.co'));
    expect(en.resetDevCodeHint('123456'), contains('123456'));
    expect(en.playerDesktopUnsupported, contains("isn't available on Windows yet"));
    expect(en.srcAddTitle, 'Add a source');
    expect(en.plButton, 'Add playlist');
    expect(en.spChecking, 'Checking your addons…');
    expect(en.xtConnect, 'Connect account');
    expect(en.wdConnect, 'Connect server');
    expect(en.jfServerHint, 'Server URL — e.g. http://home-server:8096');
    expect(en.themeDescAmoled, contains('True black backgrounds'));
    expect(en.subTextSize, 'Text size');
    expect(en.esTitle, 'Turn on encrypted sync');
    expect(en.cusReset, 'Reset to defaults');
    expect(en.localEmpty, contains('No local files yet'));
    expect(en.localAddedCount(1), 'Added 1 local file');
    expect(en.localAddedCount(3), 'Added 3 local files');
    expect(en.localRemovedName('clip.mp4'), 'Removed clip.mp4');
    expect(en.xtEpisodeCount(1), '1 episode');
    expect(en.xtEpisodeCount(4), '4 episodes');
    expect(en.playerSubtitleDelayValue('-1.0 s'), 'Subtitle delay: -1.0 s');
    expect(en.playerCheckSources, 'Check sources');
    expect(en.authSwitchTitle, 'Replace the account on this device?');
    expect(en.pinResetTitle, 'Reset Main PIN');
    expect(en.recoverSubmit, 'Reset password & PIN');
    expect(en.cusSectionCatalogSubtitle('Addon X'), 'Catalog · Addon X');
    expect(localizedSyncMessage(en, 'Encrypted backup created in the cloud'), 'Encrypted backup created in the cloud');
    expect(localizedAddonError(en, 'The addon responded with an error (429).'), 'The addon responded with an error (429).');
    expect(localizedDownloadError(en, 'The server returned HTTP 404.'), 'The server returned HTTP 404.');
    expect(en.authSwitchAction, 'Remove & sign in');
    expect(en.authSwitchBody('old@x.co', 'new@x.co'), contains('restores your encrypted cloud data for new@x.co'));
    expect(en.authSwitchNoBackupBody('old@x.co', 'new@x.co'), contains('has no encrypted cloud backup yet'));
    expect(en.playerTryMpv, 'Try with mpv engine');
    expect(en.playerStreamDetails, 'Stream details');
    expect(en.playerStreamDetailsEngine('mpv (libmpv)'), 'Engine: mpv (libmpv)');
    expect(en.playerStreamDetailsCopied, 'Details copied');
    expect(en.playerSubtitleDelayHint, 'Positive values show subtitles later.');
    expect(en.syncDetailsTitle, 'Sync details');
    expect(en.syncDetailsStatus, 'Status');
    expect(en.syncDetailsPending, 'Local changes waiting to sync');
    expect(en.syncDetailsEncryptionValue('210,000'), 'AES-256-GCM · PBKDF2 210,000 rounds');
    expect(en.syncDetailsWhatSyncs, 'What syncs');
    expect(en.syncDetailsLocalNote, 'Local video files stay on this device and are never uploaded.');
    expect(en.downloadTitle, 'Download a video');
    expect(en.downloadFooter, contains('Streams, HLS playlists and addon links'));
    expect(en.downloadErrRights, 'Please confirm you are allowed to save this file.');
    expect(en.downloadPrivacy, contains('never uploaded or synced'));
    expect(en.downloadStarted('Clip.mp4'), 'Downloading Clip.mp4…');
    expect(en.downloadOfTotal('1.0 MB', '4.0 MB'), '1.0 MB of 4.0 MB');
    expect(en.authReplaceTitle, 'Create a new account on this phone?');
    expect(en.authReplaceBody('old@example.com'), contains('old@example.com'));
    expect(en.authSignInNewDeviceHint, contains('first backup'));
    expect(en.playerAutoPlayingIn(8), 'Playing automatically in 8s');
    expect(en.playerMinutes(30), '30 minutes');
    expect(en.playerNowNextBoth('A', 'B'), 'Now · A   Next · B');
    expect(en.playerKeyboardHint, 'Keyboard: Space play/pause · ←/→ seek 10s · M mute · Esc back');
  });

  testWidgets('Spanish Live TV empty state and player no-sources state translate', (tester) async {
    _usePhoneSurface(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts);
    await state.init();
    await state.createAccount(email: 'live-player-lang@example.com', name: 'Avery', password: 'password123');

    // Live TV — no live sources yet.
    await tester.pumpWidget(_localizedApp(state, const Scaffold(body: LiveTvScreen())));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('TV en vivo'), findsOneWidget);
    expect(find.text('Tus propios canales M3U o Xtream'), findsOneWidget);
    expect(find.text('Aún no hay fuentes en vivo'), findsOneWidget);
    expect(find.textContaining('Añade tu propia lista M3U o cuenta compatible con Xtream'), findsOneWidget);
    expect(find.text('Añadir lista M3U'), findsOneWidget);
    expect(find.text('Añadir cuenta Xtream'), findsOneWidget);
    expect(find.byTooltip('Buscar canales'), findsOneWidget);
    expect(find.byTooltip('Añadir fuente en vivo'), findsOneWidget);

    // Player — no playable sources (no addons configured).
    await tester.pumpWidget(_localizedApp(
      state,
      const PlayerScreen(
        item: MediaItem(id: 'movie/demo', type: 'movie', name: 'Demo'),
        type: 'movie',
        streamId: 'movie/demo',
        displayTitle: 'Demo',
      ),
    ));
    await _pumpUntil(tester, find.text('Sin fuentes reproducibles'), tries: 120);
    expect(find.textContaining('Ninguno de tus addons devolvió una fuente reproducible'), findsOneWidget);
    expect(find.text('Atrás'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
    expect(tester.takeException(), isNull);
    state.dispose();
  });

  testWidgets('Spanish add-source and M3U playlist sheets translate their copy', (tester) async {
    _usePhoneSurface(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts, autoSyncAfterSignIn: false);
    await state.init();
    await tester.pumpWidget(_localizedApp(
      state,
      Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(onPressed: () => showAddSourceSheet(ctx), child: const Text('open-addon')),
                TextButton(onPressed: () => showAddPlaylistSheet(ctx), child: const Text('open-m3u')),
              ],
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('open-addon'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Añadir una fuente'), findsOneWidget);
    expect(find.textContaining('manifiesto de un addon compatible con Stremio'), findsOneWidget);
    expect(find.textContaining('Soy dueño de las fuentes'), findsOneWidget);
    expect(find.text('Añadir fuente'), findsOneWidget);
    expect(find.textContaining('Vela no incluye addons ni contenido'), findsOneWidget);
    Navigator.of(tester.element(find.text('Añadir una fuente'))).pop();
    await tester.pump(const Duration(milliseconds: 450));

    await tester.tap(find.text('open-m3u'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Añadir lista M3U'), findsOneWidget);
    expect(find.text('Enlace'), findsOneWidget);
    expect(find.text('Archivo local o texto'), findsOneWidget);
    expect(find.text('Nombre (opcional)'), findsOneWidget);
    expect(find.text('Enlace EPG / XMLTV (opcional)'), findsOneWidget);
    expect(find.text('Añadir lista'), findsOneWidget);
    expect(find.textContaining('Vela no incluye canales ni listas'), findsOneWidget);
    Navigator.of(tester.element(find.text('Añadir lista M3U'))).pop();
    await tester.pump(const Duration(milliseconds: 450));
    state.dispose();
  });

  testWidgets('Spanish server forms (Xtream, WebDAV, Jellyfin) and theme sheet translate their copy', (tester) async {
    _usePhoneSurface(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts, autoSyncAfterSignIn: false);
    await state.init();
    await tester.pumpWidget(_localizedApp(
      state,
      Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(onPressed: () => showAddXtreamSheet(ctx), child: const Text('open-xtream')),
                TextButton(onPressed: () => showAddWebDavSheet(ctx), child: const Text('open-webdav')),
                TextButton(onPressed: () => showAddJellyfinSheet(ctx), child: const Text('open-jellyfin')),
                TextButton(onPressed: () => showThemeSheet(ctx), child: const Text('open-theme')),
              ],
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('open-xtream'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Añadir cuenta Xtream'), findsOneWidget);
    expect(find.text('Nombre (opcional)'), findsOneWidget);
    expect(find.text('URL del servidor — p. ej. http://host:port'), findsOneWidget);
    expect(find.text('Conectar cuenta'), findsOneWidget);
    expect(find.textContaining('Vela no incluye proveedores'), findsOneWidget);
    Navigator.of(tester.element(find.text('Añadir cuenta Xtream'))).pop();
    await tester.pump(const Duration(milliseconds: 450));

    await tester.tap(find.text('open-webdav'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Añadir servidor WebDAV'), findsOneWidget);
    expect(find.textContaining('Se conecta a tu propio recurso WebDAV'), findsOneWidget);
    expect(find.text('Conectar servidor'), findsOneWidget);
    Navigator.of(tester.element(find.text('Añadir servidor WebDAV'))).pop();
    await tester.pump(const Duration(milliseconds: 450));

    await tester.tap(find.text('open-jellyfin'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Añadir servidor Jellyfin / Emby'), findsOneWidget);
    expect(find.textContaining('Inicia sesión en tu propio servidor'), findsOneWidget);
    expect(find.text('Jellyfin'), findsOneWidget);
    expect(find.text('Emby'), findsOneWidget);
    expect(find.text('Conectar servidor'), findsOneWidget);
    Navigator.of(tester.element(find.text('Añadir servidor Jellyfin / Emby'))).pop();
    await tester.pump(const Duration(milliseconds: 450));

    await tester.tap(find.text('open-theme'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Tema'), findsOneWidget);
    expect(find.textContaining('Elige cómo se ve Vela'), findsOneWidget);
    expect(find.textContaining('Superficies gris carbón'), findsOneWidget);
    expect(find.textContaining('Fondos negros puros'), findsOneWidget);
    expect(find.textContaining('Paleta de tinta sobre papel'), findsOneWidget);
    Navigator.of(tester.element(find.text('Tema'))).pop();
    await tester.pump(const Duration(milliseconds: 450));
    state.dispose();
  });

  testWidgets('Spanish download sheet validates link + rights and returns the request', (tester) async {
    _usePhoneSurface(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts, autoSyncAfterSignIn: false);
    await state.init();
    DownloadRequest? result;
    await tester.pumpWidget(_localizedApp(
      state,
      Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                result = await showDownloadSheet(ctx);
              },
              child: const Text('open-download'),
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('open-download'));
    await tester.pump(const Duration(milliseconds: 450));
    Future<void> tapSubmit() async {
      await tester.ensureVisible(find.byKey(const Key('download-submit')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.byKey(const Key('download-submit')));
      await tester.pump(const Duration(milliseconds: 250));
    }

    expect(find.text('Descargar un vídeo'), findsOneWidget);
    expect(find.textContaining('enlace directo a un archivo de vídeo'), findsOneWidget);
    expect(find.text('Descargar'), findsOneWidget);
    expect(find.textContaining('Solo archivos de vídeo directos'), findsOneWidget);
    expect(find.textContaining('nunca se suben ni se sincronizan'), findsOneWidget);

    // Empty link.
    await tapSubmit();
    expect(find.text('Pega primero el enlace de un archivo de vídeo.'), findsOneWidget);

    // Playlist / stream links are rejected by the policy.
    await tester.enterText(find.byKey(const Key('download-url')), 'https://cdn.example.com/live/stream.m3u8');
    await tapSubmit();
    expect(find.textContaining('Los enlaces de listas y streams no se pueden descargar.'), findsOneWidget);

    // Direct link without the rights confirmation.
    await tester.enterText(find.byKey(const Key('download-url')), 'https://files.example.com/My%20Clip.mp4');
    await tapSubmit();
    expect(find.text('Confirma que tienes permiso para guardar este archivo.'), findsOneWidget);

    // Confirm rights + custom name → the sheet closes with the request.
    await tester.ensureVisible(find.byKey(const Key('download-rights')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const Key('download-rights')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byKey(const Key('download-name')), 'Vacaciones');
    await tapSubmit();
    await tester.pump(const Duration(milliseconds: 300));
    expect(result?.url, 'https://files.example.com/My%20Clip.mp4');
    expect(result?.name, 'Vacaciones');
    state.dispose();
  });
}
