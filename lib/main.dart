import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'data/account_store.dart';
import 'data/storage.dart';
import 'l10n/l10n.dart';
import 'screens/auth_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/root_shell.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'widgets/responsive.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Phones and tablets may rotate: layouts adapt (bottom bar -> side rail on
  // wide windows, centered readable content on tablets).
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  ));

  final storage = await Storage.open();
  final accounts = await AccountStore.open();
  final appState = AppState(storage, accounts);
  await appState.init();

  runApp(ChangeNotifierProvider.value(value: appState, child: const VelaApp()));
}

class VelaApp extends StatelessWidget {
  const VelaApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Watch AppState so accent-color, theme and language changes rebuild the app.
    final state = context.watch<AppState>();
    final theme = buildVelaTheme();
    final language = state.settings.language;
    final appLocale = (language == 'en' || language == 'es') ? Locale(language) : null;
    final overlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: VelaColors.isLight ? Brightness.dark : Brightness.light,
      statusBarBrightness: VelaColors.isLight ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: VelaColors.isLight ? Brightness.dark : Brightness.light,
      systemNavigationBarContrastEnforced: VelaColors.isLight,
    );
    SystemChrome.setSystemUIOverlayStyle(overlay);
    return MaterialApp(
      title: 'Vela',
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: theme,
      themeMode: ThemeMode.dark,
      locale: appLocale,
      localizationsDelegates: velaLocalizationsDelegates,
      supportedLocales: AppL10n.supportedLocales,
      // Keep large accessibility text sizes usable (clamped to 90%–150%).
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: clampVelaTextScaler(media.textScaler)),
          // iOS delivers brief tiny window sizes while rotating; keep every
          // route/sheet laid out at a sane minimum width and clip instead.
          child: MinWindowWidth(child: child ?? const SizedBox.shrink()),
        );
      },
      home: const _Gate(),
    );
  }
}

class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final Widget child;
    final String keyName;
    if (!state.hasSession) {
      child = const AuthScreen();
      keyName = 'auth';
    } else if (!state.onboarded) {
      child = const OnboardingScreen();
      keyName = 'onboarding';
    } else {
      child = const RootShell();
      keyName = 'root';
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      child: KeyedSubtree(key: ValueKey(keyName), child: child),
    );
  }
}
