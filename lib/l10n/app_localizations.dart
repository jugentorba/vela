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
  /// **'Keep sources, library, progress and settings in sync across devices. End-to-end encrypted — the server can\'t read them.'**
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
