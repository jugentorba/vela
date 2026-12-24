// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppL10nEn extends AppL10n {
  AppL10nEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navLiveTv => 'Live TV';

  @override
  String get navLibrary => 'Library';

  @override
  String get navSettings => 'Settings';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get sectionAccount => 'Account';

  @override
  String get sectionSync => 'Sync';

  @override
  String get sectionSources => 'Sources';

  @override
  String get sectionCustomization => 'Customization';

  @override
  String get sectionPlayback => 'Playback';

  @override
  String get sectionLegal => 'Legal';

  @override
  String get sectionAbout => 'About';

  @override
  String get settingsProfiles => 'Profiles';

  @override
  String get settingsHomeLayout => 'Home layout, posters & sections';

  @override
  String get settingsAccentColor => 'Accent color';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSheetTitle => 'Language';

  @override
  String get languageSheetSubtitle =>
      'Choose the language for Vela’s interface.';

  @override
  String get languageSystem => 'System default';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageSheetNote =>
      'Spanish currently covers navigation, the Settings home screen and the profile lock screen; other screens remain in English for now.';

  @override
  String get languageSystemDesc =>
      'Follow your device language (English or Español).';

  @override
  String get languageEnDesc => 'Use Vela in English.';

  @override
  String get languageEsDesc => 'Usar Vela en español.';

  @override
  String get lockTitle => 'This profile is locked';

  @override
  String lockPrompt(String name) {
    return 'Enter the 4-digit PIN to watch as $name.';
  }

  @override
  String get lockPinRequired => 'Enter your 4-digit PIN.';

  @override
  String get lockWrongPin => 'Wrong PIN. Try again.';

  @override
  String lockCooldown(int seconds) {
    return 'Too many attempts. Try again in ${seconds}s.';
  }

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get lockChecking => 'Checking…';

  @override
  String get lockBiometric => 'Unlock with biometrics';

  @override
  String get lockWaitingBiometric => 'Waiting for biometrics…';

  @override
  String get lockForgotPasswordPin => 'Forgot PIN? Reset with account password';

  @override
  String get lockForgotBoth =>
      'Forgot PIN & password? Recover with account email';

  @override
  String get lockForgotThisPin => 'Forgot this PIN? Go to Main to reset it';

  @override
  String get lockNotYou => 'Not you? Sign out';

  @override
  String get bioCancelled =>
      'Biometric unlock cancelled. Use your PIN instead.';

  @override
  String get bioLockedOut => 'Biometrics are locked. Use your PIN instead.';

  @override
  String get bioUnavailable =>
      'Biometrics aren’t available right now. Use your PIN instead.';

  @override
  String get bioFailed => 'Biometric unlock failed. Use your PIN instead.';

  @override
  String get bioError => 'Couldn’t use biometrics. Use your PIN instead.';
}
