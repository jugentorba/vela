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
      'Spanish currently covers navigation, sign-in and onboarding, the Settings home screen, profiles and the profile lock screen; other screens remain in English for now.';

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

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonBack => 'Back';

  @override
  String get authGenericError => 'Something went wrong. Please try again.';

  @override
  String get authHeadlineCreate => 'Create your\naccount.';

  @override
  String get authHeadlineSignIn => 'Welcome\nback.';

  @override
  String get authLeadCreate =>
      'One account keeps your sources, library and watch progress together — sign in before you add anything.';

  @override
  String get authLeadSignIn =>
      'Sign in to open your library, sources and watch progress.';

  @override
  String get authEyebrow => 'ACCOUNT';

  @override
  String get authName => 'Name (optional)';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authPasswordHelper => 'At least 8 characters';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authCreateAccount => 'Create account';

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authLocalFirst =>
      'Local-first: this account is stored on this device only. Encrypted cloud sync is coming in a later update.';

  @override
  String get authAgreePrefix => 'By continuing you agree to our';

  @override
  String get authTerms => 'Terms';

  @override
  String get authPrivacy => 'Privacy Policy';

  @override
  String get resetTitle => 'Reset account password';

  @override
  String get resetBody =>
      'Enter the email for the account on this device and choose a new password. Recovery is device-local: no email is sent in this version.';

  @override
  String get resetEmail => 'Account email';

  @override
  String get resetNewPassword => 'New password (8+ characters)';

  @override
  String get resetConfirm => 'Confirm new password';

  @override
  String get resetBusy => 'Resetting…';

  @override
  String get resetSubmit => 'Reset password';

  @override
  String get resetEmailRequired => 'Enter your account email.';

  @override
  String get resetPasswordTooShort =>
      'Use at least 8 characters for your new password.';

  @override
  String get resetMismatch => 'Passwords do not match.';

  @override
  String get authErrAccountExists =>
      'An account already exists on this device. Sign in or delete it first.';

  @override
  String get authErrInvalidEmail => 'Enter a valid email address.';

  @override
  String get authErrPasswordShort =>
      'Use at least 8 characters for your password.';

  @override
  String get authErrNoAccount =>
      'No account exists on this device yet. Create one first.';

  @override
  String get authErrBadCredentials => 'Email or password is incorrect.';

  @override
  String get authErrEmailMismatch =>
      'That email doesn’t match the account on this device.';

  @override
  String get authErrNewPasswordShort =>
      'Use at least 8 characters for your new password.';

  @override
  String get authErrAccountNotFound => 'No account found.';

  @override
  String get authErrNameEmpty => 'Name cannot be empty.';

  @override
  String get onboardingWelcome => 'WELCOME';

  @override
  String get onboardingTitleLead => 'Your media,\n';

  @override
  String get onboardingTitleAccent => 'your sources.';

  @override
  String get onboardingLead =>
      'Nothing is preloaded. Add what you want to watch — your addons, playlists, and files.';

  @override
  String get onboardingAddonTitle => 'Addon link';

  @override
  String get onboardingAddonSubtitle => 'Paste a manifest URL';

  @override
  String get onboardingM3uTitle => 'M3U playlist';

  @override
  String get onboardingM3uSubtitle => 'Link · Live TV channels';

  @override
  String get onboardingXtreamTitle => 'Xtream account';

  @override
  String get onboardingXtreamSubtitle => 'Server, username, password · Live TV';

  @override
  String get onboardingWebdavTitle => 'WebDAV server';

  @override
  String get onboardingWebdavSubtitle =>
      'Your own network share · Movies & videos';

  @override
  String get onboardingLocalTitle => 'Local files';

  @override
  String get onboardingLocalSubtitle => 'Pick videos from this device';

  @override
  String get onboardingAddFirst => 'Add your first source';

  @override
  String get onboardingSkip => 'Skip for now';

  @override
  String get onboardingLegal => 'Only add sources you are allowed to access.';

  @override
  String get profilesTitle => 'Profiles';

  @override
  String get profilesIntro =>
      'Each profile keeps its own library, watch progress, channel favourites, Home layout and playback/color settings. Sources (addons, playlists, Xtream) are shared across profiles.';

  @override
  String get profilesOwnerNote =>
      'Main is the account owner: only Main can add, rename or delete profiles and set, reset or remove PINs.';

  @override
  String get profilesSwitchOnlyNote =>
      'Switch-only: only the Main profile can add, rename or delete profiles and set or reset PINs.';

  @override
  String get profilesNew => 'New profile';

  @override
  String get profilesFooterManage =>
      'Tap another profile to switch to it. A new profile starts empty with default settings. Use the lock icon to require a 4-digit PIN — including after restarting the app. Resetting a PIN does not require the old PIN.';

  @override
  String get profilesFooterSwitchOnly =>
      'Tap another profile to switch to it. Locked profiles ask for their 4-digit PIN. Only Main can add, rename or delete profiles or reset PINs.';

  @override
  String get profilesWatchingNow => 'Watching now';

  @override
  String get profilesLockedSubtitle => 'Locked · PIN required to switch';

  @override
  String get profilesTapToSwitch => 'Tap to switch';

  @override
  String get profilesResetOrRemovePin => 'Reset or remove PIN';

  @override
  String get profilesSetPin => 'Set PIN';

  @override
  String get profilesRename => 'Rename profile';

  @override
  String get profilesDelete => 'Delete profile';

  @override
  String get profilesDeleteTitle => 'Delete profile?';

  @override
  String profilesDeleteBody(String name) {
    return 'This removes $name’s library, watch progress, channel favourites and settings from this device and from cloud sync. Shared sources (addons, playlists, Xtream) stay.';
  }

  @override
  String get profilesPinRemoved => 'Profile PIN removed';

  @override
  String get profilesPinSaved => 'Profile PIN saved';

  @override
  String get profilesRenameTitle => 'Rename profile';

  @override
  String get profilesNameHint => 'Profile name';

  @override
  String get pinSwitchTitle => 'Enter PIN';

  @override
  String pinSwitchBody(String name) {
    return '$name is locked. Enter its 4-digit PIN to switch.';
  }

  @override
  String get pin4 => '4-digit PIN';

  @override
  String get pinUseBiometrics => 'Use biometrics';

  @override
  String get pinManageResetTitle => 'Reset profile PIN';

  @override
  String get pinManageSetTitle => 'Set profile PIN';

  @override
  String pinManageResetBody(String name) {
    return 'Choose a new 4-digit PIN for $name, or remove the lock. Because you are in Main, the old PIN is not required.';
  }

  @override
  String pinManageSetBody(String name) {
    return 'A 4-digit PIN will be required to open $name, including after restarting the app. Only the Main profile can set or reset PINs.';
  }

  @override
  String get pinManageNewLabel => 'New 4-digit PIN';

  @override
  String get pinManageConfirmLabel => 'Confirm new PIN';

  @override
  String get pinManageRemove => 'Remove PIN';

  @override
  String get pinManageBusy => 'Working…';

  @override
  String get pinManageRequired => 'Enter a new 4-digit PIN.';

  @override
  String get pinManageMismatch => 'PINs do not match.';

  @override
  String get pinManageOwnerOnly => 'Only the Main profile can manage PINs.';
}
