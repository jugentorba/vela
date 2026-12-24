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

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonTurnOff => 'Turn off';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonSeries => 'Series';

  @override
  String get commonFilm => 'Film';

  @override
  String get commonPlay => 'Play';

  @override
  String get commonInLibrary => 'In Library';

  @override
  String get commonLibrary => 'Library';

  @override
  String get commonContinue => 'Continue';

  @override
  String commonWatchedPercent(int percent) {
    return '$percent% watched';
  }

  @override
  String get commonEpisode => 'Episode';

  @override
  String get commonSearch => 'Search';

  @override
  String settingsAddedName(String name) {
    return 'Added $name';
  }

  @override
  String settingsAddedChannels(String name, int count) {
    return 'Added $name · $count channels';
  }

  @override
  String settingsSavedChannels(String name, int count) {
    return 'Saved $name · $count channels';
  }

  @override
  String get settingsSyncOnStatus => 'Encrypted sync is on';

  @override
  String get settingsSynced => 'Synced';

  @override
  String get settingsSyncFailed => 'Could not sync right now.';

  @override
  String get settingsTurnOffSyncTitle => 'Turn off sync on this device?';

  @override
  String get settingsTurnOffSyncBody =>
      'The encrypted cloud copy stays on the server so you can reconnect later with the same passphrase. This device stops syncing and removes its local sync key.';

  @override
  String get settingsSyncTurnedOff => 'Sync turned off on this device';

  @override
  String get settingsSyncing => 'Syncing…';

  @override
  String get settingsSyncNeedsAttention => 'Sync needs attention';

  @override
  String settingsTodayAt(String time) {
    return 'today $time';
  }

  @override
  String get settingsAutoSyncOn => 'Auto-sync on';

  @override
  String settingsLastSynced(String when) {
    return 'Last synced $when';
  }

  @override
  String settingsRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get settingsRemoveWebdavBody =>
      'This removes the WebDAV server from Vela. The saved username and password are deleted from this device and cloud sync.';

  @override
  String get settingsRemoveXtreamBody =>
      'This removes the Xtream account and its channels from Live TV. The saved username and password are deleted from this device.';

  @override
  String get settingsRemovePlaylistBody =>
      'This removes the playlist and its channels from Live TV. Channel favourites are ignored while it is gone.';

  @override
  String get settingsRemoveAddonBody =>
      'This removes the addon and its catalogs from Vela. Titles already in your library stay.';

  @override
  String settingsRemoved(String name) {
    return 'Removed $name';
  }

  @override
  String get settingsDisplayNameTitle => 'Display name';

  @override
  String get settingsYourNameHint => 'Your name';

  @override
  String get settingsNameEmpty => 'Name cannot be empty.';

  @override
  String get settingsNameUpdated => 'Name updated';

  @override
  String get settingsNameUpdateFailed => 'Could not update your name.';

  @override
  String get settingsSignOutTitle => 'Sign out?';

  @override
  String get settingsSignOutBody =>
      'Your local sources, library and progress stay on this device. Sign back in any time to open them again.';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get settingsDeleteAccountTitle => 'Delete account?';

  @override
  String get settingsDeleteAccountBody =>
      'This deletes your account and every piece of Vela data on this device: sources, library, watch history, progress, settings and onboarding. This cannot be undone.';

  @override
  String get settingsDeleteAccountAction => 'Delete account';

  @override
  String get settingsVelaUser => 'Vela user';

  @override
  String get settingsEditName => 'Edit display name';

  @override
  String get settingsDeleteRow => 'Delete account & local data';

  @override
  String get settingsEncryptedSync => 'Encrypted cloud sync';

  @override
  String get settingsSyncBody =>
      'Keep sources, library, progress and settings in sync across devices. End-to-end encrypted — the server can\'t read them.';

  @override
  String get settingsSyncNow => 'Sync now';

  @override
  String get settingsSyncTurnOn => 'Turn on encrypted sync';

  @override
  String get settingsNoSources =>
      'No sources yet. Paste an addon manifest link to add catalogs, metadata, and streams.';

  @override
  String get settingsThisAddon => 'this addon';

  @override
  String get settingsAddSource => 'Add source';

  @override
  String get settingsAddM3u => 'Add M3U playlist';

  @override
  String get settingsAddXtream => 'Add Xtream account';

  @override
  String get settingsAddWebdav => 'Add WebDAV server';

  @override
  String get settingsAddJellyfin => 'Add Jellyfin / Emby server';

  @override
  String get settingsLocalFiles => 'Local files';

  @override
  String settingsLocalFilesCount(int count) {
    return 'Local files ($count)';
  }

  @override
  String get settingsAutoPickTitle => 'Auto-play best source';

  @override
  String get settingsAutoPickSubtitle =>
      'When you press Play, check your addons, rank the sources, and start the best one without asking.';

  @override
  String get settingsFastStartTitle => 'Fast start';

  @override
  String get settingsFastStartSubtitle =>
      'Try the top two sources at once and keep whichever starts first. Only runs when you press Play.';

  @override
  String get settingsAutoplayNextTitle => 'Autoplay next episode';

  @override
  String get settingsAutoplayNextSubtitle =>
      'When an episode ends, show an Up next card and start the next episode automatically after an 8-second countdown.';

  @override
  String get settingsAutoSkipIntroTitle => 'Auto-skip intro';

  @override
  String get settingsAutoSkipIntroSubtitle =>
      'Jump past a saved intro range automatically for episodes of that series. Off by default — otherwise a “Skip Intro” button appears while inside the intro. Set markers per series from the player’s Intro markers button.';

  @override
  String get settingsRelockTitle => 'Re-lock in background';

  @override
  String get settingsRelockSubtitle =>
      'When you leave Vela and come back, ask for the PIN again if the active profile has one. Only affects PIN-locked profiles; off lets the session stay unlocked.';

  @override
  String get settingsBiometricTitle => 'Unlock with biometrics';

  @override
  String get settingsBiometricSubtitle =>
      'Use fingerprint or Face ID on this profile’s PIN lock gate and when switching to a locked profile. Off by default — your PIN always keeps working. Needs an enrolled biometric on the device.';

  @override
  String get settingsCamTitle => 'Allow CAM/TS rips';

  @override
  String get settingsCamSubtitle =>
      'Off by default. When off, camera recordings and telesyncs appear greyed out as unsupported in Sources.';

  @override
  String get settingsSubtitleAppearance => 'Subtitle appearance';

  @override
  String get settingsTerms => 'Terms of Use';

  @override
  String get settingsAcceptableUse => 'Acceptable Use';

  @override
  String get settingsPrivacy => 'Privacy Policy';

  @override
  String get settingsCopyright => 'Copyright & Takedowns';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsAboutBody =>
      'A neutral media hub for your own sources. Nothing is preloaded and no content is hosted or provided.';

  @override
  String get settingsLicenses => 'Open-source licenses';

  @override
  String get settingsLegalese =>
      'Vela is a neutral media player. It ships with no content or addons.';

  @override
  String get settingsDisclaimer =>
      'Vela does not host, sell, or provide any films, channels, addons, or credentials.\nOnly add sources you are allowed to access.';

  @override
  String settingsDisabledHost(String host) {
    return 'Disabled · $host';
  }

  @override
  String settingsLoadingHost(String host) {
    return 'Loading channels… · $host';
  }

  @override
  String settingsLoadFailedHost(String host) {
    return 'Could not load · $host';
  }

  @override
  String settingsChannelsHost(int count, String host) {
    return '$count channels · $host';
  }

  @override
  String get settingsRemovePlaylist => 'Remove playlist';

  @override
  String settingsConnectFailedHost(String host) {
    return 'Could not connect · $host';
  }

  @override
  String get settingsEditXtream => 'Edit Xtream account';

  @override
  String get settingsRemoveXtream => 'Remove Xtream account';

  @override
  String get settingsDisabled => 'Disabled';

  @override
  String get settingsLoadFailed => 'Could not load';

  @override
  String get settingsRemoveAddon => 'Remove addon';

  @override
  String get settingsRemoveMediaServer => 'Remove media server';

  @override
  String settingsDisabledServer(String label, String host) {
    return 'Disabled · $label · $host';
  }

  @override
  String get settingsQualityBest => 'Best available';

  @override
  String get settingsQuality1080 => 'Up to 1080p';

  @override
  String get settingsQuality720 => 'Up to 720p';

  @override
  String get settingsPreferredQuality => 'Preferred quality';

  @override
  String get settingsPreferredQualityBody =>
      'Auto-pick prefers sources at or below this. Higher-quality sources stay available to pick manually in Sources.';

  @override
  String get homeEmptyTitle => 'Your shelf is empty';

  @override
  String get homeEmptyBody =>
      'Vela ships with nothing inside. Add your own addon link or playlist to start building your library.';

  @override
  String get homeAddSource => 'Add a source';

  @override
  String get homeLoading => 'Loading your sources…';

  @override
  String get homeLoadFailedTitle => 'Couldn\'t load your sources';

  @override
  String get homeLoadFailedBody =>
      'Your addons did not respond, or they did not offer any catalogs.';

  @override
  String get homeTryAgain => 'Try again';

  @override
  String get homeFeatured => 'FEATURED';

  @override
  String get homeContinueWatchingBadge => 'CONTINUE WATCHING';

  @override
  String get homeFromYourLibrary => 'FROM YOUR LIBRARY';

  @override
  String get homeContinueWatching => 'Continue Watching';

  @override
  String get homeYourLibrary => 'Your Library';

  @override
  String homeTitlesCount(int count) {
    return '$count titles';
  }

  @override
  String homeOnThisDevice(int count) {
    return '$count on this device';
  }

  @override
  String get homeAllSectionsHidden => 'All Home sections are hidden';

  @override
  String get homeAllSectionsHiddenBody =>
      'Turn sections back on or reorder them in Customize home.';

  @override
  String get homeCustomize => 'Customize home';

  @override
  String get homeRemoveFromCwQuestion => 'Remove from Continue Watching?';

  @override
  String get homeRemoveFromCw => 'Remove from Continue Watching';

  @override
  String get homeSwitchProfile => 'Switch profile';

  @override
  String get homeMoreInfo => 'More info';

  @override
  String get libraryClearHistoryTitle => 'Clear history?';

  @override
  String get libraryClearHistoryBody =>
      'This removes your watch history and Continue Watching from this device. Your library stays.';

  @override
  String librarySavedCount(int count) {
    return '$count saved';
  }

  @override
  String get libraryWatchlist => 'Watchlist';

  @override
  String get libraryEmptyWatchlist =>
      'Nothing saved yet. Open any title and tap Library to keep it here.';

  @override
  String get libraryHistory => 'History';

  @override
  String get libraryEmptyHistory =>
      'Movies and episodes you play will show up here with where you stopped.';

  @override
  String get libraryFinished => 'Finished';

  @override
  String get libraryRemoveFromLibrary => 'Remove from library';

  @override
  String get libraryRemoveFromHistory => 'Remove from history';

  @override
  String get searchHint => 'Search movies, series…';

  @override
  String get searchEmptyTitle => 'Search your sources';

  @override
  String get searchEmptyBody =>
      'Look through the catalogs your addons provide, plus titles already in your library.';

  @override
  String get searchSearching => 'Searching your addons…';

  @override
  String get searchNoMatches => 'No matches';

  @override
  String searchNoMatchSources(String query) {
    return 'Nothing matched \"$query\" in your sources.';
  }

  @override
  String searchNoMatchLocal(String query) {
    return 'Nothing in your loaded catalogs or library matched \"$query\". Add an addon with search support for online search.';
  }

  @override
  String get detailChooseSourceTooltip => 'Choose a source';

  @override
  String get detailChooseSource => 'Choose source';

  @override
  String get detailChooseSourceEpisode => 'Choose source for this episode';

  @override
  String detailCast(String names) {
    return 'Cast: $names';
  }

  @override
  String get detailEpisodes => 'Episodes';

  @override
  String detailSeason(int season) {
    return 'Season $season';
  }
}
