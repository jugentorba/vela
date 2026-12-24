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
  /// **'Local-first: this account is stored on this device only. Encrypted cloud sync is coming in a later update.'**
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
