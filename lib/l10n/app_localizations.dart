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
  /// **'Spanish currently covers navigation, sign-in and onboarding, the Settings home screen, profiles and the profile lock screen; other screens remain in English for now.'**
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

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @authGenericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get authGenericError;

  /// No description provided for @authHeadlineCreate.
  ///
  /// In en, this message translates to:
  /// **'Create your\naccount.'**
  String get authHeadlineCreate;

  /// No description provided for @authHeadlineSignIn.
  ///
  /// In en, this message translates to:
  /// **'Welcome\nback.'**
  String get authHeadlineSignIn;

  /// No description provided for @authLeadCreate.
  ///
  /// In en, this message translates to:
  /// **'One account keeps your sources, library and watch progress together — sign in before you add anything.'**
  String get authLeadCreate;

  /// No description provided for @authLeadSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to open your library, sources and watch progress.'**
  String get authLeadSignIn;

  /// No description provided for @authEyebrow.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT'**
  String get authEyebrow;

  /// No description provided for @authName.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get authName;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authPasswordHelper.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get authPasswordHelper;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreateAccount;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignIn;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// No description provided for @authLocalFirst.
  ///
  /// In en, this message translates to:
  /// **'Local-first: your account is stored on this device only. Encrypted cloud sync turns on automatically after you sign in, using your account password as the key.'**
  String get authLocalFirst;

  /// No description provided for @authAgreePrefix.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to our'**
  String get authAgreePrefix;

  /// No description provided for @authTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get authTerms;

  /// No description provided for @authPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get authPrivacy;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset account password'**
  String get resetTitle;

  /// No description provided for @resetBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the email for the account on this device and choose a new password. Recovery is device-local: no email is sent in this version.'**
  String get resetBody;

  /// No description provided for @resetEmail.
  ///
  /// In en, this message translates to:
  /// **'Account email'**
  String get resetEmail;

  /// No description provided for @resetNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password (8+ characters)'**
  String get resetNewPassword;

  /// No description provided for @resetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get resetConfirm;

  /// No description provided for @resetBusy.
  ///
  /// In en, this message translates to:
  /// **'Resetting…'**
  String get resetBusy;

  /// No description provided for @resetSubmit.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetSubmit;

  /// No description provided for @resetEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your account email.'**
  String get resetEmailRequired;

  /// No description provided for @resetPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters for your new password.'**
  String get resetPasswordTooShort;

  /// No description provided for @resetMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get resetMismatch;

  /// No description provided for @authErrAccountExists.
  ///
  /// In en, this message translates to:
  /// **'An account already exists on this device. Sign in or delete it first.'**
  String get authErrAccountExists;

  /// No description provided for @authErrInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get authErrInvalidEmail;

  /// No description provided for @authErrPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters for your password.'**
  String get authErrPasswordShort;

  /// No description provided for @authErrNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account exists on this device yet. Create one first.'**
  String get authErrNoAccount;

  /// No description provided for @authErrBadCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get authErrBadCredentials;

  /// No description provided for @authErrEmailMismatch.
  ///
  /// In en, this message translates to:
  /// **'That email doesn’t match the account on this device.'**
  String get authErrEmailMismatch;

  /// No description provided for @authErrNewPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters for your new password.'**
  String get authErrNewPasswordShort;

  /// No description provided for @authErrAccountNotFound.
  ///
  /// In en, this message translates to:
  /// **'No account found.'**
  String get authErrAccountNotFound;

  /// No description provided for @authErrNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Name cannot be empty.'**
  String get authErrNameEmpty;

  /// No description provided for @onboardingWelcome.
  ///
  /// In en, this message translates to:
  /// **'WELCOME'**
  String get onboardingWelcome;

  /// No description provided for @onboardingTitleLead.
  ///
  /// In en, this message translates to:
  /// **'Your media,\n'**
  String get onboardingTitleLead;

  /// No description provided for @onboardingTitleAccent.
  ///
  /// In en, this message translates to:
  /// **'your sources.'**
  String get onboardingTitleAccent;

  /// No description provided for @onboardingLead.
  ///
  /// In en, this message translates to:
  /// **'Nothing is preloaded. Add what you want to watch — your addons, playlists, and files.'**
  String get onboardingLead;

  /// No description provided for @onboardingAddonTitle.
  ///
  /// In en, this message translates to:
  /// **'Addon link'**
  String get onboardingAddonTitle;

  /// No description provided for @onboardingAddonSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Paste a manifest URL'**
  String get onboardingAddonSubtitle;

  /// No description provided for @onboardingM3uTitle.
  ///
  /// In en, this message translates to:
  /// **'M3U playlist'**
  String get onboardingM3uTitle;

  /// No description provided for @onboardingM3uSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Link · Live TV channels'**
  String get onboardingM3uSubtitle;

  /// No description provided for @onboardingXtreamTitle.
  ///
  /// In en, this message translates to:
  /// **'Xtream account'**
  String get onboardingXtreamTitle;

  /// No description provided for @onboardingXtreamSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Server, username, password · Live TV'**
  String get onboardingXtreamSubtitle;

  /// No description provided for @onboardingWebdavTitle.
  ///
  /// In en, this message translates to:
  /// **'WebDAV server'**
  String get onboardingWebdavTitle;

  /// No description provided for @onboardingWebdavSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your own network share · Movies & videos'**
  String get onboardingWebdavSubtitle;

  /// No description provided for @onboardingLocalTitle.
  ///
  /// In en, this message translates to:
  /// **'Local files'**
  String get onboardingLocalTitle;

  /// No description provided for @onboardingLocalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick videos from this device'**
  String get onboardingLocalSubtitle;

  /// No description provided for @onboardingAddFirst.
  ///
  /// In en, this message translates to:
  /// **'Add your first source'**
  String get onboardingAddFirst;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get onboardingSkip;

  /// No description provided for @onboardingLegal.
  ///
  /// In en, this message translates to:
  /// **'Only add sources you are allowed to access.'**
  String get onboardingLegal;

  /// No description provided for @profilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get profilesTitle;

  /// No description provided for @profilesIntro.
  ///
  /// In en, this message translates to:
  /// **'Each profile keeps its own library, watch progress, channel favourites, Home layout and playback/color settings. Sources (addons, playlists, Xtream) are shared across profiles.'**
  String get profilesIntro;

  /// No description provided for @profilesOwnerNote.
  ///
  /// In en, this message translates to:
  /// **'Main is the account owner: only Main can add, rename or delete profiles and set, reset or remove PINs.'**
  String get profilesOwnerNote;

  /// No description provided for @profilesSwitchOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Switch-only: only the Main profile can add, rename or delete profiles and set or reset PINs.'**
  String get profilesSwitchOnlyNote;

  /// No description provided for @profilesNew.
  ///
  /// In en, this message translates to:
  /// **'New profile'**
  String get profilesNew;

  /// No description provided for @profilesFooterManage.
  ///
  /// In en, this message translates to:
  /// **'Tap another profile to switch to it. A new profile starts empty with default settings. Use the lock icon to require a 4-digit PIN — including after restarting the app. Resetting a PIN does not require the old PIN.'**
  String get profilesFooterManage;

  /// No description provided for @profilesFooterSwitchOnly.
  ///
  /// In en, this message translates to:
  /// **'Tap another profile to switch to it. Locked profiles ask for their 4-digit PIN. Only Main can add, rename or delete profiles or reset PINs.'**
  String get profilesFooterSwitchOnly;

  /// No description provided for @profilesWatchingNow.
  ///
  /// In en, this message translates to:
  /// **'Watching now'**
  String get profilesWatchingNow;

  /// No description provided for @profilesLockedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Locked · PIN required to switch'**
  String get profilesLockedSubtitle;

  /// No description provided for @profilesTapToSwitch.
  ///
  /// In en, this message translates to:
  /// **'Tap to switch'**
  String get profilesTapToSwitch;

  /// No description provided for @profilesResetOrRemovePin.
  ///
  /// In en, this message translates to:
  /// **'Reset or remove PIN'**
  String get profilesResetOrRemovePin;

  /// No description provided for @profilesSetPin.
  ///
  /// In en, this message translates to:
  /// **'Set PIN'**
  String get profilesSetPin;

  /// No description provided for @profilesRename.
  ///
  /// In en, this message translates to:
  /// **'Rename profile'**
  String get profilesRename;

  /// No description provided for @profilesDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete profile'**
  String get profilesDelete;

  /// No description provided for @profilesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete profile?'**
  String get profilesDeleteTitle;

  /// No description provided for @profilesDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This removes {name}’s library, watch progress, channel favourites and settings from this device and from cloud sync. Shared sources (addons, playlists, Xtream) stay.'**
  String profilesDeleteBody(String name);

  /// No description provided for @profilesPinRemoved.
  ///
  /// In en, this message translates to:
  /// **'Profile PIN removed'**
  String get profilesPinRemoved;

  /// No description provided for @profilesPinSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile PIN saved'**
  String get profilesPinSaved;

  /// No description provided for @profilesRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename profile'**
  String get profilesRenameTitle;

  /// No description provided for @profilesNameHint.
  ///
  /// In en, this message translates to:
  /// **'Profile name'**
  String get profilesNameHint;

  /// No description provided for @pinSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter PIN'**
  String get pinSwitchTitle;

  /// No description provided for @pinSwitchBody.
  ///
  /// In en, this message translates to:
  /// **'{name} is locked. Enter its 4-digit PIN to switch.'**
  String pinSwitchBody(String name);

  /// No description provided for @pin4.
  ///
  /// In en, this message translates to:
  /// **'4-digit PIN'**
  String get pin4;

  /// No description provided for @pinUseBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Use biometrics'**
  String get pinUseBiometrics;

  /// No description provided for @pinManageResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset profile PIN'**
  String get pinManageResetTitle;

  /// No description provided for @pinManageSetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set profile PIN'**
  String get pinManageSetTitle;

  /// No description provided for @pinManageResetBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a new 4-digit PIN for {name}, or remove the lock. Because you are in Main, the old PIN is not required.'**
  String pinManageResetBody(String name);

  /// No description provided for @pinManageSetBody.
  ///
  /// In en, this message translates to:
  /// **'A 4-digit PIN will be required to open {name}, including after restarting the app. Only the Main profile can set or reset PINs.'**
  String pinManageSetBody(String name);

  /// No description provided for @pinManageNewLabel.
  ///
  /// In en, this message translates to:
  /// **'New 4-digit PIN'**
  String get pinManageNewLabel;

  /// No description provided for @pinManageConfirmLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm new PIN'**
  String get pinManageConfirmLabel;

  /// No description provided for @pinManageRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove PIN'**
  String get pinManageRemove;

  /// No description provided for @pinManageBusy.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get pinManageBusy;

  /// No description provided for @pinManageRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a new 4-digit PIN.'**
  String get pinManageRequired;

  /// No description provided for @pinManageMismatch.
  ///
  /// In en, this message translates to:
  /// **'PINs do not match.'**
  String get pinManageMismatch;

  /// No description provided for @pinManageOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the Main profile can manage PINs.'**
  String get pinManageOwnerOnly;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @commonTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get commonTurnOff;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @commonSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get commonSeries;

  /// No description provided for @commonFilm.
  ///
  /// In en, this message translates to:
  /// **'Film'**
  String get commonFilm;

  /// No description provided for @commonPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get commonPlay;

  /// No description provided for @commonInLibrary.
  ///
  /// In en, this message translates to:
  /// **'In Library'**
  String get commonInLibrary;

  /// No description provided for @commonLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get commonLibrary;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonWatchedPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% watched'**
  String commonWatchedPercent(int percent);

  /// No description provided for @commonEpisode.
  ///
  /// In en, this message translates to:
  /// **'Episode'**
  String get commonEpisode;

  /// No description provided for @commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// No description provided for @settingsAddedName.
  ///
  /// In en, this message translates to:
  /// **'Added {name}'**
  String settingsAddedName(String name);

  /// No description provided for @settingsAddedChannels.
  ///
  /// In en, this message translates to:
  /// **'Added {name} · {count} channels'**
  String settingsAddedChannels(String name, int count);

  /// No description provided for @settingsSavedChannels.
  ///
  /// In en, this message translates to:
  /// **'Saved {name} · {count} channels'**
  String settingsSavedChannels(String name, int count);

  /// No description provided for @settingsSyncOnStatus.
  ///
  /// In en, this message translates to:
  /// **'Encrypted sync is on'**
  String get settingsSyncOnStatus;

  /// No description provided for @settingsSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get settingsSynced;

  /// No description provided for @settingsSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sync right now.'**
  String get settingsSyncFailed;

  /// No description provided for @settingsTurnOffSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off sync on this device?'**
  String get settingsTurnOffSyncTitle;

  /// No description provided for @settingsTurnOffSyncBody.
  ///
  /// In en, this message translates to:
  /// **'The encrypted cloud copy stays on the server so you can reconnect later with the same passphrase. This device stops syncing and removes its local sync key.'**
  String get settingsTurnOffSyncBody;

  /// No description provided for @settingsSyncTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'Sync turned off on this device'**
  String get settingsSyncTurnedOff;

  /// No description provided for @settingsSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get settingsSyncing;

  /// No description provided for @settingsSyncNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Sync needs attention'**
  String get settingsSyncNeedsAttention;

  /// No description provided for @settingsTodayAt.
  ///
  /// In en, this message translates to:
  /// **'today {time}'**
  String settingsTodayAt(String time);

  /// No description provided for @settingsAutoSyncOn.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync on'**
  String get settingsAutoSyncOn;

  /// No description provided for @settingsLastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last synced {when}'**
  String settingsLastSynced(String when);

  /// No description provided for @settingsRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String settingsRemoveTitle(String name);

  /// No description provided for @settingsRemoveWebdavBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the WebDAV server from Vela. The saved username and password are deleted from this device and cloud sync.'**
  String get settingsRemoveWebdavBody;

  /// No description provided for @settingsRemoveXtreamBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the Xtream account and its channels from Live TV. The saved username and password are deleted from this device.'**
  String get settingsRemoveXtreamBody;

  /// No description provided for @settingsRemovePlaylistBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the playlist and its channels from Live TV. Channel favourites are ignored while it is gone.'**
  String get settingsRemovePlaylistBody;

  /// No description provided for @settingsRemoveAddonBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the addon and its catalogs from Vela. Titles already in your library stay.'**
  String get settingsRemoveAddonBody;

  /// No description provided for @settingsRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed {name}'**
  String settingsRemoved(String name);

  /// No description provided for @settingsDisplayNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get settingsDisplayNameTitle;

  /// No description provided for @settingsYourNameHint.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get settingsYourNameHint;

  /// No description provided for @settingsNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Name cannot be empty.'**
  String get settingsNameEmpty;

  /// No description provided for @settingsNameUpdated.
  ///
  /// In en, this message translates to:
  /// **'Name updated'**
  String get settingsNameUpdated;

  /// No description provided for @settingsNameUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update your name.'**
  String get settingsNameUpdateFailed;

  /// No description provided for @settingsSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get settingsSignOutTitle;

  /// No description provided for @settingsSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your local sources, library and progress stay on this device. Sign back in any time to open them again.'**
  String get settingsSignOutBody;

  /// No description provided for @settingsSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOut;

  /// No description provided for @settingsDeleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get settingsDeleteAccountTitle;

  /// No description provided for @settingsDeleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes your account and every piece of Vela data on this device: sources, library, watch history, progress, settings and onboarding. This cannot be undone.'**
  String get settingsDeleteAccountBody;

  /// No description provided for @settingsDeleteAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settingsDeleteAccountAction;

  /// No description provided for @settingsVelaUser.
  ///
  /// In en, this message translates to:
  /// **'Vela user'**
  String get settingsVelaUser;

  /// No description provided for @settingsEditName.
  ///
  /// In en, this message translates to:
  /// **'Edit display name'**
  String get settingsEditName;

  /// No description provided for @settingsDeleteRow.
  ///
  /// In en, this message translates to:
  /// **'Delete account & local data'**
  String get settingsDeleteRow;

  /// No description provided for @settingsEncryptedSync.
  ///
  /// In en, this message translates to:
  /// **'Encrypted cloud sync'**
  String get settingsEncryptedSync;

  /// No description provided for @settingsSyncBody.
  ///
  /// In en, this message translates to:
  /// **'Turns on automatically when you sign in. End-to-end encrypted — the server can\'t read your sources, library, progress or settings.'**
  String get settingsSyncBody;

  /// No description provided for @settingsSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get settingsSyncNow;

  /// No description provided for @settingsSyncTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on encrypted sync'**
  String get settingsSyncTurnOn;

  /// No description provided for @settingsNoSources.
  ///
  /// In en, this message translates to:
  /// **'No sources yet. Paste an addon manifest link to add catalogs, metadata, and streams.'**
  String get settingsNoSources;

  /// No description provided for @settingsThisAddon.
  ///
  /// In en, this message translates to:
  /// **'this addon'**
  String get settingsThisAddon;

  /// No description provided for @settingsAddSource.
  ///
  /// In en, this message translates to:
  /// **'Add source'**
  String get settingsAddSource;

  /// No description provided for @settingsAddM3u.
  ///
  /// In en, this message translates to:
  /// **'Add M3U playlist'**
  String get settingsAddM3u;

  /// No description provided for @settingsAddXtream.
  ///
  /// In en, this message translates to:
  /// **'Add Xtream account'**
  String get settingsAddXtream;

  /// No description provided for @settingsAddWebdav.
  ///
  /// In en, this message translates to:
  /// **'Add WebDAV server'**
  String get settingsAddWebdav;

  /// No description provided for @settingsAddJellyfin.
  ///
  /// In en, this message translates to:
  /// **'Add Jellyfin / Emby server'**
  String get settingsAddJellyfin;

  /// No description provided for @settingsLocalFiles.
  ///
  /// In en, this message translates to:
  /// **'Local files'**
  String get settingsLocalFiles;

  /// No description provided for @settingsLocalFilesCount.
  ///
  /// In en, this message translates to:
  /// **'Local files ({count})'**
  String settingsLocalFilesCount(int count);

  /// No description provided for @settingsAutoPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-play best source'**
  String get settingsAutoPickTitle;

  /// No description provided for @settingsAutoPickSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When you press Play, check your addons, rank the sources, and start the best one without asking.'**
  String get settingsAutoPickSubtitle;

  /// No description provided for @settingsFastStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Fast start'**
  String get settingsFastStartTitle;

  /// No description provided for @settingsFastStartSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try the top two sources at once and keep whichever starts first. Only runs when you press Play.'**
  String get settingsFastStartSubtitle;

  /// No description provided for @settingsAutoplayNextTitle.
  ///
  /// In en, this message translates to:
  /// **'Autoplay next episode'**
  String get settingsAutoplayNextTitle;

  /// No description provided for @settingsAutoplayNextSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When an episode ends, show an Up next card and start the next episode automatically after an 8-second countdown.'**
  String get settingsAutoplayNextSubtitle;

  /// No description provided for @settingsAutoSkipIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-skip intro'**
  String get settingsAutoSkipIntroTitle;

  /// No description provided for @settingsAutoSkipIntroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Jump past a saved intro range automatically for episodes of that series. Off by default — otherwise a “Skip Intro” button appears while inside the intro. Set markers per series from the player’s Intro markers button.'**
  String get settingsAutoSkipIntroSubtitle;

  /// No description provided for @settingsRelockTitle.
  ///
  /// In en, this message translates to:
  /// **'Re-lock in background'**
  String get settingsRelockTitle;

  /// No description provided for @settingsRelockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When you leave Vela and come back, ask for the PIN again if the active profile has one. Only affects PIN-locked profiles; off lets the session stay unlocked.'**
  String get settingsRelockSubtitle;

  /// No description provided for @settingsBiometricTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock with biometrics'**
  String get settingsBiometricTitle;

  /// No description provided for @settingsBiometricSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint or Face ID on this profile’s PIN lock gate and when switching to a locked profile. Off by default — your PIN always keeps working. Needs an enrolled biometric on the device.'**
  String get settingsBiometricSubtitle;

  /// No description provided for @settingsCamTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow CAM/TS rips'**
  String get settingsCamTitle;

  /// No description provided for @settingsCamSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Off by default. When off, camera recordings and telesyncs appear greyed out as unsupported in Sources.'**
  String get settingsCamSubtitle;

  /// No description provided for @settingsSubtitleAppearance.
  ///
  /// In en, this message translates to:
  /// **'Subtitle appearance'**
  String get settingsSubtitleAppearance;

  /// No description provided for @settingsTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get settingsTerms;

  /// No description provided for @settingsAcceptableUse.
  ///
  /// In en, this message translates to:
  /// **'Acceptable Use'**
  String get settingsAcceptableUse;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get settingsPrivacy;

  /// No description provided for @settingsCopyright.
  ///
  /// In en, this message translates to:
  /// **'Copyright & Takedowns'**
  String get settingsCopyright;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// No description provided for @settingsAboutBody.
  ///
  /// In en, this message translates to:
  /// **'A neutral media hub for your own sources. Nothing is preloaded and no content is hosted or provided.'**
  String get settingsAboutBody;

  /// No description provided for @settingsLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get settingsLicenses;

  /// No description provided for @settingsLegalese.
  ///
  /// In en, this message translates to:
  /// **'Vela is a neutral media player. It ships with no content or addons.'**
  String get settingsLegalese;

  /// No description provided for @settingsDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Vela does not host, sell, or provide any films, channels, addons, or credentials.\nOnly add sources you are allowed to access.'**
  String get settingsDisclaimer;

  /// No description provided for @settingsDisabledHost.
  ///
  /// In en, this message translates to:
  /// **'Disabled · {host}'**
  String settingsDisabledHost(String host);

  /// No description provided for @settingsLoadingHost.
  ///
  /// In en, this message translates to:
  /// **'Loading channels… · {host}'**
  String settingsLoadingHost(String host);

  /// No description provided for @settingsLoadFailedHost.
  ///
  /// In en, this message translates to:
  /// **'Could not load · {host}'**
  String settingsLoadFailedHost(String host);

  /// No description provided for @settingsChannelsHost.
  ///
  /// In en, this message translates to:
  /// **'{count} channels · {host}'**
  String settingsChannelsHost(int count, String host);

  /// No description provided for @settingsRemovePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Remove playlist'**
  String get settingsRemovePlaylist;

  /// No description provided for @settingsConnectFailedHost.
  ///
  /// In en, this message translates to:
  /// **'Could not connect · {host}'**
  String settingsConnectFailedHost(String host);

  /// No description provided for @settingsEditXtream.
  ///
  /// In en, this message translates to:
  /// **'Edit Xtream account'**
  String get settingsEditXtream;

  /// No description provided for @settingsRemoveXtream.
  ///
  /// In en, this message translates to:
  /// **'Remove Xtream account'**
  String get settingsRemoveXtream;

  /// No description provided for @settingsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get settingsDisabled;

  /// No description provided for @settingsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load'**
  String get settingsLoadFailed;

  /// No description provided for @settingsRemoveAddon.
  ///
  /// In en, this message translates to:
  /// **'Remove addon'**
  String get settingsRemoveAddon;

  /// No description provided for @settingsRemoveMediaServer.
  ///
  /// In en, this message translates to:
  /// **'Remove media server'**
  String get settingsRemoveMediaServer;

  /// No description provided for @settingsDisabledServer.
  ///
  /// In en, this message translates to:
  /// **'Disabled · {label} · {host}'**
  String settingsDisabledServer(String label, String host);

  /// No description provided for @settingsQualityBest.
  ///
  /// In en, this message translates to:
  /// **'Best available'**
  String get settingsQualityBest;

  /// No description provided for @settingsQuality1080.
  ///
  /// In en, this message translates to:
  /// **'Up to 1080p'**
  String get settingsQuality1080;

  /// No description provided for @settingsQuality720.
  ///
  /// In en, this message translates to:
  /// **'Up to 720p'**
  String get settingsQuality720;

  /// No description provided for @settingsPreferredQuality.
  ///
  /// In en, this message translates to:
  /// **'Preferred quality'**
  String get settingsPreferredQuality;

  /// No description provided for @settingsPreferredQualityBody.
  ///
  /// In en, this message translates to:
  /// **'Auto-pick prefers sources at or below this. Higher-quality sources stay available to pick manually in Sources.'**
  String get settingsPreferredQualityBody;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your shelf is empty'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Vela ships with nothing inside. Add your own addon link or playlist to start building your library.'**
  String get homeEmptyBody;

  /// No description provided for @homeAddSource.
  ///
  /// In en, this message translates to:
  /// **'Add a source'**
  String get homeAddSource;

  /// No description provided for @homeLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your sources…'**
  String get homeLoading;

  /// No description provided for @homeLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your sources'**
  String get homeLoadFailedTitle;

  /// No description provided for @homeLoadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Your addons did not respond, or they did not offer any catalogs.'**
  String get homeLoadFailedBody;

  /// No description provided for @homeTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get homeTryAgain;

  /// No description provided for @homeFeatured.
  ///
  /// In en, this message translates to:
  /// **'FEATURED'**
  String get homeFeatured;

  /// No description provided for @homeContinueWatchingBadge.
  ///
  /// In en, this message translates to:
  /// **'CONTINUE WATCHING'**
  String get homeContinueWatchingBadge;

  /// No description provided for @homeFromYourLibrary.
  ///
  /// In en, this message translates to:
  /// **'FROM YOUR LIBRARY'**
  String get homeFromYourLibrary;

  /// No description provided for @homeContinueWatching.
  ///
  /// In en, this message translates to:
  /// **'Continue Watching'**
  String get homeContinueWatching;

  /// No description provided for @homeYourLibrary.
  ///
  /// In en, this message translates to:
  /// **'Your Library'**
  String get homeYourLibrary;

  /// No description provided for @homeTitlesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} titles'**
  String homeTitlesCount(int count);

  /// No description provided for @homeOnThisDevice.
  ///
  /// In en, this message translates to:
  /// **'{count} on this device'**
  String homeOnThisDevice(int count);

  /// No description provided for @homeAllSectionsHidden.
  ///
  /// In en, this message translates to:
  /// **'All Home sections are hidden'**
  String get homeAllSectionsHidden;

  /// No description provided for @homeAllSectionsHiddenBody.
  ///
  /// In en, this message translates to:
  /// **'Turn sections back on or reorder them in Customize home.'**
  String get homeAllSectionsHiddenBody;

  /// No description provided for @homeCustomize.
  ///
  /// In en, this message translates to:
  /// **'Customize home'**
  String get homeCustomize;

  /// No description provided for @homeRemoveFromCwQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove from Continue Watching?'**
  String get homeRemoveFromCwQuestion;

  /// No description provided for @homeRemoveFromCw.
  ///
  /// In en, this message translates to:
  /// **'Remove from Continue Watching'**
  String get homeRemoveFromCw;

  /// No description provided for @homeSwitchProfile.
  ///
  /// In en, this message translates to:
  /// **'Switch profile'**
  String get homeSwitchProfile;

  /// No description provided for @homeMoreInfo.
  ///
  /// In en, this message translates to:
  /// **'More info'**
  String get homeMoreInfo;

  /// No description provided for @libraryClearHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear history?'**
  String get libraryClearHistoryTitle;

  /// No description provided for @libraryClearHistoryBody.
  ///
  /// In en, this message translates to:
  /// **'This removes your watch history and Continue Watching from this device. Your library stays.'**
  String get libraryClearHistoryBody;

  /// No description provided for @librarySavedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} saved'**
  String librarySavedCount(int count);

  /// No description provided for @libraryWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Watchlist'**
  String get libraryWatchlist;

  /// No description provided for @libraryEmptyWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet. Open any title and tap Library to keep it here.'**
  String get libraryEmptyWatchlist;

  /// No description provided for @libraryHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get libraryHistory;

  /// No description provided for @libraryEmptyHistory.
  ///
  /// In en, this message translates to:
  /// **'Movies and episodes you play will show up here with where you stopped.'**
  String get libraryEmptyHistory;

  /// No description provided for @libraryFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get libraryFinished;

  /// No description provided for @libraryRemoveFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Remove from library'**
  String get libraryRemoveFromLibrary;

  /// No description provided for @libraryRemoveFromHistory.
  ///
  /// In en, this message translates to:
  /// **'Remove from history'**
  String get libraryRemoveFromHistory;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search movies, series…'**
  String get searchHint;

  /// No description provided for @searchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Search your sources'**
  String get searchEmptyTitle;

  /// No description provided for @searchEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Look through the catalogs your addons provide, plus titles already in your library.'**
  String get searchEmptyBody;

  /// No description provided for @searchSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching your addons…'**
  String get searchSearching;

  /// No description provided for @searchNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get searchNoMatches;

  /// No description provided for @searchNoMatchSources.
  ///
  /// In en, this message translates to:
  /// **'Nothing matched \"{query}\" in your sources.'**
  String searchNoMatchSources(String query);

  /// No description provided for @searchNoMatchLocal.
  ///
  /// In en, this message translates to:
  /// **'Nothing in your loaded catalogs or library matched \"{query}\". Add an addon with search support for online search.'**
  String searchNoMatchLocal(String query);

  /// No description provided for @detailChooseSourceTooltip.
  ///
  /// In en, this message translates to:
  /// **'Choose a source'**
  String get detailChooseSourceTooltip;

  /// No description provided for @detailChooseSource.
  ///
  /// In en, this message translates to:
  /// **'Choose source'**
  String get detailChooseSource;

  /// No description provided for @detailChooseSourceEpisode.
  ///
  /// In en, this message translates to:
  /// **'Choose source for this episode'**
  String get detailChooseSourceEpisode;

  /// No description provided for @detailCast.
  ///
  /// In en, this message translates to:
  /// **'Cast: {names}'**
  String detailCast(String names);

  /// No description provided for @detailEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get detailEpisodes;

  /// No description provided for @detailSeason.
  ///
  /// In en, this message translates to:
  /// **'Season {season}'**
  String detailSeason(int season);

  /// No description provided for @liveWatchChannel.
  ///
  /// In en, this message translates to:
  /// **'Watch channel'**
  String get liveWatchChannel;

  /// No description provided for @liveSourcePlaylistOne.
  ///
  /// In en, this message translates to:
  /// **'1 playlist'**
  String get liveSourcePlaylistOne;

  /// No description provided for @liveSourcePlaylistMany.
  ///
  /// In en, this message translates to:
  /// **'{count} playlists'**
  String liveSourcePlaylistMany(int count);

  /// No description provided for @liveSourceAccountOne.
  ///
  /// In en, this message translates to:
  /// **'1 account'**
  String get liveSourceAccountOne;

  /// No description provided for @liveSourceAccountMany.
  ///
  /// In en, this message translates to:
  /// **'{count} accounts'**
  String liveSourceAccountMany(int count);

  /// No description provided for @liveChannelsNoSources.
  ///
  /// In en, this message translates to:
  /// **'{count} channels · no active sources'**
  String liveChannelsNoSources(int count);

  /// No description provided for @liveChannelsWith.
  ///
  /// In en, this message translates to:
  /// **'{count} channels · {parts}'**
  String liveChannelsWith(int count, String parts);

  /// No description provided for @liveOwnChannelsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your own M3U or Xtream channels'**
  String get liveOwnChannelsSubtitle;

  /// No description provided for @liveChannelList.
  ///
  /// In en, this message translates to:
  /// **'Channel list'**
  String get liveChannelList;

  /// No description provided for @liveTvGuide.
  ///
  /// In en, this message translates to:
  /// **'TV guide'**
  String get liveTvGuide;

  /// No description provided for @liveCloseSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get liveCloseSearch;

  /// No description provided for @liveSearchChannels.
  ///
  /// In en, this message translates to:
  /// **'Search channels'**
  String get liveSearchChannels;

  /// No description provided for @liveAddSource.
  ///
  /// In en, this message translates to:
  /// **'Add live source'**
  String get liveAddSource;

  /// No description provided for @liveSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search channels or groups…'**
  String get liveSearchHint;

  /// No description provided for @liveNoSourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'No live sources yet'**
  String get liveNoSourcesTitle;

  /// No description provided for @liveNoSourcesBody.
  ///
  /// In en, this message translates to:
  /// **'Add your own M3U playlist or Xtream-compatible account to watch channels here. Vela ships with no channels.'**
  String get liveNoSourcesBody;

  /// No description provided for @liveLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading live sources…'**
  String get liveLoading;

  /// No description provided for @liveLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your live sources'**
  String get liveLoadFailedTitle;

  /// No description provided for @liveLoadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Your playlists and accounts did not return any channels.'**
  String get liveLoadFailedBody;

  /// No description provided for @liveNoFavourites.
  ///
  /// In en, this message translates to:
  /// **'No favourites yet'**
  String get liveNoFavourites;

  /// No description provided for @liveNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No channels match'**
  String get liveNoMatches;

  /// No description provided for @liveNoGroupChannels.
  ///
  /// In en, this message translates to:
  /// **'No channels in this group'**
  String get liveNoGroupChannels;

  /// No description provided for @liveNoFavouritesBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the star on any channel to pin it here.'**
  String get liveNoFavouritesBody;

  /// No description provided for @liveNoMatchesBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different channel or group name.'**
  String get liveNoMatchesBody;

  /// No description provided for @liveNoGroupBody.
  ///
  /// In en, this message translates to:
  /// **'Pick another group above.'**
  String get liveNoGroupBody;

  /// No description provided for @liveAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get liveAll;

  /// No description provided for @liveFavourites.
  ///
  /// In en, this message translates to:
  /// **'★ Favourites'**
  String get liveFavourites;

  /// No description provided for @liveNow.
  ///
  /// In en, this message translates to:
  /// **'Now · {title}'**
  String liveNow(String title);

  /// No description provided for @liveNext.
  ///
  /// In en, this message translates to:
  /// **'Next · {title}'**
  String liveNext(String title);

  /// No description provided for @liveNoMoreListings.
  ///
  /// In en, this message translates to:
  /// **'No more listings'**
  String get liveNoMoreListings;

  /// No description provided for @liveRemoveFav.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get liveRemoveFav;

  /// No description provided for @liveAddFav.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get liveAddFav;

  /// No description provided for @liveLoadingGuide.
  ///
  /// In en, this message translates to:
  /// **'Loading guide…'**
  String get liveLoadingGuide;

  /// No description provided for @liveNoGuideData.
  ///
  /// In en, this message translates to:
  /// **'No guide data'**
  String get liveNoGuideData;

  /// No description provided for @liveNoGuideBody.
  ///
  /// In en, this message translates to:
  /// **'Add an XMLTV / EPG link to your playlist to see Now & Next and the TV guide.'**
  String get liveNoGuideBody;

  /// No description provided for @liveGuide.
  ///
  /// In en, this message translates to:
  /// **'Guide'**
  String get liveGuide;

  /// No description provided for @liveNoListings.
  ///
  /// In en, this message translates to:
  /// **'No listings'**
  String get liveNoListings;

  /// No description provided for @playerNoSourceStarted.
  ///
  /// In en, this message translates to:
  /// **'None of the sources could start playing. They may be offline or in an unsupported format.'**
  String get playerNoSourceStarted;

  /// No description provided for @playerMuted.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get playerMuted;

  /// No description provided for @playerSoundOn.
  ///
  /// In en, this message translates to:
  /// **'Sound on'**
  String get playerSoundOn;

  /// No description provided for @playerPipUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Picture-in-Picture isn’t available right now.'**
  String get playerPipUnavailable;

  /// No description provided for @playerNoExternalApp.
  ///
  /// In en, this message translates to:
  /// **'No app available to open this stream.'**
  String get playerNoExternalApp;

  /// No description provided for @playerAudioTrackPicked.
  ///
  /// In en, this message translates to:
  /// **'Audio track: {picked}'**
  String playerAudioTrackPicked(String picked);

  /// No description provided for @playerIntroStartSet.
  ///
  /// In en, this message translates to:
  /// **'Intro start set at {time}. Play to where the intro ends, then choose Set intro end here.'**
  String playerIntroStartSet(String time);

  /// No description provided for @playerIntroSetStartFirst.
  ///
  /// In en, this message translates to:
  /// **'Set the intro start first, then move past it.'**
  String get playerIntroSetStartFirst;

  /// No description provided for @playerIntroSaved.
  ///
  /// In en, this message translates to:
  /// **'Intro marker saved ({start} – {end}).'**
  String playerIntroSaved(String start, String end);

  /// No description provided for @playerIntroCleared.
  ///
  /// In en, this message translates to:
  /// **'Intro marker cleared.'**
  String get playerIntroCleared;

  /// No description provided for @playerSleepTimer.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get playerSleepTimer;

  /// No description provided for @playerSleepSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Stop playback after a set time, or pause at the end of this episode.'**
  String get playerSleepSubtitle;

  /// No description provided for @commonOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get commonOff;

  /// No description provided for @playerMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} minutes'**
  String playerMinutes(int count);

  /// No description provided for @playerEndOfEpisode.
  ///
  /// In en, this message translates to:
  /// **'End of episode'**
  String get playerEndOfEpisode;

  /// No description provided for @playerPlaybackSpeed.
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get playerPlaybackSpeed;

  /// No description provided for @playerSpeedSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Applies to video and audio, and carries over to the next episode in this player.'**
  String get playerSpeedSheetSubtitle;

  /// No description provided for @playerNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get playerNormal;

  /// No description provided for @playerSpeedCantChange.
  ///
  /// In en, this message translates to:
  /// **'This player can’t change speed for this video.'**
  String get playerSpeedCantChange;

  /// No description provided for @playerSubtitleNoLines.
  ///
  /// In en, this message translates to:
  /// **'That subtitle file had no readable lines.'**
  String get playerSubtitleNoLines;

  /// No description provided for @playerSubtitleLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load that subtitle file.'**
  String get playerSubtitleLoadFailed;

  /// No description provided for @playerFindingSource.
  ///
  /// In en, this message translates to:
  /// **'Finding the best source…'**
  String get playerFindingSource;

  /// No description provided for @playerNoPlayableMessage.
  ///
  /// In en, this message translates to:
  /// **'None of your addons returned a playable source for this title. Torrent-only sources are not supported.'**
  String get playerNoPlayableMessage;

  /// No description provided for @playerStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while starting playback.'**
  String get playerStartFailed;

  /// No description provided for @playerNoSourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'No playable sources'**
  String get playerNoSourcesTitle;

  /// No description provided for @playerCantPlayTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t play that'**
  String get playerCantPlayTitle;

  /// No description provided for @playerTriedSources.
  ///
  /// In en, this message translates to:
  /// **'Tried {count} source(s).'**
  String playerTriedSources(int count);

  /// No description provided for @playerAutoPlayingIn.
  ///
  /// In en, this message translates to:
  /// **'Playing automatically in {seconds}s'**
  String playerAutoPlayingIn(int seconds);

  /// No description provided for @playerSleepEndedTapNext.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer ended · tap Play next when ready'**
  String get playerSleepEndedTapNext;

  /// No description provided for @playerAutoplayOff.
  ///
  /// In en, this message translates to:
  /// **'Autoplay next episode is off'**
  String get playerAutoplayOff;

  /// No description provided for @playerReadyNext.
  ///
  /// In en, this message translates to:
  /// **'Ready for the next episode'**
  String get playerReadyNext;

  /// No description provided for @playerPickSourceToContinue.
  ///
  /// In en, this message translates to:
  /// **'Pick a source to continue'**
  String get playerPickSourceToContinue;

  /// No description provided for @playerUpNext.
  ///
  /// In en, this message translates to:
  /// **'UP NEXT'**
  String get playerUpNext;

  /// No description provided for @playerPlayNow.
  ///
  /// In en, this message translates to:
  /// **'Play now'**
  String get playerPlayNow;

  /// No description provided for @playerPlayNext.
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get playerPlayNext;

  /// No description provided for @playerResumedFrom.
  ///
  /// In en, this message translates to:
  /// **'Resumed from {time}'**
  String playerResumedFrom(String time);

  /// No description provided for @playerSkipIntro.
  ///
  /// In en, this message translates to:
  /// **'Skip Intro'**
  String get playerSkipIntro;

  /// No description provided for @playerNextTitle.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String playerNextTitle(String title);

  /// No description provided for @playerSleepEndedPaused.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer ended · playback paused'**
  String get playerSleepEndedPaused;

  /// No description provided for @playerPrevChannel.
  ///
  /// In en, this message translates to:
  /// **'Previous channel'**
  String get playerPrevChannel;

  /// No description provided for @playerNextChannel.
  ///
  /// In en, this message translates to:
  /// **'Next channel'**
  String get playerNextChannel;

  /// No description provided for @playerChannelGuide.
  ///
  /// In en, this message translates to:
  /// **'Channel guide'**
  String get playerChannelGuide;

  /// No description provided for @playerSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get playerSubtitles;

  /// No description provided for @playerSubtitlesWith.
  ///
  /// In en, this message translates to:
  /// **'Subtitles · {lang}'**
  String playerSubtitlesWith(String lang);

  /// No description provided for @playerIntroMarkers.
  ///
  /// In en, this message translates to:
  /// **'Intro markers'**
  String get playerIntroMarkers;

  /// No description provided for @playerSleepEndOfEpisodeChip.
  ///
  /// In en, this message translates to:
  /// **'Sleep: end of episode'**
  String get playerSleepEndOfEpisodeChip;

  /// No description provided for @playerSleepChip.
  ///
  /// In en, this message translates to:
  /// **'Sleep {time}'**
  String playerSleepChip(String time);

  /// No description provided for @playerLiveBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get playerLiveBadge;

  /// No description provided for @playerNowNextBoth.
  ///
  /// In en, this message translates to:
  /// **'Now · {now}   Next · {next}'**
  String playerNowNextBoth(String now, String next);

  /// No description provided for @playerBack10.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get playerBack10;

  /// No description provided for @playerForward10.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get playerForward10;

  /// No description provided for @playerPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get playerPause;

  /// No description provided for @playerPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playerPlay;

  /// No description provided for @playerMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More playback options'**
  String get playerMoreOptions;

  /// No description provided for @playerFromYourAddons.
  ///
  /// In en, this message translates to:
  /// **'from your addons'**
  String get playerFromYourAddons;

  /// No description provided for @playerNoSubtitleTracks.
  ///
  /// In en, this message translates to:
  /// **'No subtitle addons returned tracks for this title. Add a subtitle addon to see languages here.'**
  String get playerNoSubtitleTracks;

  /// No description provided for @playerPlaybackOptions.
  ///
  /// In en, this message translates to:
  /// **'Playback options'**
  String get playerPlaybackOptions;

  /// No description provided for @playerMoreWays.
  ///
  /// In en, this message translates to:
  /// **'More ways to watch and listen.'**
  String get playerMoreWays;

  /// No description provided for @playerAudioTrack.
  ///
  /// In en, this message translates to:
  /// **'Audio track'**
  String get playerAudioTrack;

  /// No description provided for @playerChooseAudioLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose the audio language'**
  String get playerChooseAudioLanguage;

  /// No description provided for @playerPip.
  ///
  /// In en, this message translates to:
  /// **'Picture-in-Picture'**
  String get playerPip;

  /// No description provided for @playerPipSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep watching in a small floating window'**
  String get playerPipSubtitle;

  /// No description provided for @playerPlayInAnotherApp.
  ///
  /// In en, this message translates to:
  /// **'Play in another app'**
  String get playerPlayInAnotherApp;

  /// No description provided for @playerHandToExternal.
  ///
  /// In en, this message translates to:
  /// **'Hand this stream to an external player'**
  String get playerHandToExternal;

  /// No description provided for @playerOnlyNetworkStreams.
  ///
  /// In en, this message translates to:
  /// **'Only available for network streams'**
  String get playerOnlyNetworkStreams;

  /// No description provided for @playerKeyboardHint.
  ///
  /// In en, this message translates to:
  /// **'Keyboard: Space play/pause · ←/→ seek 10s · M mute · Esc back'**
  String get playerKeyboardHint;

  /// No description provided for @playerAudioUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Audio track selection isn’t supported on this device.'**
  String get playerAudioUnsupported;

  /// No description provided for @playerAudioReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read the audio tracks for this stream.'**
  String get playerAudioReadFailed;

  /// No description provided for @playerAudioSwitchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t switch to that audio track.'**
  String get playerAudioSwitchFailed;

  /// No description provided for @playerAudioSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the language or mix to play. Options come from the stream itself.'**
  String get playerAudioSheetSubtitle;

  /// No description provided for @playerNoAudioTracks.
  ///
  /// In en, this message translates to:
  /// **'No selectable audio tracks for this stream.'**
  String get playerNoAudioTracks;

  /// No description provided for @playerIntroSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Save one intro range per series; every episode uses it to offer Skip Intro (or skip automatically if enabled in Settings → Playback).'**
  String get playerIntroSheetBody;

  /// No description provided for @playerIntroNoSaved.
  ///
  /// In en, this message translates to:
  /// **'No saved intro for this series yet.'**
  String get playerIntroNoSaved;

  /// No description provided for @playerIntroSavedRange.
  ///
  /// In en, this message translates to:
  /// **'Saved intro: {start} – {end}'**
  String playerIntroSavedRange(String start, String end);

  /// No description provided for @playerIntroPending.
  ///
  /// In en, this message translates to:
  /// **'Pending start: {time} · play to the end of the intro, then set the end.'**
  String playerIntroPending(String time);

  /// No description provided for @playerCurrentPosition.
  ///
  /// In en, this message translates to:
  /// **'Current position: {time}'**
  String playerCurrentPosition(String time);

  /// No description provided for @playerSetIntroStart.
  ///
  /// In en, this message translates to:
  /// **'Set intro start here'**
  String get playerSetIntroStart;

  /// No description provided for @playerMarksStart.
  ///
  /// In en, this message translates to:
  /// **'Marks {time} as the intro start'**
  String playerMarksStart(String time);

  /// No description provided for @playerSetIntroEnd.
  ///
  /// In en, this message translates to:
  /// **'Set intro end here'**
  String get playerSetIntroEnd;

  /// No description provided for @playerSetStartFirst.
  ///
  /// In en, this message translates to:
  /// **'Set the start first'**
  String get playerSetStartFirst;

  /// No description provided for @playerSavesRange.
  ///
  /// In en, this message translates to:
  /// **'Saves {start} – {end} for this series'**
  String playerSavesRange(String start, String end);

  /// No description provided for @playerMovePastStart.
  ///
  /// In en, this message translates to:
  /// **'Move a little past the start first'**
  String get playerMovePastStart;

  /// No description provided for @playerClearIntro.
  ///
  /// In en, this message translates to:
  /// **'Clear intro markers'**
  String get playerClearIntro;

  /// No description provided for @playerClearIntroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Removes the saved range and any pending start'**
  String get playerClearIntroSubtitle;

  /// No description provided for @playerGuideChannels.
  ///
  /// In en, this message translates to:
  /// **'{count} channels'**
  String playerGuideChannels(int count);

  /// No description provided for @playerGuideSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Type a channel number or name'**
  String get playerGuideSearchHint;

  /// No description provided for @playerGuideNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No channels match that number or name.'**
  String get playerGuideNoMatch;

  /// No description provided for @settingsAudioLanguage.
  ///
  /// In en, this message translates to:
  /// **'Preferred audio language'**
  String get settingsAudioLanguage;

  /// No description provided for @settingsAudioLanguageBody.
  ///
  /// In en, this message translates to:
  /// **'Auto-pick prefers sources and audio tracks in this language. If the current source doesn\'t have it, the player can try other sources.'**
  String get settingsAudioLanguageBody;

  /// No description provided for @audioLanguageAny.
  ///
  /// In en, this message translates to:
  /// **'Any language'**
  String get audioLanguageAny;

  /// No description provided for @audioLanguageSheetNote.
  ///
  /// In en, this message translates to:
  /// **'You can always change the audio track from the player.'**
  String get audioLanguageSheetNote;

  /// No description provided for @settingsPreferLighter.
  ///
  /// In en, this message translates to:
  /// **'Play lighter streams first'**
  String get settingsPreferLighter;

  /// No description provided for @settingsPreferLighterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-pick tries the lightest source first (smaller file / lower resolution) for faster starts and less data. The source list still shows quality order.'**
  String get settingsPreferLighterSubtitle;

  /// No description provided for @playerChangeSource.
  ///
  /// In en, this message translates to:
  /// **'Change source'**
  String get playerChangeSource;

  /// No description provided for @playerSourcesSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get playerSourcesSheetTitle;

  /// No description provided for @playerSourcesSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ordered by quality. Pick a provider or a source to play.'**
  String get playerSourcesSheetSubtitle;

  /// No description provided for @playerAllProviders.
  ///
  /// In en, this message translates to:
  /// **'All providers'**
  String get playerAllProviders;

  /// No description provided for @playerCurrentSource.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get playerCurrentSource;

  /// No description provided for @playerSourceSwitchFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not play that source. Keeping the current one.'**
  String get playerSourceSwitchFailed;

  /// No description provided for @playerSourceSwitched.
  ///
  /// In en, this message translates to:
  /// **'Playing from {provider}'**
  String playerSourceSwitched(String provider);

  /// No description provided for @playerBrightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get playerBrightness;

  /// No description provided for @playerVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get playerVolume;

  /// No description provided for @playerRotateLandscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get playerRotateLandscape;

  /// No description provided for @playerRotatePortrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get playerRotatePortrait;

  /// No description provided for @playerAudioAutoSelected.
  ///
  /// In en, this message translates to:
  /// **'Audio: {label}'**
  String playerAudioAutoSelected(String label);

  /// No description provided for @playerSearchingAudioLanguage.
  ///
  /// In en, this message translates to:
  /// **'Looking for audio in {language} on other sources…'**
  String playerSearchingAudioLanguage(String language);

  /// No description provided for @playerAudioFoundOnSource.
  ///
  /// In en, this message translates to:
  /// **'Audio: {label} · {provider}'**
  String playerAudioFoundOnSource(String label, String provider);

  /// No description provided for @playerAudioLanguageNotFound.
  ///
  /// In en, this message translates to:
  /// **'No audio in {language} on any source. Using the current source.'**
  String playerAudioLanguageNotFound(String language);

  /// No description provided for @playerLanguageMulti.
  ///
  /// In en, this message translates to:
  /// **'Multi'**
  String get playerLanguageMulti;

  /// No description provided for @playerSeekBackFeedback.
  ///
  /// In en, this message translates to:
  /// **'−10 s'**
  String get playerSeekBackFeedback;

  /// No description provided for @playerSeekForwardFeedback.
  ///
  /// In en, this message translates to:
  /// **'+10 s'**
  String get playerSeekForwardFeedback;

  /// No description provided for @playerSpeedBoostLabel.
  ///
  /// In en, this message translates to:
  /// **'2×'**
  String get playerSpeedBoostLabel;

  /// No description provided for @playerAudioLanguagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Audio language'**
  String get playerAudioLanguagesTitle;

  /// No description provided for @playerAudioLanguagesHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a language. If this source doesn\'t have it, Vela looks in other sources.'**
  String get playerAudioLanguagesHint;

  /// No description provided for @playerOtherSourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'Other sources'**
  String get playerOtherSourcesTitle;

  /// No description provided for @playerVideoSize.
  ///
  /// In en, this message translates to:
  /// **'Video size'**
  String get playerVideoSize;

  /// No description provided for @playerVideoSizeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How the video fits the screen.'**
  String get playerVideoSizeSubtitle;

  /// No description provided for @playerSizeFit.
  ///
  /// In en, this message translates to:
  /// **'Fit screen'**
  String get playerSizeFit;

  /// No description provided for @playerSizeFitDesc.
  ///
  /// In en, this message translates to:
  /// **'Show the whole video with its original shape.'**
  String get playerSizeFitDesc;

  /// No description provided for @playerSizeFill.
  ///
  /// In en, this message translates to:
  /// **'Fill screen'**
  String get playerSizeFill;

  /// No description provided for @playerSizeFillDesc.
  ///
  /// In en, this message translates to:
  /// **'Fill the screen and crop the edges.'**
  String get playerSizeFillDesc;

  /// No description provided for @playerSizeStretch.
  ///
  /// In en, this message translates to:
  /// **'Stretch'**
  String get playerSizeStretch;

  /// No description provided for @playerSizeStretchDesc.
  ///
  /// In en, this message translates to:
  /// **'Fill the screen and stretch the picture.'**
  String get playerSizeStretchDesc;

  /// No description provided for @playerSize16x9.
  ///
  /// In en, this message translates to:
  /// **'16:9'**
  String get playerSize16x9;

  /// No description provided for @playerSize16x9Desc.
  ///
  /// In en, this message translates to:
  /// **'Force widescreen shape.'**
  String get playerSize16x9Desc;

  /// No description provided for @playerSize4x3.
  ///
  /// In en, this message translates to:
  /// **'4:3'**
  String get playerSize4x3;

  /// No description provided for @playerSize4x3Desc.
  ///
  /// In en, this message translates to:
  /// **'Force classic TV shape.'**
  String get playerSize4x3Desc;

  /// No description provided for @playerSizeOriginal.
  ///
  /// In en, this message translates to:
  /// **'100%'**
  String get playerSizeOriginal;

  /// No description provided for @playerSizeOriginalDesc.
  ///
  /// In en, this message translates to:
  /// **'Original pixel size (1:1).'**
  String get playerSizeOriginalDesc;

  /// No description provided for @playerVideoSizePicked.
  ///
  /// In en, this message translates to:
  /// **'Video size: {label}'**
  String playerVideoSizePicked(String label);

  /// No description provided for @authTabSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authTabSignIn;

  /// No description provided for @authTabSignUp.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get authTabSignUp;

  /// No description provided for @authGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as guest'**
  String get authGuest;

  /// No description provided for @authGuestHint.
  ///
  /// In en, this message translates to:
  /// **'No account needed. Your sources and progress stay on this device until you create an account or sign in.'**
  String get authGuestHint;

  /// No description provided for @authSignInNewDeviceHint.
  ///
  /// In en, this message translates to:
  /// **'New device? Sign in with the same email and password as your other device to restore your encrypted backup. If this email has no backup yet, Sign in creates the account on this phone and uploads your data as the first backup. Forgot your password? Tap Forgot password to get a reset code by email.'**
  String get authSignInNewDeviceHint;

  /// No description provided for @authErrSyncUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the sync server. Check your connection and try again.'**
  String get authErrSyncUnreachable;

  /// No description provided for @authErrCloudDamaged.
  ///
  /// In en, this message translates to:
  /// **'Cloud data is damaged or not in a Vela sync format.'**
  String get authErrCloudDamaged;

  /// No description provided for @settingsGuestTitle.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get settingsGuestTitle;

  /// No description provided for @settingsGuestSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Local to this device · not synced'**
  String get settingsGuestSubtitle;

  /// No description provided for @settingsGuestSyncBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create an account to turn on end-to-end encrypted sync. Your sources, library, progress and settings stay on this device and become your first encrypted backup when you create an account.'**
  String get settingsGuestSyncBody;

  /// No description provided for @settingsRemoveAccount.
  ///
  /// In en, this message translates to:
  /// **'Remove account from this device'**
  String get settingsRemoveAccount;

  /// No description provided for @settingsRemoveAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove account from this phone?'**
  String get settingsRemoveAccountTitle;

  /// No description provided for @settingsRemoveAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Your account and local data are removed from this phone. Your encrypted cloud backup stays, so you can sign in again later or create a new account with a different email.'**
  String get settingsRemoveAccountBody;

  /// No description provided for @settingsRemoveAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get settingsRemoveAccountAction;

  /// No description provided for @authReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Create a new account on this phone?'**
  String get authReplaceTitle;

  /// No description provided for @authReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'This phone already has an account ({email}). Continuing removes it and its local data from this phone, then creates your new account. Its encrypted cloud backup stays, so you can sign in to it again later.'**
  String authReplaceBody(String email);

  /// No description provided for @authReplaceAction.
  ///
  /// In en, this message translates to:
  /// **'Remove & create'**
  String get authReplaceAction;

  /// No description provided for @resetEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetEmailTitle;

  /// No description provided for @resetEmailBody.
  ///
  /// In en, this message translates to:
  /// **'Enter your account email and we\'ll send you a 6-digit confirmation code. After confirming it you can set a new password; your encrypted cloud backup is then re-uploaded under the new password.'**
  String get resetEmailBody;

  /// No description provided for @resetEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get resetEmailLabel;

  /// No description provided for @resetSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get resetSendCode;

  /// No description provided for @resetSendingCode.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get resetSendingCode;

  /// No description provided for @resetCodeSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {email}. Enter it below with your new password.'**
  String resetCodeSent(String email);

  /// No description provided for @resetCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get resetCodeLabel;

  /// No description provided for @resetCodeRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code from the email.'**
  String get resetCodeRequired;

  /// No description provided for @resetDevCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Dev email mode · code: {code}'**
  String resetDevCodeHint(String code);

  /// No description provided for @resetErrRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many reset emails requested. Wait a few minutes and try again.'**
  String get resetErrRateLimited;

  /// No description provided for @resetErrNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Email reset is not available right now.'**
  String get resetErrNotAvailable;

  /// No description provided for @resetErrEmailFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the email. Try again later.'**
  String get resetErrEmailFailed;

  /// No description provided for @resetErrWrongCode.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong. Check the email and try again.'**
  String get resetErrWrongCode;

  /// No description provided for @resetErrCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Request a new code.'**
  String get resetErrCodeExpired;

  /// No description provided for @resetErrTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes. Request a new code.'**
  String get resetErrTooMany;

  /// No description provided for @resetErrSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'The reset session expired. Request a new code.'**
  String get resetErrSessionExpired;

  /// No description provided for @resetChangeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get resetChangeEmail;

  /// No description provided for @playerDesktopUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Video playback isn\'t available on Windows yet. Sign in, sync, sources and library still work.'**
  String get playerDesktopUnsupported;

  /// No description provided for @srcAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a source'**
  String get srcAddTitle;

  /// No description provided for @srcAddSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Paste a Stremio-compatible addon manifest link.'**
  String get srcAddSubtitle;

  /// No description provided for @srcAddRights.
  ///
  /// In en, this message translates to:
  /// **'I own, or am authorized to access, the sources I add with this addon.'**
  String get srcAddRights;

  /// No description provided for @srcAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add source'**
  String get srcAddButton;

  /// No description provided for @srcAddFooter.
  ///
  /// In en, this message translates to:
  /// **'Vela ships with no addons or content. Only add what you are allowed to use.'**
  String get srcAddFooter;

  /// No description provided for @srcAddErrRights.
  ///
  /// In en, this message translates to:
  /// **'Please confirm you are allowed to use the sources you add.'**
  String get srcAddErrRights;

  /// No description provided for @srcAddErrUrl.
  ///
  /// In en, this message translates to:
  /// **'Paste an addon manifest link first.'**
  String get srcAddErrUrl;

  /// No description provided for @srcAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add that addon. Check the link and try again.'**
  String get srcAddFailed;

  /// No description provided for @plTitle.
  ///
  /// In en, this message translates to:
  /// **'Add M3U playlist'**
  String get plTitle;

  /// No description provided for @plSubtitleLocal.
  ///
  /// In en, this message translates to:
  /// **'Paste M3U text or choose a local .m3u/.m3u8 file — channels stay on this device.'**
  String get plSubtitleLocal;

  /// No description provided for @plSubtitleLink.
  ///
  /// In en, this message translates to:
  /// **'Add a playlist link — channels stay on this device.'**
  String get plSubtitleLink;

  /// No description provided for @plTabLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get plTabLink;

  /// No description provided for @plTabLocal.
  ///
  /// In en, this message translates to:
  /// **'Local file or text'**
  String get plTabLocal;

  /// No description provided for @plNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get plNameHint;

  /// No description provided for @plPickFile.
  ///
  /// In en, this message translates to:
  /// **'Choose .m3u / .m3u8 file'**
  String get plPickFile;

  /// No description provided for @plEpgHint.
  ///
  /// In en, this message translates to:
  /// **'EPG / XMLTV link (optional)'**
  String get plEpgHint;

  /// No description provided for @plEpgHelper.
  ///
  /// In en, this message translates to:
  /// **'Adds Now & Next and the TV guide. Taken from the playlist header if left empty.'**
  String get plEpgHelper;

  /// No description provided for @plRights.
  ///
  /// In en, this message translates to:
  /// **'I own, or am authorized to access, the channels in this playlist.'**
  String get plRights;

  /// No description provided for @plButton.
  ///
  /// In en, this message translates to:
  /// **'Add playlist'**
  String get plButton;

  /// No description provided for @plFooter.
  ///
  /// In en, this message translates to:
  /// **'Vela ships with no channels or playlists. Only add playlists you are allowed to use.'**
  String get plFooter;

  /// No description provided for @plErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That playlist file is too large (max 2 MB).'**
  String get plErrTooLarge;

  /// No description provided for @plErrRead.
  ///
  /// In en, this message translates to:
  /// **'Could not read that file.'**
  String get plErrRead;

  /// No description provided for @plErrRights.
  ///
  /// In en, this message translates to:
  /// **'Please confirm you are allowed to use this playlist.'**
  String get plErrRights;

  /// No description provided for @plErrEmptyLocal.
  ///
  /// In en, this message translates to:
  /// **'Paste an M3U playlist or choose a local .m3u file first.'**
  String get plErrEmptyLocal;

  /// No description provided for @plErrEmptyLink.
  ///
  /// In en, this message translates to:
  /// **'Paste an M3U playlist link first.'**
  String get plErrEmptyLink;

  /// No description provided for @plErrFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add that playlist. Check the link and try again.'**
  String get plErrFailed;

  /// No description provided for @spTitle.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get spTitle;

  /// No description provided for @spRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh sources'**
  String get spRefresh;

  /// No description provided for @spClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get spClose;

  /// No description provided for @spErrCheckAddons.
  ///
  /// In en, this message translates to:
  /// **'Could not check your addons for sources. Please try again.'**
  String get spErrCheckAddons;

  /// No description provided for @spErrCheckSources.
  ///
  /// In en, this message translates to:
  /// **'Could not check sources'**
  String get spErrCheckSources;

  /// No description provided for @spChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking your addons…'**
  String get spChecking;

  /// No description provided for @spNoSources.
  ///
  /// In en, this message translates to:
  /// **'No sources found'**
  String get spNoSources;

  /// No description provided for @spNoSourcesMsg.
  ///
  /// In en, this message translates to:
  /// **'None of your addons returned a playable source for this title.'**
  String get spNoSourcesMsg;

  /// No description provided for @spNothingPlayable.
  ///
  /// In en, this message translates to:
  /// **'Nothing here can be played directly. Details below.'**
  String get spNothingPlayable;

  /// No description provided for @spNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Not supported'**
  String get spNotSupported;

  /// No description provided for @spUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Unsupported'**
  String get spUnsupported;

  /// No description provided for @spTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get spTryAgain;

  /// No description provided for @fldNameOptional.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get fldNameOptional;

  /// No description provided for @fldUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get fldUsername;

  /// No description provided for @fldPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get fldPassword;

  /// No description provided for @fldShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get fldShowPassword;

  /// No description provided for @fldHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get fldHidePassword;

  /// No description provided for @xtTitleAdd.
  ///
  /// In en, this message translates to:
  /// **'Add Xtream account'**
  String get xtTitleAdd;

  /// No description provided for @xtTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit Xtream account'**
  String get xtTitleEdit;

  /// No description provided for @xtSubAdd.
  ///
  /// In en, this message translates to:
  /// **'Signs in to your provider and loads its live channels.'**
  String get xtSubAdd;

  /// No description provided for @xtSubEdit.
  ///
  /// In en, this message translates to:
  /// **'Update the details and reconnect. Channels reload when you save.'**
  String get xtSubEdit;

  /// No description provided for @xtServerHint.
  ///
  /// In en, this message translates to:
  /// **'Server URL — e.g. http://host:port'**
  String get xtServerHint;

  /// No description provided for @xtRights.
  ///
  /// In en, this message translates to:
  /// **'I own, or am authorized to access, the account and channels I add.'**
  String get xtRights;

  /// No description provided for @xtSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get xtSave;

  /// No description provided for @xtConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect account'**
  String get xtConnect;

  /// No description provided for @xtFooter.
  ///
  /// In en, this message translates to:
  /// **'Vela ships with no providers. Credentials are stored on this device only and are sent only to your provider.'**
  String get xtFooter;

  /// No description provided for @xtErrRights.
  ///
  /// In en, this message translates to:
  /// **'Please confirm you are allowed to use this account.'**
  String get xtErrRights;

  /// No description provided for @xtErrFields.
  ///
  /// In en, this message translates to:
  /// **'Enter the server, username and password.'**
  String get xtErrFields;

  /// No description provided for @xtErrFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to that account. Check the details and try again.'**
  String get xtErrFailed;

  /// No description provided for @wdTitle.
  ///
  /// In en, this message translates to:
  /// **'Add WebDAV server'**
  String get wdTitle;

  /// No description provided for @wdSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Connects to your own WebDAV share and lists its folders and videos.'**
  String get wdSubtitle;

  /// No description provided for @wdServerHint.
  ///
  /// In en, this message translates to:
  /// **'Server URL — e.g. https://nas.example/dav'**
  String get wdServerHint;

  /// No description provided for @wdRights.
  ///
  /// In en, this message translates to:
  /// **'I own, or am authorized to access, the media on this server.'**
  String get wdRights;

  /// No description provided for @wdConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect server'**
  String get wdConnect;

  /// No description provided for @wdFooter.
  ///
  /// In en, this message translates to:
  /// **'Vela ships with no servers. Credentials are kept in secure storage on this device and are sent only to your server.'**
  String get wdFooter;

  /// No description provided for @wdErrRights.
  ///
  /// In en, this message translates to:
  /// **'Please confirm you are allowed to access this server.'**
  String get wdErrRights;

  /// No description provided for @wdErrFields.
  ///
  /// In en, this message translates to:
  /// **'Enter the server URL, username and password.'**
  String get wdErrFields;

  /// No description provided for @wdErrFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to that server. Check the details and try again.'**
  String get wdErrFailed;

  /// No description provided for @jfTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Jellyfin / Emby server'**
  String get jfTitle;

  /// No description provided for @jfSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Signs in to your own server and lists its movies and episodes.'**
  String get jfSubtitle;

  /// No description provided for @jfServerHint.
  ///
  /// In en, this message translates to:
  /// **'Server URL — e.g. http://home-server:8096'**
  String get jfServerHint;

  /// No description provided for @jfRights.
  ///
  /// In en, this message translates to:
  /// **'I own, or am authorized to access, the library on this server.'**
  String get jfRights;

  /// No description provided for @jfConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect server'**
  String get jfConnect;

  /// No description provided for @jfFooter.
  ///
  /// In en, this message translates to:
  /// **'Vela ships with no servers. Credentials are kept in secure storage on this device and are sent only to your server.'**
  String get jfFooter;

  /// No description provided for @jfErrRights.
  ///
  /// In en, this message translates to:
  /// **'Please confirm you are allowed to use this server.'**
  String get jfErrRights;

  /// No description provided for @jfErrFields.
  ///
  /// In en, this message translates to:
  /// **'Enter the server URL, username and password.'**
  String get jfErrFields;

  /// No description provided for @jfErrFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to that server. Check the details and try again.'**
  String get jfErrFailed;

  /// No description provided for @accentTitle.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get accentTitle;

  /// No description provided for @accentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Used for buttons, highlights, focus states and the TV guide now line across the app.'**
  String get accentSubtitle;

  /// No description provided for @themeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeTitle;

  /// No description provided for @themeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how Vela looks across every screen. Accent colors work with all three themes.'**
  String get themeSubtitle;

  /// No description provided for @themeDescDark.
  ///
  /// In en, this message translates to:
  /// **'Deep charcoal surfaces with warm off-white text — the default look.'**
  String get themeDescDark;

  /// No description provided for @themeDescAmoled.
  ///
  /// In en, this message translates to:
  /// **'True black backgrounds for OLED screens — saves battery and blends into the bezel.'**
  String get themeDescAmoled;

  /// No description provided for @themeDescLight.
  ///
  /// In en, this message translates to:
  /// **'Ink-on-paper palette for bright rooms and daylight viewing.'**
  String get themeDescLight;

  /// No description provided for @subTitle.
  ///
  /// In en, this message translates to:
  /// **'Subtitle appearance'**
  String get subTitle;

  /// No description provided for @subSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Used for subtitles rendered by Vela in the player. Saved with your settings and synced across devices.'**
  String get subSubtitle;

  /// No description provided for @subPreview.
  ///
  /// In en, this message translates to:
  /// **'The quick brown fox jumps over the lazy dog.'**
  String get subPreview;

  /// No description provided for @subTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get subTextSize;

  /// No description provided for @subBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get subBackground;

  /// No description provided for @subTextColor.
  ///
  /// In en, this message translates to:
  /// **'Text color'**
  String get subTextColor;

  /// No description provided for @esTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on encrypted sync'**
  String get esTitle;

  /// No description provided for @esSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Uses your Vela account password — nothing else to set up.'**
  String get esSubtitle;

  /// No description provided for @esPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Your Vela account password'**
  String get esPasswordHint;

  /// No description provided for @esPasswordHelper.
  ///
  /// In en, this message translates to:
  /// **'Stays on this device and becomes the AES-256 encryption key on your other devices too when you sign in with the same email and password. It is never sent to the server.'**
  String get esPasswordHelper;

  /// No description provided for @esPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your sources, library, progress and settings are encrypted on this device (AES-256-GCM) before upload and sync with Vela’s built-in server automatically. If this account already has cloud data it replaces the local data here; otherwise your current data becomes the first backup.'**
  String get esPrivacy;

  /// No description provided for @esErrFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not turn on sync. Check your connection and try again.'**
  String get esErrFailed;

  /// No description provided for @cusTitle.
  ///
  /// In en, this message translates to:
  /// **'Customize home'**
  String get cusTitle;

  /// No description provided for @cusHomeAppearance.
  ///
  /// In en, this message translates to:
  /// **'Home appearance'**
  String get cusHomeAppearance;

  /// No description provided for @cusHero.
  ///
  /// In en, this message translates to:
  /// **'Hero spotlight'**
  String get cusHero;

  /// No description provided for @cusHeroDesc.
  ///
  /// In en, this message translates to:
  /// **'The big banner at the top of Home. Turn it off for a poster-only layout.'**
  String get cusHeroDesc;

  /// No description provided for @cusPosterSize.
  ///
  /// In en, this message translates to:
  /// **'Poster size'**
  String get cusPosterSize;

  /// No description provided for @cusPosterSizeDesc.
  ///
  /// In en, this message translates to:
  /// **'How large posters appear in Home rows.'**
  String get cusPosterSizeDesc;

  /// No description provided for @cusSections.
  ///
  /// In en, this message translates to:
  /// **'Sections on Home'**
  String get cusSections;

  /// No description provided for @cusDragHint.
  ///
  /// In en, this message translates to:
  /// **'Hold the handle to drag sections into the order you want. Use the switch to show or hide a section.'**
  String get cusDragHint;

  /// No description provided for @cusReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to defaults'**
  String get cusReset;

  /// No description provided for @cusFooter.
  ///
  /// In en, this message translates to:
  /// **'Catalog rows come only from addons you added. Hidden sections can be shown again at any time.'**
  String get cusFooter;

  /// No description provided for @localTitle.
  ///
  /// In en, this message translates to:
  /// **'Local files'**
  String get localTitle;

  /// No description provided for @localSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play videos stored on this device. Picked files are copied into Vela’s private storage on this device only — they are never uploaded or cloud-synced.'**
  String get localSubtitle;

  /// No description provided for @localAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add video files'**
  String get localAddButton;

  /// No description provided for @localNote.
  ///
  /// In en, this message translates to:
  /// **'Uses the system picker. Max 4 GB per file. Playback uses the device video player (MP4/HLS and whatever the platform supports).'**
  String get localNote;

  /// No description provided for @localEmpty.
  ///
  /// In en, this message translates to:
  /// **'No local files yet. Tap Add video files to pick videos from this device.'**
  String get localEmpty;

  /// No description provided for @localRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove local file?'**
  String get localRemoveTitle;

  /// No description provided for @localRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes Vela’s copied version of “{name}” from this device. The original file where you picked it is not touched.'**
  String localRemoveBody(String name);

  /// No description provided for @localRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get localRemove;

  /// No description provided for @localRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove local file'**
  String get localRemoveTooltip;

  /// No description provided for @localAddedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 local file} other{Added {count} local files}}'**
  String localAddedCount(int count);

  /// No description provided for @localImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not import that file. Check its format or size (max 4 GB).'**
  String get localImportFailed;

  /// No description provided for @localPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not pick files on this device.'**
  String get localPickFailed;

  /// No description provided for @localRemovedName.
  ///
  /// In en, this message translates to:
  /// **'Removed {name}'**
  String localRemovedName(String name);

  /// No description provided for @jfLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load this library.'**
  String get jfLoadError;

  /// No description provided for @jfRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh library'**
  String get jfRefresh;

  /// No description provided for @jfEmpty.
  ///
  /// In en, this message translates to:
  /// **'No movies or episodes in this library yet.'**
  String get jfEmpty;

  /// No description provided for @wdBrowseError.
  ///
  /// In en, this message translates to:
  /// **'Could not load this folder.'**
  String get wdBrowseError;

  /// No description provided for @wdUp.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get wdUp;

  /// No description provided for @wdRefreshFolder.
  ///
  /// In en, this message translates to:
  /// **'Refresh folder'**
  String get wdRefreshFolder;

  /// No description provided for @wdEmpty.
  ///
  /// In en, this message translates to:
  /// **'No folders or video files here.'**
  String get wdEmpty;

  /// No description provided for @xtLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the Xtream library.'**
  String get xtLoadError;

  /// No description provided for @xtMovies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get xtMovies;

  /// No description provided for @xtSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get xtSeries;

  /// No description provided for @xtAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get xtAll;

  /// No description provided for @xtEmptyMovies.
  ///
  /// In en, this message translates to:
  /// **'No movies in this category yet.'**
  String get xtEmptyMovies;

  /// No description provided for @xtEmptySeries.
  ///
  /// In en, this message translates to:
  /// **'No series in this category yet.'**
  String get xtEmptySeries;

  /// No description provided for @xtEpisodesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load episodes for this series.'**
  String get xtEpisodesLoadError;

  /// No description provided for @xtEpisodesHint.
  ///
  /// In en, this message translates to:
  /// **'Episodes · tap one to play'**
  String get xtEpisodesHint;

  /// No description provided for @xtEpisodeCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode} other{{count} episodes}}'**
  String xtEpisodeCount(int count);

  /// No description provided for @xtNoEpisodes.
  ///
  /// In en, this message translates to:
  /// **'No episodes were listed for this series.'**
  String get xtNoEpisodes;

  /// No description provided for @playerSubtitleDelayValue.
  ///
  /// In en, this message translates to:
  /// **'Subtitle delay: {value}'**
  String playerSubtitleDelayValue(String value);

  /// No description provided for @playerSubtitleDelayHint.
  ///
  /// In en, this message translates to:
  /// **'Positive values show subtitles later.'**
  String get playerSubtitleDelayHint;

  /// No description provided for @playerSubtitleDelayLess.
  ///
  /// In en, this message translates to:
  /// **'0.5 s earlier'**
  String get playerSubtitleDelayLess;

  /// No description provided for @playerSubtitleDelayMore.
  ///
  /// In en, this message translates to:
  /// **'0.5 s later'**
  String get playerSubtitleDelayMore;

  /// No description provided for @playerSubtitleDelayReset.
  ///
  /// In en, this message translates to:
  /// **'Reset delay'**
  String get playerSubtitleDelayReset;

  /// No description provided for @syncDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync details'**
  String get syncDetailsTitle;

  /// No description provided for @syncDetailsStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get syncDetailsStatus;

  /// No description provided for @syncDetailsLastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last synced'**
  String get syncDetailsLastSynced;

  /// No description provided for @syncDetailsNever.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get syncDetailsNever;

  /// No description provided for @syncDetailsChanges.
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get syncDetailsChanges;

  /// No description provided for @syncDetailsPending.
  ///
  /// In en, this message translates to:
  /// **'Local changes waiting to sync'**
  String get syncDetailsPending;

  /// No description provided for @syncDetailsUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Everything is synced'**
  String get syncDetailsUpToDate;

  /// No description provided for @syncDetailsEncryptionValue.
  ///
  /// In en, this message translates to:
  /// **'AES-256-GCM · PBKDF2 {rounds} rounds'**
  String syncDetailsEncryptionValue(String rounds);

  /// No description provided for @syncDetailsWhatSyncs.
  ///
  /// In en, this message translates to:
  /// **'What syncs'**
  String get syncDetailsWhatSyncs;

  /// No description provided for @syncDetailsAddons.
  ///
  /// In en, this message translates to:
  /// **'Addons'**
  String get syncDetailsAddons;

  /// No description provided for @syncDetailsPlaylists.
  ///
  /// In en, this message translates to:
  /// **'M3U playlists'**
  String get syncDetailsPlaylists;

  /// No description provided for @syncDetailsXtream.
  ///
  /// In en, this message translates to:
  /// **'Xtream accounts'**
  String get syncDetailsXtream;

  /// No description provided for @syncDetailsServers.
  ///
  /// In en, this message translates to:
  /// **'Media servers'**
  String get syncDetailsServers;

  /// No description provided for @syncDetailsLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library items'**
  String get syncDetailsLibrary;

  /// No description provided for @syncDetailsProgress.
  ///
  /// In en, this message translates to:
  /// **'Watch progress'**
  String get syncDetailsProgress;

  /// No description provided for @syncDetailsProfiles.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get syncDetailsProfiles;

  /// No description provided for @syncDetailsLocalNote.
  ///
  /// In en, this message translates to:
  /// **'Local video files stay on this device and are never uploaded.'**
  String get syncDetailsLocalNote;

  /// No description provided for @syncDetailsEncryption.
  ///
  /// In en, this message translates to:
  /// **'Encryption'**
  String get syncDetailsEncryption;

  /// No description provided for @downloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Download a video'**
  String get downloadTitle;

  /// No description provided for @downloadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save a direct video file link to this device for offline playback.'**
  String get downloadSubtitle;

  /// No description provided for @downloadUrlHint.
  ///
  /// In en, this message translates to:
  /// **'https://example.com/video.mp4'**
  String get downloadUrlHint;

  /// No description provided for @downloadNameHint.
  ///
  /// In en, this message translates to:
  /// **'File name (optional)'**
  String get downloadNameHint;

  /// No description provided for @downloadRights.
  ///
  /// In en, this message translates to:
  /// **'I own, or am authorized to download, this file.'**
  String get downloadRights;

  /// No description provided for @downloadSubmit.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadSubmit;

  /// No description provided for @downloadFooter.
  ///
  /// In en, this message translates to:
  /// **'Only direct video files you own or may save. Streams, HLS playlists and addon links can’t be downloaded.'**
  String get downloadFooter;

  /// No description provided for @downloadPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Downloads stay on this device only — they are never uploaded or synced.'**
  String get downloadPrivacy;

  /// No description provided for @downloadErrRights.
  ///
  /// In en, this message translates to:
  /// **'Please confirm you are allowed to save this file.'**
  String get downloadErrRights;

  /// No description provided for @downloadErrUrl.
  ///
  /// In en, this message translates to:
  /// **'Paste a video file link first.'**
  String get downloadErrUrl;

  /// No description provided for @downloadErrNotVideo.
  ///
  /// In en, this message translates to:
  /// **'Use a direct link to a video file (mp4, webm, mov, mkv…). Playlist and stream links can’t be downloaded.'**
  String get downloadErrNotVideo;

  /// No description provided for @downloadButton.
  ///
  /// In en, this message translates to:
  /// **'Download from link'**
  String get downloadButton;

  /// No description provided for @downloadSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'DOWNLOADS'**
  String get downloadSectionTitle;

  /// No description provided for @downloadStatusSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to this device'**
  String get downloadStatusSaved;

  /// No description provided for @downloadStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get downloadStatusFailed;

  /// No description provided for @downloadStatusCanceled.
  ///
  /// In en, this message translates to:
  /// **'Download canceled'**
  String get downloadStatusCanceled;

  /// No description provided for @downloadCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get downloadCancel;

  /// No description provided for @downloadDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get downloadDismiss;

  /// No description provided for @downloadStarted.
  ///
  /// In en, this message translates to:
  /// **'Downloading {name}…'**
  String downloadStarted(String name);

  /// No description provided for @downloadOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{received} of {total}'**
  String downloadOfTotal(String received, String total);

  /// No description provided for @playerCheckSources.
  ///
  /// In en, this message translates to:
  /// **'Check sources'**
  String get playerCheckSources;

  /// No description provided for @playerStreamDetails.
  ///
  /// In en, this message translates to:
  /// **'Stream details'**
  String get playerStreamDetails;

  /// No description provided for @playerStreamDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'What Vela tried for this title. Copy it when reporting a playback problem.'**
  String get playerStreamDetailsHint;

  /// No description provided for @playerStreamDetailsCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy details'**
  String get playerStreamDetailsCopy;

  /// No description provided for @playerStreamDetailsCopied.
  ///
  /// In en, this message translates to:
  /// **'Details copied'**
  String get playerStreamDetailsCopied;

  /// No description provided for @playerStreamDetailsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sources were tried yet.'**
  String get playerStreamDetailsEmpty;

  /// No description provided for @playerStreamDetailsEngine.
  ///
  /// In en, this message translates to:
  /// **'Engine: {engine}'**
  String playerStreamDetailsEngine(String engine);

  /// No description provided for @playerTryMpv.
  ///
  /// In en, this message translates to:
  /// **'Try with mpv engine'**
  String get playerTryMpv;

  /// No description provided for @playerMpvTried.
  ///
  /// In en, this message translates to:
  /// **'mpv engine'**
  String get playerMpvTried;

  /// No description provided for @authSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace the account on this device?'**
  String get authSwitchTitle;

  /// No description provided for @authSwitchBody.
  ///
  /// In en, this message translates to:
  /// **'This device still has a local account ({oldEmail}). Signing in as {newEmail} removes that local account and its local data from this device, then restores your encrypted cloud data for {newEmail}. The other account’s cloud backup stays untouched.'**
  String authSwitchBody(String oldEmail, String newEmail);

  /// No description provided for @authSwitchNoBackupBody.
  ///
  /// In en, this message translates to:
  /// **'This device still has a local account ({oldEmail}). Signing in as {newEmail} removes that local account and its local data from this device. {newEmail} has no encrypted cloud backup yet, so it starts fresh here and uploads this device as its first backup.'**
  String authSwitchNoBackupBody(String oldEmail, String newEmail);

  /// No description provided for @authSwitchAction.
  ///
  /// In en, this message translates to:
  /// **'Remove & sign in'**
  String get authSwitchAction;

  /// No description provided for @pinResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Main PIN'**
  String get pinResetTitle;

  /// No description provided for @pinResetBody.
  ///
  /// In en, this message translates to:
  /// **'Confirm it’s you with the Vela account password used to sign in on this device, then choose a new 4-digit PIN for Main. Only Main can be recovered here.'**
  String get pinResetBody;

  /// No description provided for @pinResetAccountPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Vela account password'**
  String get pinResetAccountPasswordHint;

  /// No description provided for @pinResetNewPinHint.
  ///
  /// In en, this message translates to:
  /// **'New 4-digit PIN'**
  String get pinResetNewPinHint;

  /// No description provided for @pinResetConfirmHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm new PIN'**
  String get pinResetConfirmHint;

  /// No description provided for @pinResetErrAccountPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your Vela account password.'**
  String get pinResetErrAccountPassword;

  /// No description provided for @pinResetErrNewPin.
  ///
  /// In en, this message translates to:
  /// **'Enter a new 4-digit PIN.'**
  String get pinResetErrNewPin;

  /// No description provided for @pinResetErrMismatch.
  ///
  /// In en, this message translates to:
  /// **'PINs do not match.'**
  String get pinResetErrMismatch;

  /// No description provided for @pinResetErrWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong account password.'**
  String get pinResetErrWrongPassword;

  /// No description provided for @pinResetSubmit.
  ///
  /// In en, this message translates to:
  /// **'Reset PIN'**
  String get pinResetSubmit;

  /// No description provided for @recoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Recover Main access'**
  String get recoverTitle;

  /// No description provided for @recoverBody.
  ///
  /// In en, this message translates to:
  /// **'Forgot both? Confirm the account email stored on this device, then choose a new Vela account password and a new 4-digit PIN for Main. Recovery is device-local — no email is sent in this version.'**
  String get recoverBody;

  /// No description provided for @recoverEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Account email'**
  String get recoverEmailHint;

  /// No description provided for @recoverNewPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'New account password (8+ characters)'**
  String get recoverNewPasswordHint;

  /// No description provided for @recoverNewPinHint.
  ///
  /// In en, this message translates to:
  /// **'New 4-digit PIN for Main'**
  String get recoverNewPinHint;

  /// No description provided for @recoverErrEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter your account email.'**
  String get recoverErrEmail;

  /// No description provided for @recoverErrPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters for your new account password.'**
  String get recoverErrPasswordShort;

  /// No description provided for @recoverErrNewPin.
  ///
  /// In en, this message translates to:
  /// **'Choose a new 4-digit PIN.'**
  String get recoverErrNewPin;

  /// No description provided for @recoverErrFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reset access. Check the email and try again.'**
  String get recoverErrFailed;

  /// No description provided for @recoverSubmit.
  ///
  /// In en, this message translates to:
  /// **'Reset password & PIN'**
  String get recoverSubmit;

  /// No description provided for @recoverBusy.
  ///
  /// In en, this message translates to:
  /// **'Recovering…'**
  String get recoverBusy;

  /// No description provided for @cusSectionContinueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Titles you are part-way through'**
  String get cusSectionContinueSubtitle;

  /// No description provided for @cusSectionLibrarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your saved watchlist'**
  String get cusSectionLibrarySubtitle;

  /// No description provided for @cusSectionLocalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your own videos on this device'**
  String get cusSectionLocalSubtitle;

  /// No description provided for @cusSectionCatalogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Catalog · {addon}'**
  String cusSectionCatalogSubtitle(String addon);

  /// No description provided for @syncMsgBackupCreated.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup created in the cloud'**
  String get syncMsgBackupCreated;

  /// No description provided for @syncMsgRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored your data from the cloud'**
  String get syncMsgRestored;

  /// No description provided for @syncMsgRestoredUpgraded.
  ///
  /// In en, this message translates to:
  /// **'Restored your data from the cloud · security upgraded'**
  String get syncMsgRestoredUpgraded;

  /// No description provided for @syncMsgSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced to the cloud'**
  String get syncMsgSynced;

  /// No description provided for @syncMsgUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated from the cloud'**
  String get syncMsgUpdated;

  /// No description provided for @syncMsgUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get syncMsgUpToDate;

  /// No description provided for @syncMsgMerged.
  ///
  /// In en, this message translates to:
  /// **'Merged changes from another device'**
  String get syncMsgMerged;

  /// No description provided for @syncMsgMergedConflicts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Merged changes from another device · 1 conflict resolved} other{Merged changes from another device · {count} conflicts resolved}}'**
  String syncMsgMergedConflicts(int count);

  /// No description provided for @syncMsgReset.
  ///
  /// In en, this message translates to:
  /// **'Password reset · new encrypted backup uploaded'**
  String get syncMsgReset;

  /// No description provided for @syncErrWrongPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Wrong passphrase for the existing cloud data on this account.'**
  String get syncErrWrongPassphrase;

  /// No description provided for @syncErrNewerFormat.
  ///
  /// In en, this message translates to:
  /// **'Cloud data uses a newer security format. Turn sync off and on again with your passphrase.'**
  String get syncErrNewerFormat;

  /// No description provided for @syncErrDamaged.
  ///
  /// In en, this message translates to:
  /// **'Cloud data is damaged or not in a Vela sync format.'**
  String get syncErrDamaged;

  /// No description provided for @syncErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'Could not sync right now. Check the sync server and your connection.'**
  String get syncErrGeneric;

  /// No description provided for @syncErrServerStatus.
  ///
  /// In en, this message translates to:
  /// **'Sync server responded with an error ({code}).'**
  String syncErrServerStatus(String code);

  /// No description provided for @syncErrUnexpected.
  ///
  /// In en, this message translates to:
  /// **'The sync server returned an unexpected response.'**
  String get syncErrUnexpected;

  /// No description provided for @syncErrTimeout.
  ///
  /// In en, this message translates to:
  /// **'The sync server took too long to respond.'**
  String get syncErrTimeout;

  /// No description provided for @syncErrUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the sync server. Check the URL and your connection.'**
  String get syncErrUnreachable;

  /// No description provided for @syncErrSecure.
  ///
  /// In en, this message translates to:
  /// **'Could not make a secure connection to the sync server.'**
  String get syncErrSecure;

  /// No description provided for @syncErrInvalid.
  ///
  /// In en, this message translates to:
  /// **'The sync server returned an invalid response.'**
  String get syncErrInvalid;

  /// No description provided for @syncErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Your library and settings are too large to sync.'**
  String get syncErrTooLarge;

  /// No description provided for @syncErrSignInFirst.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your Vela account first.'**
  String get syncErrSignInFirst;

  /// No description provided for @addonErrNotFound.
  ///
  /// In en, this message translates to:
  /// **'That addon does not offer this resource (404).'**
  String get addonErrNotFound;

  /// No description provided for @addonErrResponded.
  ///
  /// In en, this message translates to:
  /// **'The addon responded with an error ({code}).'**
  String addonErrResponded(String code);

  /// No description provided for @addonErrTimeout.
  ///
  /// In en, this message translates to:
  /// **'The addon took too long to respond.'**
  String get addonErrTimeout;

  /// No description provided for @addonErrUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Could not reach that addon. Check the link and your connection.'**
  String get addonErrUnreachable;

  /// No description provided for @addonErrSecure.
  ///
  /// In en, this message translates to:
  /// **'Could not make a secure connection to that addon.'**
  String get addonErrSecure;

  /// No description provided for @addonErrInvalidJson.
  ///
  /// In en, this message translates to:
  /// **'That URL did not return valid JSON.'**
  String get addonErrInvalidJson;

  /// No description provided for @addonErrUnexpected.
  ///
  /// In en, this message translates to:
  /// **'The addon returned an unexpected response.'**
  String get addonErrUnexpected;

  /// No description provided for @addonErrInvalidManifest.
  ///
  /// In en, this message translates to:
  /// **'That link is not a valid addon manifest.'**
  String get addonErrInvalidManifest;

  /// No description provided for @addonErrBadScheme.
  ///
  /// In en, this message translates to:
  /// **'That link needs to start with http:// or https://'**
  String get addonErrBadScheme;

  /// No description provided for @addonErrPasteLink.
  ///
  /// In en, this message translates to:
  /// **'Paste an addon manifest link first.'**
  String get addonErrPasteLink;

  /// No description provided for @addonErrAlreadyAdded.
  ///
  /// In en, this message translates to:
  /// **'That addon is already added.'**
  String get addonErrAlreadyAdded;

  /// No description provided for @addonErrLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this addon.'**
  String get addonErrLoadFailed;

  /// No description provided for @addonErrRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Request failed ({code}).'**
  String addonErrRequestFailed(String code);

  /// No description provided for @addonErrRequestTimeout.
  ///
  /// In en, this message translates to:
  /// **'The request timed out.'**
  String get addonErrRequestTimeout;

  /// No description provided for @addonErrConnect.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to that source.'**
  String get addonErrConnect;

  /// No description provided for @dlErrServer.
  ///
  /// In en, this message translates to:
  /// **'The server returned HTTP {code}.'**
  String dlErrServer(String code);

  /// No description provided for @dlErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is too large (max 4 GB).'**
  String get dlErrTooLarge;

  /// No description provided for @dlErrNotVideo.
  ///
  /// In en, this message translates to:
  /// **'That link did not return a video file.'**
  String get dlErrNotVideo;

  /// No description provided for @dlErrUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Could not reach that link. Check the URL and your connection.'**
  String get dlErrUnreachable;

  /// No description provided for @dlErrTimeout.
  ///
  /// In en, this message translates to:
  /// **'The download timed out.'**
  String get dlErrTimeout;

  /// No description provided for @dlErrFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not download that file.'**
  String get dlErrFailed;

  /// No description provided for @dlErrSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save the file on this device.'**
  String get dlErrSave;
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
