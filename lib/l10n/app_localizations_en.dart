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
      'Local-first: your account is stored on this device only. Encrypted cloud sync turns on automatically after you sign in, using your account password as the key.';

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
      'Turns on automatically when you sign in. End-to-end encrypted — the server can\'t read your sources, library, progress or settings.';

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

  @override
  String get liveWatchChannel => 'Watch channel';

  @override
  String get liveSourcePlaylistOne => '1 playlist';

  @override
  String liveSourcePlaylistMany(int count) {
    return '$count playlists';
  }

  @override
  String get liveSourceAccountOne => '1 account';

  @override
  String liveSourceAccountMany(int count) {
    return '$count accounts';
  }

  @override
  String liveChannelsNoSources(int count) {
    return '$count channels · no active sources';
  }

  @override
  String liveChannelsWith(int count, String parts) {
    return '$count channels · $parts';
  }

  @override
  String get liveOwnChannelsSubtitle => 'Your own M3U or Xtream channels';

  @override
  String get liveChannelList => 'Channel list';

  @override
  String get liveTvGuide => 'TV guide';

  @override
  String get liveCloseSearch => 'Close search';

  @override
  String get liveSearchChannels => 'Search channels';

  @override
  String get liveAddSource => 'Add live source';

  @override
  String get liveSearchHint => 'Search channels or groups…';

  @override
  String get liveNoSourcesTitle => 'No live sources yet';

  @override
  String get liveNoSourcesBody =>
      'Add your own M3U playlist or Xtream-compatible account to watch channels here. Vela ships with no channels.';

  @override
  String get liveLoading => 'Loading live sources…';

  @override
  String get liveLoadFailedTitle => 'Couldn\'t load your live sources';

  @override
  String get liveLoadFailedBody =>
      'Your playlists and accounts did not return any channels.';

  @override
  String get liveNoFavourites => 'No favourites yet';

  @override
  String get liveNoMatches => 'No channels match';

  @override
  String get liveNoGroupChannels => 'No channels in this group';

  @override
  String get liveNoFavouritesBody =>
      'Tap the star on any channel to pin it here.';

  @override
  String get liveNoMatchesBody => 'Try a different channel or group name.';

  @override
  String get liveNoGroupBody => 'Pick another group above.';

  @override
  String get liveAll => 'All';

  @override
  String get liveFavourites => '★ Favourites';

  @override
  String liveNow(String title) {
    return 'Now · $title';
  }

  @override
  String liveNext(String title) {
    return 'Next · $title';
  }

  @override
  String get liveNoMoreListings => 'No more listings';

  @override
  String get liveRemoveFav => 'Remove from favourites';

  @override
  String get liveAddFav => 'Add to favourites';

  @override
  String get liveLoadingGuide => 'Loading guide…';

  @override
  String get liveNoGuideData => 'No guide data';

  @override
  String get liveNoGuideBody =>
      'Add an XMLTV / EPG link to your playlist to see Now & Next and the TV guide.';

  @override
  String get liveGuide => 'Guide';

  @override
  String get liveNoListings => 'No listings';

  @override
  String get playerNoSourceStarted =>
      'None of the sources could start playing. They may be offline or in an unsupported format.';

  @override
  String get playerMuted => 'Muted';

  @override
  String get playerSoundOn => 'Sound on';

  @override
  String get playerPipUnavailable =>
      'Picture-in-Picture isn’t available right now.';

  @override
  String get playerNoExternalApp => 'No app available to open this stream.';

  @override
  String playerAudioTrackPicked(String picked) {
    return 'Audio track: $picked';
  }

  @override
  String playerIntroStartSet(String time) {
    return 'Intro start set at $time. Play to where the intro ends, then choose Set intro end here.';
  }

  @override
  String get playerIntroSetStartFirst =>
      'Set the intro start first, then move past it.';

  @override
  String playerIntroSaved(String start, String end) {
    return 'Intro marker saved ($start – $end).';
  }

  @override
  String get playerIntroCleared => 'Intro marker cleared.';

  @override
  String get playerSleepTimer => 'Sleep timer';

  @override
  String get playerSleepSubtitle =>
      'Stop playback after a set time, or pause at the end of this episode.';

  @override
  String get commonOff => 'Off';

  @override
  String playerMinutes(int count) {
    return '$count minutes';
  }

  @override
  String get playerEndOfEpisode => 'End of episode';

  @override
  String get playerPlaybackSpeed => 'Playback speed';

  @override
  String get playerSpeedSheetSubtitle =>
      'Applies to video and audio, and carries over to the next episode in this player.';

  @override
  String get playerNormal => 'Normal';

  @override
  String get playerSpeedCantChange =>
      'This player can’t change speed for this video.';

  @override
  String get playerSubtitleNoLines =>
      'That subtitle file had no readable lines.';

  @override
  String get playerSubtitleLoadFailed => 'Could not load that subtitle file.';

  @override
  String get playerFindingSource => 'Finding the best source…';

  @override
  String get playerNoPlayableMessage =>
      'None of your addons returned a playable source for this title. Torrent-only sources are not supported.';

  @override
  String get playerStartFailed =>
      'Something went wrong while starting playback.';

  @override
  String get playerNoSourcesTitle => 'No playable sources';

  @override
  String get playerCantPlayTitle => 'Couldn\'t play that';

  @override
  String playerTriedSources(int count) {
    return 'Tried $count source(s).';
  }

  @override
  String playerAutoPlayingIn(int seconds) {
    return 'Playing automatically in ${seconds}s';
  }

  @override
  String get playerSleepEndedTapNext =>
      'Sleep timer ended · tap Play next when ready';

  @override
  String get playerAutoplayOff => 'Autoplay next episode is off';

  @override
  String get playerReadyNext => 'Ready for the next episode';

  @override
  String get playerPickSourceToContinue => 'Pick a source to continue';

  @override
  String get playerUpNext => 'UP NEXT';

  @override
  String get playerPlayNow => 'Play now';

  @override
  String get playerPlayNext => 'Play next';

  @override
  String playerResumedFrom(String time) {
    return 'Resumed from $time';
  }

  @override
  String get playerSkipIntro => 'Skip Intro';

  @override
  String playerNextTitle(String title) {
    return 'Next: $title';
  }

  @override
  String get playerSleepEndedPaused => 'Sleep timer ended · playback paused';

  @override
  String get playerPrevChannel => 'Previous channel';

  @override
  String get playerNextChannel => 'Next channel';

  @override
  String get playerChannelGuide => 'Channel guide';

  @override
  String get playerSubtitles => 'Subtitles';

  @override
  String playerSubtitlesWith(String lang) {
    return 'Subtitles · $lang';
  }

  @override
  String get playerIntroMarkers => 'Intro markers';

  @override
  String get playerSleepEndOfEpisodeChip => 'Sleep: end of episode';

  @override
  String playerSleepChip(String time) {
    return 'Sleep $time';
  }

  @override
  String get playerLiveBadge => 'LIVE';

  @override
  String playerNowNextBoth(String now, String next) {
    return 'Now · $now   Next · $next';
  }

  @override
  String get playerBack10 => 'Back 10 seconds';

  @override
  String get playerForward10 => 'Forward 10 seconds';

  @override
  String get playerPause => 'Pause';

  @override
  String get playerPlay => 'Play';

  @override
  String get playerMoreOptions => 'More playback options';

  @override
  String get playerFromYourAddons => 'from your addons';

  @override
  String get playerNoSubtitleTracks =>
      'No subtitle addons returned tracks for this title. Add a subtitle addon to see languages here.';

  @override
  String get playerPlaybackOptions => 'Playback options';

  @override
  String get playerMoreWays => 'More ways to watch and listen.';

  @override
  String get playerAudioTrack => 'Audio track';

  @override
  String get playerChooseAudioLanguage => 'Choose the audio language';

  @override
  String get playerPip => 'Picture-in-Picture';

  @override
  String get playerPipSubtitle => 'Keep watching in a small floating window';

  @override
  String get playerPlayInAnotherApp => 'Play in another app';

  @override
  String get playerHandToExternal => 'Hand this stream to an external player';

  @override
  String get playerOnlyNetworkStreams => 'Only available for network streams';

  @override
  String get playerKeyboardHint =>
      'Keyboard: Space play/pause · ←/→ seek 10s · M mute · Esc back';

  @override
  String get playerAudioUnsupported =>
      'Audio track selection isn’t supported on this device.';

  @override
  String get playerAudioReadFailed =>
      'Couldn’t read the audio tracks for this stream.';

  @override
  String get playerAudioSwitchFailed => 'Couldn’t switch to that audio track.';

  @override
  String get playerAudioSheetSubtitle =>
      'Pick the language or mix to play. Options come from the stream itself.';

  @override
  String get playerNoAudioTracks =>
      'No selectable audio tracks for this stream.';

  @override
  String get playerIntroSheetBody =>
      'Save one intro range per series; every episode uses it to offer Skip Intro (or skip automatically if enabled in Settings → Playback).';

  @override
  String get playerIntroNoSaved => 'No saved intro for this series yet.';

  @override
  String playerIntroSavedRange(String start, String end) {
    return 'Saved intro: $start – $end';
  }

  @override
  String playerIntroPending(String time) {
    return 'Pending start: $time · play to the end of the intro, then set the end.';
  }

  @override
  String playerCurrentPosition(String time) {
    return 'Current position: $time';
  }

  @override
  String get playerSetIntroStart => 'Set intro start here';

  @override
  String playerMarksStart(String time) {
    return 'Marks $time as the intro start';
  }

  @override
  String get playerSetIntroEnd => 'Set intro end here';

  @override
  String get playerSetStartFirst => 'Set the start first';

  @override
  String playerSavesRange(String start, String end) {
    return 'Saves $start – $end for this series';
  }

  @override
  String get playerMovePastStart => 'Move a little past the start first';

  @override
  String get playerClearIntro => 'Clear intro markers';

  @override
  String get playerClearIntroSubtitle =>
      'Removes the saved range and any pending start';

  @override
  String playerGuideChannels(int count) {
    return '$count channels';
  }

  @override
  String get playerGuideSearchHint => 'Type a channel number or name';

  @override
  String get playerGuideNoMatch => 'No channels match that number or name.';

  @override
  String get settingsAudioLanguage => 'Preferred audio language';

  @override
  String get settingsAudioLanguageBody =>
      'Auto-pick prefers sources and audio tracks in this language. If the current source doesn\'t have it, the player can try other sources.';

  @override
  String get audioLanguageAny => 'Any language';

  @override
  String get audioLanguageSheetNote =>
      'You can always change the audio track from the player.';

  @override
  String get settingsPreferLighter => 'Play lighter streams first';

  @override
  String get settingsPreferLighterSubtitle =>
      'Auto-pick tries the lightest source first (smaller file / lower resolution) for faster starts and less data. The source list still shows quality order.';

  @override
  String get playerChangeSource => 'Change source';

  @override
  String get playerSourcesSheetTitle => 'Sources';

  @override
  String get playerSourcesSheetSubtitle =>
      'Ordered by quality. Pick a provider or a source to play.';

  @override
  String get playerAllProviders => 'All providers';

  @override
  String get playerCurrentSource => 'Playing';

  @override
  String get playerSourceSwitchFailed =>
      'Could not play that source. Keeping the current one.';

  @override
  String playerSourceSwitched(String provider) {
    return 'Playing from $provider';
  }

  @override
  String get playerBrightness => 'Brightness';

  @override
  String get playerVolume => 'Volume';

  @override
  String get playerRotateLandscape => 'Landscape';

  @override
  String get playerRotatePortrait => 'Portrait';

  @override
  String playerAudioAutoSelected(String label) {
    return 'Audio: $label';
  }

  @override
  String playerSearchingAudioLanguage(String language) {
    return 'Looking for audio in $language on other sources…';
  }

  @override
  String playerAudioFoundOnSource(String label, String provider) {
    return 'Audio: $label · $provider';
  }

  @override
  String playerAudioLanguageNotFound(String language) {
    return 'No audio in $language on any source. Using the current source.';
  }

  @override
  String get playerLanguageMulti => 'Multi';

  @override
  String get playerSeekBackFeedback => '−10 s';

  @override
  String get playerSeekForwardFeedback => '+10 s';

  @override
  String get playerSpeedBoostLabel => '2×';

  @override
  String get playerAudioLanguagesTitle => 'Audio language';

  @override
  String get playerAudioLanguagesHint =>
      'Pick a language. If this source doesn\'t have it, Vela looks in other sources.';

  @override
  String get playerOtherSourcesTitle => 'Other sources';

  @override
  String get playerVideoSize => 'Video size';

  @override
  String get playerVideoSizeSubtitle => 'How the video fits the screen.';

  @override
  String get playerSizeFit => 'Fit screen';

  @override
  String get playerSizeFitDesc =>
      'Show the whole video with its original shape.';

  @override
  String get playerSizeFill => 'Fill screen';

  @override
  String get playerSizeFillDesc => 'Fill the screen and crop the edges.';

  @override
  String get playerSizeStretch => 'Stretch';

  @override
  String get playerSizeStretchDesc =>
      'Fill the screen and stretch the picture.';

  @override
  String get playerSize16x9 => '16:9';

  @override
  String get playerSize16x9Desc => 'Force widescreen shape.';

  @override
  String get playerSize4x3 => '4:3';

  @override
  String get playerSize4x3Desc => 'Force classic TV shape.';

  @override
  String get playerSizeOriginal => '100%';

  @override
  String get playerSizeOriginalDesc => 'Original pixel size (1:1).';

  @override
  String playerVideoSizePicked(String label) {
    return 'Video size: $label';
  }

  @override
  String get authTabSignIn => 'Sign in';

  @override
  String get authTabSignUp => 'Sign up';

  @override
  String get authGuest => 'Continue as guest';

  @override
  String get authGuestHint =>
      'No account needed. Your sources and progress stay on this device until you create an account or sign in.';

  @override
  String get authSignInNewDeviceHint =>
      'New device? Sign in with the same email and password as your other device to restore your encrypted backup. If this email has no backup yet, Sign in creates the account on this phone and uploads your data as the first backup. Forgot your password? Tap Forgot password to get a reset code by email.';

  @override
  String get authErrSyncUnreachable =>
      'Could not reach the sync server. Check your connection and try again.';

  @override
  String get authErrCloudDamaged =>
      'Cloud data is damaged or not in a Vela sync format.';

  @override
  String get settingsGuestTitle => 'Guest';

  @override
  String get settingsGuestSubtitle => 'Local to this device · not synced';

  @override
  String get settingsGuestSyncBody =>
      'Sign in or create an account to turn on end-to-end encrypted sync. Your sources, library, progress and settings stay on this device and become your first encrypted backup when you create an account.';

  @override
  String get settingsRemoveAccount => 'Remove account from this device';

  @override
  String get settingsRemoveAccountTitle => 'Remove account from this phone?';

  @override
  String get settingsRemoveAccountBody =>
      'Your account and local data are removed from this phone. Your encrypted cloud backup stays, so you can sign in again later or create a new account with a different email.';

  @override
  String get settingsRemoveAccountAction => 'Remove';

  @override
  String get authReplaceTitle => 'Create a new account on this phone?';

  @override
  String authReplaceBody(String email) {
    return 'This phone already has an account ($email). Continuing removes it and its local data from this phone, then creates your new account. Its encrypted cloud backup stays, so you can sign in to it again later.';
  }

  @override
  String get authReplaceAction => 'Remove & create';

  @override
  String get resetEmailTitle => 'Reset your password';

  @override
  String get resetEmailBody =>
      'Enter your account email and we\'ll send you a 6-digit confirmation code. After confirming it you can set a new password; your encrypted cloud backup is then re-uploaded under the new password.';

  @override
  String get resetEmailLabel => 'Email';

  @override
  String get resetSendCode => 'Send code';

  @override
  String get resetSendingCode => 'Sending…';

  @override
  String resetCodeSent(String email) {
    return 'We sent a 6-digit code to $email. Enter it below with your new password.';
  }

  @override
  String get resetCodeLabel => '6-digit code';

  @override
  String get resetCodeRequired => 'Enter the 6-digit code from the email.';

  @override
  String resetDevCodeHint(String code) {
    return 'Dev email mode · code: $code';
  }

  @override
  String get resetErrRateLimited =>
      'Too many reset emails requested. Wait a few minutes and try again.';

  @override
  String get resetErrNotAvailable => 'Email reset is not available right now.';

  @override
  String get resetErrEmailFailed =>
      'Could not send the email. Try again later.';

  @override
  String get resetErrWrongCode =>
      'That code is wrong. Check the email and try again.';

  @override
  String get resetErrCodeExpired =>
      'That code has expired. Request a new code.';

  @override
  String get resetErrTooMany => 'Too many wrong codes. Request a new code.';

  @override
  String get resetErrSessionExpired =>
      'The reset session expired. Request a new code.';

  @override
  String get resetChangeEmail => 'Change email';

  @override
  String get playerDesktopUnsupported =>
      'Video playback isn\'t available on Windows yet. Sign in, sync, sources and library still work.';

  @override
  String get srcAddTitle => 'Add a source';

  @override
  String get srcAddSubtitle =>
      'Paste a Stremio-compatible addon manifest link.';

  @override
  String get srcAddRights =>
      'I own, or am authorized to access, the sources I add with this addon.';

  @override
  String get srcAddButton => 'Add source';

  @override
  String get srcAddFooter =>
      'Vela ships with no addons or content. Only add what you are allowed to use.';

  @override
  String get srcAddErrRights =>
      'Please confirm you are allowed to use the sources you add.';

  @override
  String get srcAddErrUrl => 'Paste an addon manifest link first.';

  @override
  String get srcAddFailed =>
      'Could not add that addon. Check the link and try again.';

  @override
  String get plTitle => 'Add M3U playlist';

  @override
  String get plSubtitleLocal =>
      'Paste M3U text or choose a local .m3u/.m3u8 file — channels stay on this device.';

  @override
  String get plSubtitleLink =>
      'Add a playlist link — channels stay on this device.';

  @override
  String get plTabLink => 'Link';

  @override
  String get plTabLocal => 'Local file or text';

  @override
  String get plNameHint => 'Name (optional)';

  @override
  String get plPickFile => 'Choose .m3u / .m3u8 file';

  @override
  String get plEpgHint => 'EPG / XMLTV link (optional)';

  @override
  String get plEpgHelper =>
      'Adds Now & Next and the TV guide. Taken from the playlist header if left empty.';

  @override
  String get plRights =>
      'I own, or am authorized to access, the channels in this playlist.';

  @override
  String get plButton => 'Add playlist';

  @override
  String get plFooter =>
      'Vela ships with no channels or playlists. Only add playlists you are allowed to use.';

  @override
  String get plErrTooLarge => 'That playlist file is too large (max 2 MB).';

  @override
  String get plErrRead => 'Could not read that file.';

  @override
  String get plErrRights =>
      'Please confirm you are allowed to use this playlist.';

  @override
  String get plErrEmptyLocal =>
      'Paste an M3U playlist or choose a local .m3u file first.';

  @override
  String get plErrEmptyLink => 'Paste an M3U playlist link first.';

  @override
  String get plErrFailed =>
      'Could not add that playlist. Check the link and try again.';

  @override
  String get spTitle => 'Sources';

  @override
  String get spRefresh => 'Refresh sources';

  @override
  String get spClose => 'Close';

  @override
  String get spErrCheckAddons =>
      'Could not check your addons for sources. Please try again.';

  @override
  String get spErrCheckSources => 'Could not check sources';

  @override
  String get spChecking => 'Checking your addons…';

  @override
  String get spNoSources => 'No sources found';

  @override
  String get spNoSourcesMsg =>
      'None of your addons returned a playable source for this title.';

  @override
  String get spNothingPlayable =>
      'Nothing here can be played directly. Details below.';

  @override
  String get spNotSupported => 'Not supported';

  @override
  String get spUnsupported => 'Unsupported';

  @override
  String get spTryAgain => 'Try again';

  @override
  String get fldNameOptional => 'Name (optional)';

  @override
  String get fldUsername => 'Username';

  @override
  String get fldPassword => 'Password';

  @override
  String get fldShowPassword => 'Show password';

  @override
  String get fldHidePassword => 'Hide password';

  @override
  String get xtTitleAdd => 'Add Xtream account';

  @override
  String get xtTitleEdit => 'Edit Xtream account';

  @override
  String get xtSubAdd =>
      'Signs in to your provider and loads its live channels.';

  @override
  String get xtSubEdit =>
      'Update the details and reconnect. Channels reload when you save.';

  @override
  String get xtServerHint => 'Server URL — e.g. http://host:port';

  @override
  String get xtRights =>
      'I own, or am authorized to access, the account and channels I add.';

  @override
  String get xtSave => 'Save changes';

  @override
  String get xtConnect => 'Connect account';

  @override
  String get xtFooter =>
      'Vela ships with no providers. Credentials are stored on this device only and are sent only to your provider.';

  @override
  String get xtErrRights =>
      'Please confirm you are allowed to use this account.';

  @override
  String get xtErrFields => 'Enter the server, username and password.';

  @override
  String get xtErrFailed =>
      'Could not connect to that account. Check the details and try again.';

  @override
  String get wdTitle => 'Add WebDAV server';

  @override
  String get wdSubtitle =>
      'Connects to your own WebDAV share and lists its folders and videos.';

  @override
  String get wdServerHint => 'Server URL — e.g. https://nas.example/dav';

  @override
  String get wdRights =>
      'I own, or am authorized to access, the media on this server.';

  @override
  String get wdConnect => 'Connect server';

  @override
  String get wdFooter =>
      'Vela ships with no servers. Credentials are kept in secure storage on this device and are sent only to your server.';

  @override
  String get wdErrRights =>
      'Please confirm you are allowed to access this server.';

  @override
  String get wdErrFields => 'Enter the server URL, username and password.';

  @override
  String get wdErrFailed =>
      'Could not connect to that server. Check the details and try again.';

  @override
  String get jfTitle => 'Add Jellyfin / Emby server';

  @override
  String get jfSubtitle =>
      'Signs in to your own server and lists its movies and episodes.';

  @override
  String get jfServerHint => 'Server URL — e.g. http://home-server:8096';

  @override
  String get jfRights =>
      'I own, or am authorized to access, the library on this server.';

  @override
  String get jfConnect => 'Connect server';

  @override
  String get jfFooter =>
      'Vela ships with no servers. Credentials are kept in secure storage on this device and are sent only to your server.';

  @override
  String get jfErrRights =>
      'Please confirm you are allowed to use this server.';

  @override
  String get jfErrFields => 'Enter the server URL, username and password.';

  @override
  String get jfErrFailed =>
      'Could not connect to that server. Check the details and try again.';

  @override
  String get accentTitle => 'Accent color';

  @override
  String get accentSubtitle =>
      'Used for buttons, highlights, focus states and the TV guide now line across the app.';

  @override
  String get themeTitle => 'Theme';

  @override
  String get themeSubtitle =>
      'Choose how Vela looks across every screen. Accent colors work with all three themes.';

  @override
  String get themeDescDark =>
      'Deep charcoal surfaces with warm off-white text — the default look.';

  @override
  String get themeDescAmoled =>
      'True black backgrounds for OLED screens — saves battery and blends into the bezel.';

  @override
  String get themeDescLight =>
      'Ink-on-paper palette for bright rooms and daylight viewing.';

  @override
  String get subTitle => 'Subtitle appearance';

  @override
  String get subSubtitle =>
      'Used for subtitles rendered by Vela in the player. Saved with your settings and synced across devices.';

  @override
  String get subPreview => 'The quick brown fox jumps over the lazy dog.';

  @override
  String get subTextSize => 'Text size';

  @override
  String get subBackground => 'Background';

  @override
  String get subTextColor => 'Text color';

  @override
  String get esTitle => 'Turn on encrypted sync';

  @override
  String get esSubtitle =>
      'Uses your Vela account password — nothing else to set up.';

  @override
  String get esPasswordHint => 'Your Vela account password';

  @override
  String get esPasswordHelper =>
      'Stays on this device and becomes the AES-256 encryption key on your other devices too when you sign in with the same email and password. It is never sent to the server.';

  @override
  String get esPrivacy =>
      'Your sources, library, progress and settings are encrypted on this device (AES-256-GCM) before upload and sync with Vela’s built-in server automatically. If this account already has cloud data it replaces the local data here; otherwise your current data becomes the first backup.';

  @override
  String get esErrFailed =>
      'Could not turn on sync. Check your connection and try again.';

  @override
  String get cusTitle => 'Customize home';

  @override
  String get cusHomeAppearance => 'Home appearance';

  @override
  String get cusHero => 'Hero spotlight';

  @override
  String get cusHeroDesc =>
      'The big banner at the top of Home. Turn it off for a poster-only layout.';

  @override
  String get cusPosterSize => 'Poster size';

  @override
  String get cusPosterSizeDesc => 'How large posters appear in Home rows.';

  @override
  String get cusSections => 'Sections on Home';

  @override
  String get cusDragHint =>
      'Hold the handle to drag sections into the order you want. Use the switch to show or hide a section.';

  @override
  String get cusReset => 'Reset to defaults';

  @override
  String get cusFooter =>
      'Catalog rows come only from addons you added. Hidden sections can be shown again at any time.';

  @override
  String get localTitle => 'Local files';

  @override
  String get localSubtitle =>
      'Play videos stored on this device. Picked files are copied into Vela’s private storage on this device only — they are never uploaded or cloud-synced.';

  @override
  String get localAddButton => 'Add video files';

  @override
  String get localNote =>
      'Uses the system picker. Max 4 GB per file. Playback uses the device video player (MP4/HLS and whatever the platform supports).';

  @override
  String get localEmpty =>
      'No local files yet. Tap Add video files to pick videos from this device.';

  @override
  String get localRemoveTitle => 'Remove local file?';

  @override
  String localRemoveBody(String name) {
    return 'This deletes Vela’s copied version of “$name” from this device. The original file where you picked it is not touched.';
  }

  @override
  String get localRemove => 'Remove';

  @override
  String get localRemoveTooltip => 'Remove local file';

  @override
  String localAddedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count local files',
      one: 'Added 1 local file',
    );
    return '$_temp0';
  }

  @override
  String get localImportFailed =>
      'Could not import that file. Check its format or size (max 4 GB).';

  @override
  String get localPickFailed => 'Could not pick files on this device.';

  @override
  String localRemovedName(String name) {
    return 'Removed $name';
  }

  @override
  String get jfLoadError => 'Could not load this library.';

  @override
  String get jfRefresh => 'Refresh library';

  @override
  String get jfEmpty => 'No movies or episodes in this library yet.';

  @override
  String get wdBrowseError => 'Could not load this folder.';

  @override
  String get wdUp => 'Up';

  @override
  String get wdRefreshFolder => 'Refresh folder';

  @override
  String get wdEmpty => 'No folders or video files here.';

  @override
  String get xtLoadError => 'Could not load the Xtream library.';

  @override
  String get xtMovies => 'Movies';

  @override
  String get xtSeries => 'Series';

  @override
  String get xtAll => 'All';

  @override
  String get xtEmptyMovies => 'No movies in this category yet.';

  @override
  String get xtEmptySeries => 'No series in this category yet.';

  @override
  String get xtEpisodesLoadError => 'Could not load episodes for this series.';

  @override
  String get xtEpisodesHint => 'Episodes · tap one to play';

  @override
  String xtEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
    );
    return '$_temp0';
  }

  @override
  String get xtNoEpisodes => 'No episodes were listed for this series.';

  @override
  String playerSubtitleDelayValue(String value) {
    return 'Subtitle delay: $value';
  }

  @override
  String get playerSubtitleDelayHint => 'Positive values show subtitles later.';

  @override
  String get playerSubtitleDelayLess => '0.5 s earlier';

  @override
  String get playerSubtitleDelayMore => '0.5 s later';

  @override
  String get playerSubtitleDelayReset => 'Reset delay';

  @override
  String get syncDetailsTitle => 'Sync details';

  @override
  String get syncDetailsStatus => 'Status';

  @override
  String get syncDetailsLastSynced => 'Last synced';

  @override
  String get syncDetailsNever => 'Not synced yet';

  @override
  String get syncDetailsChanges => 'Changes';

  @override
  String get syncDetailsPending => 'Local changes waiting to sync';

  @override
  String get syncDetailsUpToDate => 'Everything is synced';

  @override
  String syncDetailsEncryptionValue(String rounds) {
    return 'AES-256-GCM · PBKDF2 $rounds rounds';
  }

  @override
  String get syncDetailsWhatSyncs => 'What syncs';

  @override
  String get syncDetailsAddons => 'Addons';

  @override
  String get syncDetailsPlaylists => 'M3U playlists';

  @override
  String get syncDetailsXtream => 'Xtream accounts';

  @override
  String get syncDetailsServers => 'Media servers';

  @override
  String get syncDetailsLibrary => 'Library items';

  @override
  String get syncDetailsProgress => 'Watch progress';

  @override
  String get syncDetailsProfiles => 'Profiles';

  @override
  String get syncDetailsLocalNote =>
      'Local video files stay on this device and are never uploaded.';

  @override
  String get syncDetailsEncryption => 'Encryption';

  @override
  String get downloadTitle => 'Download a video';

  @override
  String get downloadSubtitle =>
      'Save a direct video file link to this device for offline playback.';

  @override
  String get downloadUrlHint => 'https://example.com/video.mp4';

  @override
  String get downloadNameHint => 'File name (optional)';

  @override
  String get downloadRights =>
      'I own, or am authorized to download, this file.';

  @override
  String get downloadSubmit => 'Download';

  @override
  String get downloadFooter =>
      'Only direct video files you own or may save. Streams, HLS playlists and addon links can’t be downloaded.';

  @override
  String get downloadPrivacy =>
      'Downloads stay on this device only — they are never uploaded or synced.';

  @override
  String get downloadErrRights =>
      'Please confirm you are allowed to save this file.';

  @override
  String get downloadErrUrl => 'Paste a video file link first.';

  @override
  String get downloadErrNotVideo =>
      'Use a direct link to a video file (mp4, webm, mov, mkv…). Playlist and stream links can’t be downloaded.';

  @override
  String get downloadButton => 'Download from link';

  @override
  String get downloadSectionTitle => 'DOWNLOADS';

  @override
  String get downloadStatusSaved => 'Saved to this device';

  @override
  String get downloadStatusFailed => 'Download failed';

  @override
  String get downloadStatusCanceled => 'Download canceled';

  @override
  String get downloadCancel => 'Cancel download';

  @override
  String get downloadDismiss => 'Dismiss';

  @override
  String downloadStarted(String name) {
    return 'Downloading $name…';
  }

  @override
  String downloadOfTotal(String received, String total) {
    return '$received of $total';
  }

  @override
  String get playerCheckSources => 'Check sources';

  @override
  String get playerStreamDetails => 'Stream details';

  @override
  String get playerStreamDetailsHint =>
      'What Vela tried for this title. Copy it when reporting a playback problem.';

  @override
  String get playerStreamDetailsCopy => 'Copy details';

  @override
  String get playerStreamDetailsCopied => 'Details copied';

  @override
  String get playerStreamDetailsEmpty => 'No sources were tried yet.';

  @override
  String playerStreamDetailsEngine(String engine) {
    return 'Engine: $engine';
  }

  @override
  String get playerTryMpv => 'Try with mpv engine';

  @override
  String get playerMpvTried => 'mpv engine';

  @override
  String get authSwitchTitle => 'Replace the account on this device?';

  @override
  String authSwitchBody(String oldEmail, String newEmail) {
    return 'This device still has a local account ($oldEmail). Signing in as $newEmail removes that local account and its local data from this device, then restores your encrypted cloud data for $newEmail. The other account’s cloud backup stays untouched.';
  }

  @override
  String authSwitchNoBackupBody(String oldEmail, String newEmail) {
    return 'This device still has a local account ($oldEmail). Signing in as $newEmail removes that local account and its local data from this device. $newEmail has no encrypted cloud backup yet, so it starts fresh here and uploads this device as its first backup.';
  }

  @override
  String get authSwitchAction => 'Remove & sign in';

  @override
  String get pinResetTitle => 'Reset Main PIN';

  @override
  String get pinResetBody =>
      'Confirm it’s you with the Vela account password used to sign in on this device, then choose a new 4-digit PIN for Main. Only Main can be recovered here.';

  @override
  String get pinResetAccountPasswordHint => 'Vela account password';

  @override
  String get pinResetNewPinHint => 'New 4-digit PIN';

  @override
  String get pinResetConfirmHint => 'Confirm new PIN';

  @override
  String get pinResetErrAccountPassword => 'Enter your Vela account password.';

  @override
  String get pinResetErrNewPin => 'Enter a new 4-digit PIN.';

  @override
  String get pinResetErrMismatch => 'PINs do not match.';

  @override
  String get pinResetErrWrongPassword => 'Wrong account password.';

  @override
  String get pinResetSubmit => 'Reset PIN';

  @override
  String get recoverTitle => 'Recover Main access';

  @override
  String get recoverBody =>
      'Forgot both? Confirm the account email stored on this device, then choose a new Vela account password and a new 4-digit PIN for Main. Recovery is device-local — no email is sent in this version.';

  @override
  String get recoverEmailHint => 'Account email';

  @override
  String get recoverNewPasswordHint => 'New account password (8+ characters)';

  @override
  String get recoverNewPinHint => 'New 4-digit PIN for Main';

  @override
  String get recoverErrEmail => 'Enter your account email.';

  @override
  String get recoverErrPasswordShort =>
      'Use at least 8 characters for your new account password.';

  @override
  String get recoverErrNewPin => 'Choose a new 4-digit PIN.';

  @override
  String get recoverErrFailed =>
      'Could not reset access. Check the email and try again.';

  @override
  String get recoverSubmit => 'Reset password & PIN';

  @override
  String get recoverBusy => 'Recovering…';

  @override
  String get cusSectionContinueSubtitle => 'Titles you are part-way through';

  @override
  String get cusSectionLibrarySubtitle => 'Your saved watchlist';

  @override
  String get cusSectionLocalSubtitle => 'Your own videos on this device';

  @override
  String cusSectionCatalogSubtitle(String addon) {
    return 'Catalog · $addon';
  }

  @override
  String get syncMsgBackupCreated => 'Encrypted backup created in the cloud';

  @override
  String get syncMsgRestored => 'Restored your data from the cloud';

  @override
  String get syncMsgRestoredUpgraded =>
      'Restored your data from the cloud · security upgraded';

  @override
  String get syncMsgSynced => 'Synced to the cloud';

  @override
  String get syncMsgUpdated => 'Updated from the cloud';

  @override
  String get syncMsgUpToDate => 'Up to date';

  @override
  String get syncMsgMerged => 'Merged changes from another device';

  @override
  String syncMsgMergedConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Merged changes from another device · $count conflicts resolved',
      one: 'Merged changes from another device · 1 conflict resolved',
    );
    return '$_temp0';
  }

  @override
  String get syncMsgReset => 'Password reset · new encrypted backup uploaded';

  @override
  String get syncErrWrongPassphrase =>
      'Wrong passphrase for the existing cloud data on this account.';

  @override
  String get syncErrNewerFormat =>
      'Cloud data uses a newer security format. Turn sync off and on again with your passphrase.';

  @override
  String get syncErrDamaged =>
      'Cloud data is damaged or not in a Vela sync format.';

  @override
  String get syncErrGeneric =>
      'Could not sync right now. Check the sync server and your connection.';

  @override
  String syncErrServerStatus(String code) {
    return 'Sync server responded with an error ($code).';
  }

  @override
  String get syncErrUnexpected =>
      'The sync server returned an unexpected response.';

  @override
  String get syncErrTimeout => 'The sync server took too long to respond.';

  @override
  String get syncErrUnreachable =>
      'Could not reach the sync server. Check the URL and your connection.';

  @override
  String get syncErrSecure =>
      'Could not make a secure connection to the sync server.';

  @override
  String get syncErrInvalid => 'The sync server returned an invalid response.';

  @override
  String get syncErrTooLarge =>
      'Your library and settings are too large to sync.';

  @override
  String get syncErrSignInFirst => 'Sign in to your Vela account first.';

  @override
  String get addonErrNotFound =>
      'That addon does not offer this resource (404).';

  @override
  String addonErrResponded(String code) {
    return 'The addon responded with an error ($code).';
  }

  @override
  String get addonErrTimeout => 'The addon took too long to respond.';

  @override
  String get addonErrUnreachable =>
      'Could not reach that addon. Check the link and your connection.';

  @override
  String get addonErrSecure =>
      'Could not make a secure connection to that addon.';

  @override
  String get addonErrInvalidJson => 'That URL did not return valid JSON.';

  @override
  String get addonErrUnexpected => 'The addon returned an unexpected response.';

  @override
  String get addonErrInvalidManifest =>
      'That link is not a valid addon manifest.';

  @override
  String get addonErrBadScheme =>
      'That link needs to start with http:// or https://';

  @override
  String get addonErrPasteLink => 'Paste an addon manifest link first.';

  @override
  String get addonErrAlreadyAdded => 'That addon is already added.';

  @override
  String get addonErrLoadFailed => 'Could not load this addon.';

  @override
  String addonErrRequestFailed(String code) {
    return 'Request failed ($code).';
  }

  @override
  String get addonErrRequestTimeout => 'The request timed out.';

  @override
  String get addonErrConnect => 'Could not connect to that source.';

  @override
  String dlErrServer(String code) {
    return 'The server returned HTTP $code.';
  }

  @override
  String get dlErrTooLarge => 'That file is too large (max 4 GB).';

  @override
  String get dlErrNotVideo => 'That link did not return a video file.';

  @override
  String get dlErrUnreachable =>
      'Could not reach that link. Check the URL and your connection.';

  @override
  String get dlErrTimeout => 'The download timed out.';

  @override
  String get dlErrFailed => 'Could not download that file.';

  @override
  String get dlErrSave => 'Could not save the file on this device.';
}
