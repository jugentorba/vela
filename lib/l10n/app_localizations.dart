import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppL10n
/// returned by `AppL10n.of(context)`.
///
/// Applications need to include `AppL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppL10n.localizationsDelegates,
///   supportedLocales: AppL10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppL10n.supportedLocales
/// property.
abstract class AppL10n {
  AppL10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppL10n of(BuildContext context) {
    return Localizations.of<AppL10n>(context, AppL10n)!;
  }

  static const LocalizationsDelegate<AppL10n> delegate = _AppL10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navLiveTv.
  ///
  /// In en, this message translates to:
  /// **'Live TV'**
  String get navLiveTv;

  /// No description provided for @navLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @sectionAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get sectionAccount;

  /// No description provided for @sectionSync.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get sectionSync;

  /// No description provided for @sectionSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get sectionSources;

  /// No description provided for @sectionCustomization.
  ///
  /// In en, this message translates to:
  /// **'Customization'**
  String get sectionCustomization;

  /// No description provided for @sectionPlayback.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get sectionPlayback;

  /// No description provided for @sectionLegal.
  ///
  /// In en, this message translates to:
  /// **'Legal'**
  String get sectionLegal;

  /// No description provided for @sectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get sectionAbout;

  /// No description provided for @settingsProfiles.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get settingsProfiles;

  /// No description provided for @settingsHomeLayout.
  ///
  /// In en, this message translates to:
  /// **'Home layout, posters & sections'**
  String get settingsHomeLayout;

  /// No description provided for @settingsAccentColor.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get settingsAccentColor;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSheetTitle;

  /// No description provided for @languageSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the language for Vela’s interface.'**
  String get languageSheetSubtitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// No description provided for @languageSheetNote.
  ///
  /// In en, this message translates to:
  /// **'Spanish currently covers navigation, the Settings home screen and the profile lock screen; other screens remain in English for now.'**
  String get languageSheetNote;

  /// No description provided for @languageSystemDesc.
  ///
  /// In en, this message translates to:
  /// **'Follow your device language (English or Español).'**
  String get languageSystemDesc;

  /// No description provided for @languageEnDesc.
  ///
  /// In en, this message translates to:
  /// **'Use Vela in English.'**
  String get languageEnDesc;

  /// No description provided for @languageEsDesc.
  ///
  /// In en, this message translates to:
  /// **'Usar Vela en español.'**
  String get languageEsDesc;

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'This profile is locked'**
  String get lockTitle;

  /// No description provided for @lockPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter the 4-digit PIN to watch as {name}.'**
  String lockPrompt(String name);

  /// No description provided for @lockPinRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your 4-digit PIN.'**
  String get lockPinRequired;

  /// No description provided for @lockWrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. Try again.'**
  String get lockWrongPin;

  /// No description provided for @lockCooldown.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds}s.'**
  String lockCooldown(int seconds);

  /// No description provided for @lockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get lockUnlock;

  /// No description provided for @lockChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get lockChecking;

  /// No description provided for @lockBiometric.
  ///
  /// In en, this message translates to:
  /// **'Unlock with biometrics'**
  String get lockBiometric;

  /// No description provided for @lockWaitingBiometric.
  ///
  /// In en, this message translates to:
  /// **'Waiting for biometrics…'**
  String get lockWaitingBiometric;

  /// No description provided for @lockForgotPasswordPin.
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN? Reset with account password'**
  String get lockForgotPasswordPin;

  /// No description provided for @lockForgotBoth.
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN & password? Recover with account email'**
  String get lockForgotBoth;

  /// No description provided for @lockForgotThisPin.
  ///
  /// In en, this message translates to:
  /// **'Forgot this PIN? Go to Main to reset it'**
  String get lockForgotThisPin;

  /// No description provided for @lockNotYou.
  ///
  /// In en, this message translates to:
  /// **'Not you? Sign out'**
  String get lockNotYou;

  /// No description provided for @bioCancelled.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock cancelled. Use your PIN instead.'**
  String get bioCancelled;

  /// No description provided for @bioLockedOut.
  ///
  /// In en, this message translates to:
  /// **'Biometrics are locked. Use your PIN instead.'**
  String get bioLockedOut;

  /// No description provided for @bioUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Biometrics aren’t available right now. Use your PIN instead.'**
  String get bioUnavailable;

  /// No description provided for @bioFailed.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock failed. Use your PIN instead.'**
  String get bioFailed;

  /// No description provided for @bioError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t use biometrics. Use your PIN instead.'**
  String get bioError;
}

class _AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const _AppL10nDelegate();

  @override
  Future<AppL10n> load(Locale locale) {
    return SynchronousFuture<AppL10n>(lookupAppL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppL10nDelegate old) => false;
}

AppL10n lookupAppL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppL10nEn();
    case 'es':
      return AppL10nEs();
  }

  throw FlutterError(
    'AppL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
