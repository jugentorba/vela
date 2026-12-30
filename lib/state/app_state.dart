import 'dart:async';
import 'dart:convert';
import 'dart:io' show FileSystemException, SocketException;

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../core/addon_client.dart';
import '../core/biometric_auth.dart';
import '../core/download_policy.dart';
import '../core/jellyfin_client.dart';
import '../core/m3u.dart';
import '../core/search_rank.dart';
import '../core/profile_pin.dart';
import '../core/xmltv.dart';
import '../core/xtream_client.dart';
import '../core/stream_ranker.dart';
import '../core/subtitle_style.dart';
import '../core/video_fit.dart';
import '../core/sync_client.dart';
import '../core/sync_crypto.dart';
import '../core/sync_merge.dart';
import '../core/webdav_client.dart';
import '../data/account_store.dart';
import '../data/local_media_store.dart';
import '../data/storage.dart';
import '../models/models.dart';
import '../theme.dart';

class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState(
    this._storage,
    this._accounts, {
    this.pinMaxAttempts = 5,
    this.pinCooldown = const Duration(seconds: 30),
    this.localMediaStore,
    this.webDavClient,
    this.jellyfinClient,
    this.biometricAuthenticator,
    this.downloadClientFactory,
    this.autoSyncAfterSignIn = true,
    SyncClient? syncClient,
    AddonClient? addonClient,
  })  : _syncHttpClient = syncClient ?? SyncClient(),
        _client = addonClient ?? AddonClient();

  final Storage _storage;
  final AccountStore _accounts;

  /// Wrong PIN attempts allowed before a cooldown starts, and how long the
  /// cooldown lasts. Injectable for tests; defaults to 5 attempts / 30 s.
  final int pinMaxAttempts;
  final Duration pinCooldown;
  LocalMediaStore? localMediaStore;
  WebDavClient? webDavClient;
  JellyfinClient? jellyfinClient;

  /// HTTP client factory used for offline file downloads (injectable for tests).
  final http.Client Function()? downloadClientFactory;

  /// Optional biometric authenticator override (tests); production uses
  /// [BiometricAuth.instance] (local_auth).
  final BiometricAuthenticator? biometricAuthenticator;

  /// The auth screen turns encrypted cloud sync on automatically after a
  /// successful sign-in / sign-up / password reset. Defaults to true; tests
  /// that submit the auth form without a backend can switch it off.
  final bool autoSyncAfterSignIn;
  final Map<String, int> _pinFailures = {};
  final Map<String, int> _pinLockedUntil = {};
  final AddonClient _client;
  final XtreamClient _xtreamClient = XtreamClient();
  final SyncClient _syncHttpClient;

  bool ready = false;
  bool onboarded = false;
  bool catalogsLoading = false;
  Future<void>? _refreshSourcesInFlight;
  Future<void>? _reloadCatalogsLoop;
  bool _reloadCatalogsRequested = false;
  List<CatalogRow> _reloadCatalogsFallback = const [];
  bool _reloadCatalogsNotifyStart = true;

  LocalAccount? account;
  bool get signedIn => account != null;

  /// Device-local guest session: no account, no cloud sync, data stays on
  /// this device. Only offered while there is no local account on the device.
  bool guest = false;

  /// True when the app can be used right now: signed in, or in guest mode.
  bool get hasSession => signedIn || guest;

  /// Hint set when leaving guest mode so the auth screen opens on Sign in
  /// (or Create account); consumed by the auth screen.
  bool authPreferSignIn = false;

  /// While true, [notifyListeners] is deferred (used for new-device sign-in so
  /// the gate switches only once the account and its restored data are ready).
  bool _batchNotify = false;

  /// Viewer profiles. The default profile keeps the legacy storage keys.
  List<Profile> profiles = [];
  String activeProfileId = Profile.defaultId;
  Profile get activeProfile {
    for (final p in profiles) {
      if (p.id == activeProfileId) return p;
    }
    return profiles.isNotEmpty ? profiles.first : const Profile(id: Profile.defaultId, name: 'Main', createdAt: 0);
  }
  bool get hasMultipleProfiles => profiles.length > 1;

  /// Session-only unlock flag for the active profile. A PIN-locked profile
  /// starts locked on app launch / restore until its PIN is verified.
  bool profileUnlocked = true;
  bool get isActiveProfileLocked => activeProfile.hasPin && !profileUnlocked;

  /// Only the owner profile ("Main") may add/rename/delete profiles or set,
  /// reset and remove profile PINs, and only while its session is unlocked.
  bool get canManageProfiles =>
      activeProfileId == Profile.defaultId && !isActiveProfileLocked;
  bool get hasLocalAccount => _accounts.hasAccount;
  String? get knownAccountEmail => _accounts.knownEmail;

  List<AddonConfig> addons = [];
  final Map<String, AddonManifest> manifests = {};
  final Map<String, String> addonErrors = {};
  List<CatalogRow> catalogRows = [];

  List<PlaylistConfig> playlists = [];
  final Map<String, List<IptvChannel>> _playlistChannels = {};
  final Map<String, String> playlistErrors = {};
  List<String> _favoriteChannelIds = [];
  bool playlistsLoading = false;
  EpgData epg = EpgData.empty;
  bool epgLoading = false;
  String? epgError;

  List<XtreamAccount> xtreamAccounts = [];
  final Map<String, List<IptvChannel>> _xtreamChannels = {};
  final Map<String, String> xtreamErrors = {};
  bool xtreamLoading = false;

  SyncConfig? syncConfig;
  bool syncBusy = false;
  String? syncError;
  String? syncMessage;
  Timer? _autoSyncDebounce;
  Timer? _syncPeriodicTimer;
  bool _lifecycleObserved = false;

  List<MediaItem> _library = [];
  Map<String, ProgressEntry> _progress = {};
  Map<String, IntroMarker> introMarkers = {};

  /// User's own video files copied into app storage on this device (never synced).
  List<LocalMediaFile> localMedia = [];
  List<DownloadTask> _downloads = [];
  final Map<String, http.Client> _downloadClients = {};
  final Set<String> _canceledDownloads = {};
  int _downloadSeq = 0;

  /// User-provided media servers (WebDAV; credentials in secure storage + encrypted sync).
  List<MediaServerConfig> mediaServers = [];
  AppSettings settings = const AppSettings();

  // ---------------------------------------------------------------- lifecycle

  Future<void> init() async {
    account = _accounts.signedInAccount;
    // A persisted guest session only counts while no local account exists.
    guest = account == null && !_accounts.hasAccount && _storage.guestSession;
    if (account != null || guest) {
      _readLocalUserData();
    } else {
      // Signed out: keep the last picked UI language on the sign-in screen.
      settings = AppSettings(language: _storage.loadUiLanguage());
    }
    ready = true;
    notifyListeners();
    if (account != null || guest) {
      unawaited(refreshSources());
      unawaited(refreshPlaylists());
      unawaited(refreshXtream());
      unawaited(refreshBiometricAvailability());
      if (account != null) _maybeAutoSync();
    }
    _startSyncRuntimeIfNeeded();
  }

  /// Reads the signed-in user's local data into memory.
  void _readLocalUserData() {
    _stopSyncRuntime();
    _ensureLifecycleObserver();
    onboarded = _storage.onboarded;
    // Normalize on load so old or hand-edited configs that include
    // "manifest.json" (or a trailing slash) still resolve correctly.
    addons = _storage.loadAddons().map((cfg) {
      try {
        return AddonConfig(url: AddonClient.normalizeBaseUrl(cfg.url), enabled: cfg.enabled);
      } catch (_) {
        return cfg;
      }
    }).toList();
    // Profiles: default to a single "Main" profile stored under the legacy
    // keys so existing data and single-profile devices keep working.
    profiles = _storage.loadProfiles();
    if (profiles.isEmpty) {
      profiles = [const Profile(id: Profile.defaultId, name: 'Main', createdAt: 0)];
      unawaited(_storage.saveProfiles(profiles));
    }
    final savedProfileId = _storage.loadActiveProfileId();
    activeProfileId = profiles.any((p) => p.id == savedProfileId) ? savedProfileId! : profiles.first.id;
    profileUnlocked = !activeProfile.hasPin;
    _library = _storage.loadLibrary(profileId: activeProfileId);
    _progress = _storage.loadProgress(profileId: activeProfileId);
    localMedia = _storage.loadLocalMedia();
    mediaServers = _storage.loadMediaServers();
    introMarkers = _storage.loadIntroMarkers();
    settings = _storage.loadSettings(profileId: activeProfileId);
    VelaColors.applyAccent(settings.accent);
    VelaColors.applyTheme(settings.theme);
    playlists = _storage.loadPlaylists();
    _favoriteChannelIds = [..._storage.loadChannelFavorites(profileId: activeProfileId)];
    _playlistChannels.clear();
    playlistErrors.clear();
    _pinFailures.clear();
    _pinLockedUntil.clear();
    final pinGuard = _storage.loadPinGuard();
    pinGuard.forEach((id, value) {
      if (value is! Map) return;
      final m = Map<String, dynamic>.from(value);
      final failures = (m['failures'] as num?)?.toInt() ?? 0;
      final until = (m['lockedUntil'] as num?)?.toInt() ?? 0;
      if (failures > 0) _pinFailures[id] = failures;
      if (until > 0) _pinLockedUntil[id] = until;
    });
    epg = EpgData.empty;
    epgLoading = false;
    epgError = null;
    xtreamAccounts = _storage.loadXtreamAccounts();
    _xtreamChannels.clear();
    xtreamErrors.clear();
    xtreamLoading = false;
    syncConfig = account != null ? _storage.loadSyncConfig() : null;
    syncBusy = false;
    syncError = null;
    syncMessage = null;
    catalogRows = [];
    manifests.clear();
    addonErrors.clear();
  }

  void _clearInMemoryUserData() {
    _stopSyncRuntime();
    onboarded = false;
    profiles = [];
    activeProfileId = Profile.defaultId;
    profileUnlocked = true;
    _pinFailures.clear();
    _pinLockedUntil.clear();
    addons = [];
    manifests.clear();
    addonErrors.clear();
    catalogRows = [];
    catalogsLoading = false;
    _library = [];
    _progress = {};
    localMedia = [];
    mediaServers = [];
    introMarkers = {};
    // Reset per-profile settings but keep the device-level UI language so the
    // sign-in and onboarding screens stay in the language the user picked.
    settings = AppSettings(language: _storage.loadUiLanguage());
    VelaColors.applyAccent('ember');
    VelaColors.applyTheme('dark');
    playlists = [];
    _playlistChannels.clear();
    playlistErrors.clear();
    _favoriteChannelIds = [];
    playlistsLoading = false;
    epg = EpgData.empty;
    epgLoading = false;
    epgError = null;
    xtreamAccounts = [];
    _xtreamChannels.clear();
    xtreamErrors.clear();
    xtreamLoading = false;
    syncConfig = null;
    syncBusy = false;
    syncError = null;
    syncMessage = null;
  }

  // ------------------------------------------------------------------ account

  Future<void> createAccount({
    required String email,
    required String name,
    required String password,
  }) async {
    final created = await _accounts.createAccount(email: email, name: name, password: password);
    account = created;
    guest = false;
    authPreferSignIn = false;
    await _storage.setGuestSession(false);
    _readLocalUserData();
    notifyListeners();
    unawaited(refreshSources());
    unawaited(refreshPlaylists());
    unawaited(refreshXtream());
    _maybeAutoSync();
  }

  /// Signs in on this device.
  ///
  /// * With a local account on the device: verifies the stored account as
  ///   before (device-local credentials).
  /// * On a brand-new device (no local account yet): verifies the email +
  ///   password against the encrypted cloud backup (built-in server), creates
  ///   the local account and restores the backup — so the same Vela account
  ///   can be opened on another phone/tablet and its sources, library,
  ///   progress and settings come back.
  Future<void> signIn({required String email, required String password}) async {
    if (!_accounts.hasAccount) {
      await _signInWithCloud(email: email, password: password);
      return;
    }
    final signed = await _accounts.signIn(email: email, password: password);
    account = signed;
    guest = false;
    authPreferSignIn = false;
    await _storage.setGuestSession(false);
    _readLocalUserData();
    notifyListeners();
    unawaited(refreshSources());
    unawaited(refreshPlaylists());
    unawaited(refreshXtream());
    _maybeAutoSync();
  }

  /// Result of checking email + password against the encrypted cloud copy
  /// without changing anything on this device.
  Future<CloudSignInCheck> checkCloudSignIn({required String email, required String password}) async {
    final normalized = email.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalized) || password.length < 8) {
      return CloudSignInCheck.wrongCredentials;
    }
    final server = kDefaultSyncServerUrl;
    SyncKeys keys = await deriveSyncKeys(email: normalized, passphrase: password);
    SyncRemoteState? remote;
    try {
      remote = await _syncHttpClient.pull(serverUrl: server, accountId: keys.accountId, authToken: keys.authToken);
    } on SyncException catch (e) {
      if (e.statusCode != 401) return CloudSignInCheck.unreachable;
      // The account id exists but rejects the v2 auth token: wrong password,
      // or a legacy (pre-M27, 60k KDF) cloud copy. Try the legacy key.
      final legacy = await deriveLegacySyncKeys(email: normalized, passphrase: password);
      try {
        remote = await _syncHttpClient.pull(serverUrl: server, accountId: legacy.accountId, authToken: legacy.authToken);
        keys = legacy;
      } on SyncException catch (le) {
        return le.statusCode == 401 ? CloudSignInCheck.wrongCredentials : CloudSignInCheck.unreachable;
      }
    }
    if (remote == null) return CloudSignInCheck.noBackup;
    try {
      final plain = await SyncPayloadCodec.decrypt(remote.blob, keys.keyBytes);
      if (jsonDecode(plain) is! Map) return CloudSignInCheck.damaged;
    } on SyncCryptoException {
      return CloudSignInCheck.wrongCredentials;
    } on FormatException {
      return CloudSignInCheck.damaged;
    }
    return CloudSignInCheck.verified;
  }

  /// Error messages for new-device cloud sign-in (also mapped in
  /// `localizedAuthError` for Spanish).
  static const String authErrSyncUnreachable =
      'Could not reach the sync server. Check your connection and try again.';
  static const String authErrCloudDamaged = 'Cloud data is damaged or not in a Vela sync format.';

  /// New-device sign-in: proves the credentials against the encrypted cloud
  /// copy (the auth token is derived from email + password, so the server's
  /// 200/401 answer tells us whether this email has a backup and whether the
  /// password is right — without revealing either to the server), then creates
  /// the device-local account and restores the backup. Nothing local is
  /// created unless verification succeeds.
  ///
  /// When this email has **no cloud backup yet** (404) there is nothing to
  /// verify against, so Sign in simply creates the account on this device with
  /// the entered email + password and starts the first encrypted backup
  /// (enableSync uploads when the cloud copy is missing).
  Future<void> _signInWithCloud({required String email, required String password}) async {
    final normalized = email.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalized)) {
      throw const AuthException('Enter a valid email address.');
    }
    if (password.length < 8) {
      throw const AuthException('Email or password is incorrect.');
    }
    final server = kDefaultSyncServerUrl;
    final v2 = await deriveSyncKeys(email: normalized, passphrase: password);
    SyncKeys active = v2;
    SyncRemoteState? remote;
    try {
      remote = await _syncHttpClient.pull(serverUrl: server, accountId: v2.accountId, authToken: v2.authToken);
    } on SyncException catch (e) {
      if (e.statusCode != 401) {
        throw const AuthException(authErrSyncUnreachable);
      }
      // The account id exists but rejects the v2 auth token: the password is
      // wrong, or the cloud copy predates M27 (legacy 60k KDF). Try legacy.
      final legacy = await deriveLegacySyncKeys(email: normalized, passphrase: password);
      try {
        remote = await _syncHttpClient.pull(serverUrl: server, accountId: v2.accountId, authToken: legacy.authToken);
        active = legacy;
      } on SyncException catch (le) {
        if (le.statusCode == 401) throw const AuthException('Email or password is incorrect.');
        throw const AuthException(authErrSyncUnreachable);
      }
    }
    if (remote != null) {
      // Make sure the backup really decrypts with the accepted key before a
      // local account is created (wrong key / damaged blob stops here).
      try {
        final plain = await SyncPayloadCodec.decrypt(remote.blob, active.keyBytes);
        if (jsonDecode(plain) is! Map) throw const FormatException('bad payload');
      } on SyncCryptoException {
        throw const AuthException('Email or password is incorrect.');
      } on FormatException {
        throw const AuthException(authErrCloudDamaged);
      }
    }

    // Verified (or no cloud copy exists yet: then this is the first device for
    // this email). Create the device-local account with these credentials and
    // restore the backup — or upload this device's data as the first backup —
    // before the gate switches screens.
    _batchNotify = true;
    LocalAccount? created;
    try {
      created = await _accounts.createAccount(email: normalized, name: '', password: password);
      account = created;
      guest = false;
      authPreferSignIn = false;
      await _storage.setGuestSession(false);
      _readLocalUserData();
      try {
        await enableSync(passphrase: password);
      } on SyncException catch (e) {
        // Credentials are verified; a transient failure here is retried by the
        // auth screen's autoEnableSync / the sync runtime.
        syncError ??= e.message;
      }
    } on AuthException {
      rethrow;
    } catch (_) {
      if (created != null && account?.email == created.email) {
        await _accounts.deleteAccount();
        account = null;
        _clearInMemoryUserData();
      }
      throw const AuthException(authErrSyncUnreachable);
    } finally {
      _batchNotify = false;
      notifyListeners();
    }
    if (account != null) {
      unawaited(refreshSources());
      unawaited(refreshPlaylists());
      unawaited(refreshXtream());
      unawaited(refreshBiometricAvailability());
    }
  }

  /// Sync status line after a successful email-verified password reset.
  static const String resetSyncMessage = 'Password reset · new encrypted backup uploaded';

  static bool _validEmail(String email) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

  /// True when the built-in sync server can send password-reset confirmation
  /// emails (an email provider is configured on the server).
  Future<bool> emailResetAvailable() async {
    try {
      final cfg = await _syncHttpClient.resetConfig(serverUrl: kDefaultSyncServerUrl);
      return cfg.available;
    } catch (_) {
      return false;
    }
  }

  /// Requests a 6-digit password-reset confirmation code by email. Returns the
  /// code only when the server runs in dev-email mode (local tests); in
  /// production the code arrives solely in the email inbox.
  Future<String?> requestPasswordResetCode(String email) async {
    final normalized = email.trim().toLowerCase();
    if (!_validEmail(normalized)) {
      throw const AuthException('Enter a valid email address.');
    }
    try {
      final result = await _syncHttpClient.requestPasswordReset(serverUrl: kDefaultSyncServerUrl, email: normalized);
      return result.devCode;
    } on SyncException catch (e) {
      throw AuthException(e.message);
    }
  }

  /// Email-verified password reset. Verifies the emailed code, sets
  /// [newPassword] for the device-local account (same email as this account,
  /// or a new local account on a phone without one) and replaces the encrypted
  /// cloud copy with a fresh snapshot encrypted under the key derived from
  /// [newPassword] — a cloud copy made with the old password cannot be
  /// decrypted without that old password, so it is replaced.
  Future<void> resetPasswordWithEmailCode({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (!_validEmail(normalized)) {
      throw const AuthException('Enter a valid email address.');
    }
    if (newPassword.length < 8) {
      throw const AuthException('Use at least 8 characters for your new password.');
    }
    final local = _accounts.loadAccount();
    if (local != null && local.email != normalized) {
      throw const AuthException('That email doesn’t match the account on this device.');
    }
    final String resetToken;
    try {
      resetToken = await _syncHttpClient.verifyPasswordResetCode(
        serverUrl: kDefaultSyncServerUrl,
        email: normalized,
        code: code.trim(),
      );
    } on SyncException catch (e) {
      throw AuthException(e.message);
    }

    // Code verified: update / create the local account and load local data.
    if (local != null) {
      account = await _accounts.resetPasswordWithEmail(email: normalized, newPassword: newPassword);
    } else {
      account = await _accounts.createAccount(email: normalized, name: '', password: newPassword);
    }
    guest = false;
    authPreferSignIn = false;
    await _storage.setGuestSession(false);
    _readLocalUserData();

    // Fresh cloud copy under keys derived from the new password.
    final keys = await deriveSyncKeys(email: normalized, passphrase: newPassword);
    final localPayload = _encodeSyncPayload();
    final blob = await SyncPayloadCodec.encrypt(localPayload, keys.keyBytes);
    final now = DateTime.now().millisecondsSinceEpoch;
    // Drop the old (now stale) sync config before replacing the cloud copy.
    syncConfig = null;
    await _storage.clearSyncConfig();
    await _storage.clearSyncBaseBlob();
    try {
      final pushed = await _syncHttpClient.resetCloudCopy(
        serverUrl: kDefaultSyncServerUrl,
        accountId: keys.accountId,
        resetToken: resetToken,
        newAuthToken: keys.authToken,
        blob: blob,
        deviceName: _deviceLabel(),
      );
      syncConfig = SyncConfig(
        serverUrl: kDefaultSyncServerUrl,
        keyBase64: base64Encode(keys.keyBytes),
        lastRevision: pushed.revision,
        lastSyncedAt: pushed.updatedAt > 0 ? pushed.updatedAt : now,
        lastSyncedHash: syncPayloadHash(localPayload),
        enabled: true,
        kdfVersion: kSyncKdfVersion,
      );
      await _storage.saveSyncConfig(syncConfig!);
      await _saveSyncBase(localPayload, keys.keyBytes);
      await _storage.setSyncOptOut(false);
      syncError = null;
      syncMessage = resetSyncMessage;
      _startSyncRuntimeIfNeeded();
    } on SyncException catch (e) {
      // Local password is already reset and the account is signed in; the
      // cloud copy could not be replaced. Surface it in Settings → Sync.
      syncError = e.message;
    }
    notifyListeners();
    unawaited(refreshSources());
    unawaited(refreshPlaylists());
    unawaited(refreshXtream());
    unawaited(refreshBiometricAvailability());
  }

  /// Starts a device-local guest session: no account, no cloud sync, data
  /// stays on this device. Only allowed while no local account exists on the
  /// device (so guest mode can never bypass a signed-out account's password
  /// or a profile PIN).
  Future<void> continueAsGuest() async {
    if (!signedIn && _accounts.hasAccount) {
      throw const AuthException('An account already exists on this device. Sign in or delete it first.');
    }
    guest = true;
    authPreferSignIn = false;
    await _storage.setGuestSession(true);
    _readLocalUserData();
    syncConfig = null;
    notifyListeners();
    unawaited(refreshSources());
    unawaited(refreshPlaylists());
    unawaited(refreshXtream());
    unawaited(refreshBiometricAvailability());
  }

  /// Leaves guest mode (guest data stays on this device) and shows the auth
  /// screen. [preferSignIn] opens it on the Sign in tab instead of Sign up.
  Future<void> exitGuest({bool preferSignIn = false}) async {
    if (!guest) return;
    guest = false;
    authPreferSignIn = preferSignIn;
    await _storage.setGuestSession(false);
    _clearInMemoryUserData();
    notifyListeners();
  }

  /// Device-local account recovery: resets the password when [email] matches
  /// the account on this device, then signs in with the new password.
  Future<void> resetPasswordWithEmail({required String email, required String newPassword}) async {
    account = await _accounts.resetPasswordWithEmail(email: email, newPassword: newPassword);
    guest = false;
    authPreferSignIn = false;
    await _storage.setGuestSession(false);
    _readLocalUserData();
    notifyListeners();
    unawaited(refreshSources());
    unawaited(refreshPlaylists());
    unawaited(refreshXtream());
    _maybeAutoSync();
  }

  Future<void> signOut() async {
    if (guest) {
      // Ending a guest session keeps the device-local data so "Continue as
      // guest" can pick it up again.
      guest = false;
      await _storage.setGuestSession(false);
      _clearInMemoryUserData();
      notifyListeners();
      return;
    }
    await _accounts.signOut();
    account = null;
    _clearInMemoryUserData();
    notifyListeners();
  }

  /// Removes the account and all local data from this device while KEEPING
  /// the encrypted cloud backup (unlike [deleteAccount], which deletes the
  /// remote copy too). Lets the user create an account with a different email
  /// on this device, or sign in to the same account again later.
  Future<void> removeLocalAccount() async {
    for (final f in localMedia) {
      try {
        final store = await _mediaStore();
        await store.deleteFile(f);
      } catch (_) {}
    }
    _stopSyncRuntime();
    await _accounts.deleteAccount();
    await _storage.clearUserData();
    account = null;
    guest = false;
    authPreferSignIn = false;
    await _storage.setGuestSession(false);
    await _storage.setSyncOptOut(false);
    _clearInMemoryUserData();
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    final cfg = syncConfig;
    final acct = account;
    if (cfg != null && cfg.enabled && acct != null) {
      // Best-effort: remove the encrypted cloud copy too before deleting local data.
      try {
        final keyBytes = base64Decode(cfg.keyBase64);
        await _syncHttpClient.deleteRemote(
          serverUrl: cfg.serverUrl,
          accountId: syncAccountIdForEmail(acct.email),
          authToken: syncAuthTokenForKey(keyBytes),
        );
      } catch (_) {
        // The local key is erased below, so a leftover cloud blob stays unreadable.
      }
    }
    for (final f in localMedia) {
      try {
        final store = await _mediaStore();
        await store.deleteFile(f);
      } catch (_) {}
    }
    await _accounts.deleteAccount();
    await _storage.clearUserData();
    account = null;
    guest = false;
    authPreferSignIn = false;
    await _storage.setGuestSession(false);
    await _storage.setSyncOptOut(false);
    _clearInMemoryUserData();
    notifyListeners();
  }

  Future<void> updateDisplayName(String name) async {
    account = await _accounts.updateName(name);
    notifyListeners();
  }

  // ---------------------------------------------------------------- profiles

  void _loadActiveProfileData() {
    _library = _storage.loadLibrary(profileId: activeProfileId);
    _progress = _storage.loadProgress(profileId: activeProfileId);
    settings = _storage.loadSettings(profileId: activeProfileId);
    // Remember the active profile's language for the signed-out screens.
    unawaited(_storage.saveUiLanguage(settings.language));
    VelaColors.applyAccent(settings.accent);
    VelaColors.applyTheme(settings.theme);
    _favoriteChannelIds = [..._storage.loadChannelFavorites(profileId: activeProfileId)];
  }

  void _ensureProfiles() {
    if (profiles.isEmpty) {
      profiles = [const Profile(id: Profile.defaultId, name: 'Main', createdAt: 0)];
    }
    if (!profiles.any((p) => p.id == activeProfileId)) {
      activeProfileId = profiles.first.id;
    }
  }

  int pinCooldownRemaining(String profileId) {
    final until = _pinLockedUntil[profileId] ?? 0;
    final remainMs = until - DateTime.now().millisecondsSinceEpoch;
    if (remainMs <= 0) return 0;
    return (remainMs / 1000).ceil();
  }

  int pinAttemptsLeft(String profileId) {
    final left = pinMaxAttempts - (_pinFailures[profileId] ?? 0);
    return left < 0 ? 0 : left;
  }

  Future<void> _persistPinGuard() async {
    final data = <String, dynamic>{};
    final ids = <String>{..._pinFailures.keys, ..._pinLockedUntil.keys};
    for (final id in ids) {
      data[id] = {'failures': _pinFailures[id] ?? 0, 'lockedUntil': _pinLockedUntil[id] ?? 0};
    }
    await _storage.savePinGuard(data);
  }

  Future<void> _recordPinFailure(String profileId) async {
    final failures = (_pinFailures[profileId] ?? 0) + 1;
    if (failures >= pinMaxAttempts) {
      _pinFailures[profileId] = 0;
      _pinLockedUntil[profileId] = DateTime.now().add(pinCooldown).millisecondsSinceEpoch;
    } else {
      _pinFailures[profileId] = failures;
    }
    await _persistPinGuard();
    notifyListeners();
  }

  Future<void> _clearPinGuard(String profileId) async {
    final hadFailure = _pinFailures.remove(profileId) != null;
    final hadLock = _pinLockedUntil.remove(profileId) != null;
    if (hadFailure || hadLock) await _persistPinGuard();
  }

  // ------------------------------------------------------- biometric unlock

  BiometricAuthenticator get _biometrics => biometricAuthenticator ?? BiometricAuth.instance;

  /// Device biometric capability (cached; refreshed on launch and when the
  /// user enables the setting).
  BiometricAvailability biometricAvailability = BiometricAvailability.none;
  bool _biometricChecked = false;

  /// True when the active profile allows biometric unlock and the device has
  /// an enrolled biometric available to the app.
  bool get canUseBiometrics => settings.biometricUnlock && biometricAvailability.available;

  /// Whether the active locked profile's gate should offer biometric unlock.
  bool get canBiometricUnlockActiveProfile => canUseBiometrics && activeProfile.hasPin && isActiveProfileLocked;

  /// Queries the authenticator once (or again with [force]) and notifies when
  /// the availability/label changed.
  Future<void> refreshBiometricAvailability({bool force = false}) async {
    if (_biometricChecked && !force) return;
    _biometricChecked = true;
    final result = await _biometrics.availability();
    if (_disposed) return;
    final changed = result.available != biometricAvailability.available ||
        result.label != biometricAvailability.label ||
        result.face != biometricAvailability.face;
    biometricAvailability = result;
    if (changed) notifyListeners();
  }

  /// Per-profile setting: allow biometric unlock on this profile's PIN gates.
  Future<void> setBiometricUnlock(bool value) async {
    settings = settings.copyWith(biometricUnlock: value);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    if (value) {
      _biometricChecked = false;
      unawaited(refreshBiometricAvailability(force: true));
    }
    notifyListeners();
    _markSyncDirty();
  }

  /// Unlocks the active PIN-locked profile with biometrics. The PIN always
  /// remains available as fallback; on success any wrong-PIN cooldown for this
  /// profile is cleared.
  Future<BiometricOutcome> unlockActiveProfileWithBiometrics() async {
    if (!canBiometricUnlockActiveProfile) return BiometricOutcome.unavailable;
    final profile = activeProfile;
    final name = profile.name.trim().isEmpty ? 'your profile' : profile.name.trim();
    final outcome = await _biometrics.authenticate(reason: 'Unlock $name in Vela');
    if (outcome != BiometricOutcome.success || _disposed) return outcome;
    await _clearPinGuard(profile.id);
    profileUnlocked = true;
    notifyListeners();
    return BiometricOutcome.success;
  }

  /// Switches to the profile [id] using biometrics when it has a PIN (or
  /// switches directly when it has none). Uses the active profile's
  /// biometric setting and the device's enrolled biometrics.
  Future<BiometricOutcome> switchProfileWithBiometrics(String id) async {
    Profile? target;
    for (final p in profiles) {
      if (p.id == id) {
        target = p;
        break;
      }
    }
    if (target == null) return BiometricOutcome.unavailable;
    if (id == activeProfileId) return BiometricOutcome.success;
    if (!canUseBiometrics) return BiometricOutcome.unavailable;
    if (!target.hasPin) return (await switchProfile(id)) ? BiometricOutcome.success : BiometricOutcome.unavailable;
    final name = target.name.trim().isEmpty ? 'profile' : target.name.trim();
    final outcome = await _biometrics.authenticate(reason: 'Unlock $name in Vela');
    if (outcome != BiometricOutcome.success || _disposed) return outcome;
    await _clearPinGuard(id);
    activeProfileId = id;
    profileUnlocked = true;
    await _storage.saveActiveProfileId(id);
    _loadActiveProfileData();
    notifyListeners();
    return BiometricOutcome.success;
  }

  /// Switches the active viewer profile and reloads its library, progress,
  /// channel favourites and settings. Sources stay shared across profiles.
  ///
  /// Returns false (and changes nothing) when the target profile has a PIN
  /// and [pin] is missing or wrong. Returns true when the target is active
  /// after the call.
  Future<bool> switchProfile(String id, {String? pin}) async {
    if (id == activeProfileId) return true;
    Profile? target;
    for (final p in profiles) {
      if (p.id == id) {
        target = p;
        break;
      }
    }
    if (target == null) return false;
    if (target.hasPin) {
      if (pin == null) return false;
      if (pinCooldownRemaining(id) > 0) return false;
      final ok = await verifyProfilePin(pin, salt: target.pinSalt, hash: target.pinHash, iterations: target.pinIterations);
      if (!ok) {
        await _recordPinFailure(id);
        return false;
      }
      await _clearPinGuard(id);
    }
    activeProfileId = id;
    profileUnlocked = true;
    await _storage.saveActiveProfileId(id);
    _loadActiveProfileData();
    notifyListeners();
    return true;
  }

  /// Verifies [pin] against the active locked profile and unlocks this
  /// session. Returns false on a wrong PIN.
  Future<bool> unlockProfile(String pin) async {
    final profile = activeProfile;
    if (!profile.hasPin) {
      profileUnlocked = true;
      notifyListeners();
      return true;
    }
    if (pinCooldownRemaining(profile.id) > 0) return false;
    final ok = await verifyProfilePin(pin, salt: profile.pinSalt, hash: profile.pinHash, iterations: profile.pinIterations);
    if (!ok) {
      await _recordPinFailure(profile.id);
      return false;
    }
    await _clearPinGuard(profile.id);
    profileUnlocked = true;
    notifyListeners();
    return true;
  }

  /// Sets or resets the 4-digit PIN on [profileId]. Owner-only: requires the
  /// Main profile to be active and unlocked. The old PIN is not needed, so
  /// Main can reset a forgotten PIN for any profile (including its own).
  Future<bool> setProfilePin(String profileId, String pin) async {
    if (!isValidProfilePin(pin) || !canManageProfiles) return false;
    if (!profiles.any((p) => p.id == profileId)) return false;
    final salt = generateProfilePinSalt();
    final hash = await hashProfilePin(pin, salt);
    profiles = profiles.map((p) => p.id == profileId
        ? p.copyWith(pinSalt: salt, pinHash: hash, pinIterations: kProfilePinIterations)
        : p).toList();
    await _clearPinGuard(profileId);
    await _storage.saveProfiles(profiles);
    notifyListeners();
    _markSyncDirty();
    return true;
  }

  /// Removes the PIN from [profileId]. Owner-only: requires the Main profile
  /// to be active and unlocked; no current PIN is needed.
  Future<bool> removeProfilePin(String profileId) async {
    if (!canManageProfiles) return false;
    Profile? target;
    for (final p in profiles) {
      if (p.id == profileId) {
        target = p;
        break;
      }
    }
    if (target == null || !target.hasPin) return false;
    profiles = profiles.map((p) => p.id == profileId ? p.copyWith(pinSalt: '', pinHash: '') : p).toList();
    await _clearPinGuard(profileId);
    await _storage.saveProfiles(profiles);
    if (profileId == activeProfileId) profileUnlocked = true;
    notifyListeners();
    _markSyncDirty();
    return true;
  }

  /// True when the lock gate is showing the Main owner profile, which can be
  /// recovered with the Vela account password.
  bool get canRecoverMainPin =>
      activeProfileId == Profile.defaultId && activeProfile.hasPin && !profileUnlocked;

  /// Lock-gate recovery for Main: proves account ownership with the Vela
  /// account password and sets a new 4-digit PIN, unlocking this session.
  /// Only the Main profile can be recovered this way.
  Future<bool> resetMainPinWithPassword({
    required String accountPassword,
    required String newPin,
  }) async {
    if (activeProfileId != Profile.defaultId) return false;
    final main = activeProfile;
    if (!main.hasPin || !isValidProfilePin(newPin)) return false;
    if (!_accounts.verifyPassword(accountPassword)) return false;
    final salt = generateProfilePinSalt();
    final hash = await hashProfilePin(newPin, salt);
    profiles = profiles.map((p) => p.id == Profile.defaultId
        ? p.copyWith(pinSalt: salt, pinHash: hash, pinIterations: kProfilePinIterations)
        : p).toList();
    await _clearPinGuard(Profile.defaultId);
    await _storage.saveProfiles(profiles);
    profileUnlocked = true;
    notifyListeners();
    _markSyncDirty();
    return true;
  }

  /// Moves to the Main profile gate without requiring its PIN. If Main has a
  /// PIN it stays locked (lock gate); if Main has no PIN it unlocks. Used
  /// from a non-Main lock gate so a forgotten PIN can be reset from Main.
  Future<bool> switchToMainForRecovery() async {
    if (!profiles.any((p) => p.id == Profile.defaultId)) return false;
    activeProfileId = Profile.defaultId;
    profileUnlocked = !activeProfile.hasPin;
    await _storage.saveActiveProfileId(activeProfileId);
    _loadActiveProfileData();
    notifyListeners();
    return true;
  }

  /// Last-resort recovery on Main's lock gate: proves account ownership with
  /// the account email on this device, sets a new Vela account password and a
  /// new 4-digit Main PIN, and unlocks the session.
  Future<void> recoverMainAccessWithEmail({
    required String email,
    required String newAccountPassword,
    required String newPin,
  }) async {
    if (activeProfileId != Profile.defaultId || !activeProfile.hasPin) {
      throw const AuthException('PIN recovery is only available on the Main lock screen.');
    }
    if (!isValidProfilePin(newPin)) {
      throw const AuthException('Choose a new 4-digit PIN.');
    }
    // Validates the email against the stored account and the new password
    // length; throws AuthException with a friendly message on failure.
    await _accounts.resetPasswordWithEmail(email: email, newPassword: newAccountPassword);
    account = _accounts.signedInAccount ?? account;
    final salt = generateProfilePinSalt();
    final hash = await hashProfilePin(newPin, salt);
    profiles = profiles.map((p) => p.id == Profile.defaultId
        ? p.copyWith(pinSalt: salt, pinHash: hash, pinIterations: kProfilePinIterations)
        : p).toList();
    await _clearPinGuard(Profile.defaultId);
    await _storage.saveProfiles(profiles);
    profileUnlocked = true;
    notifyListeners();
    _markSyncDirty();
  }

  /// Creates a new empty profile and makes it active. Owner-only (Main
  /// active and unlocked). Returns null if the name is blank or not allowed.
  Future<Profile?> addProfile(String rawName) async {
    final name = rawName.trim();
    if (name.isEmpty || !canManageProfiles) return null;
    _ensureProfiles();
    var id = 'p${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
    while (profiles.any((p) => p.id == id)) {
      id = '${id}x';
    }
    final profile = Profile(id: id, name: name, createdAt: DateTime.now().millisecondsSinceEpoch);
    profiles = [...profiles, profile];
    await _storage.saveProfiles(profiles);
    activeProfileId = id;
    profileUnlocked = true;
    await _storage.saveActiveProfileId(id);
    // A brand new profile starts with defaults; its storage keys are empty.
    _loadActiveProfileData();
    notifyListeners();
    _markSyncDirty();
    return profile;
  }

  /// Renames a profile. Owner-only (Main active and unlocked).
  Future<void> renameProfile(String id, String rawName) async {
    final name = rawName.trim();
    if (name.isEmpty || !profiles.any((p) => p.id == id) || !canManageProfiles) return;
    profiles = profiles.map((p) => p.id == id ? p.copyWith(name: name) : p).toList();
    await _storage.saveProfiles(profiles);
    notifyListeners();
    _markSyncDirty();
  }

  /// Deletes a profile and its per-profile data. Owner-only (Main active and
  /// unlocked); the Main owner profile itself can never be deleted.
  Future<void> deleteProfile(String id) async {
    if (profiles.length <= 1 || id == Profile.defaultId || !profiles.any((p) => p.id == id) || !canManageProfiles) {
      return;
    }
    profiles = profiles.where((p) => p.id != id).toList();
    await _clearPinGuard(id);
    await _storage.saveProfiles(profiles);
    await _storage.removeProfileData(id);
    if (activeProfileId == id) {
      activeProfileId = profiles.first.id;
      profileUnlocked = !activeProfile.hasPin;
      await _storage.saveActiveProfileId(activeProfileId);
      _loadActiveProfileData();
    }
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> completeOnboarding() async {
    onboarded = true;
    await _storage.setOnboarded(true);
    notifyListeners();
    _markSyncDirty();
  }

  // ------------------------------------------------------------------ sources

  /// Refreshes every enabled addon: manifests, then catalog rows. Concurrent
  /// calls are coalesced into the one already running — applying a cloud
  /// snapshot and finishing sign-in both trigger this, and firing two catalog
  /// storms at once makes addons that rate-limit bursts (HTTP 429) return
  /// almost nothing.
  Future<void> refreshSources() {
    final existing = _refreshSourcesInFlight;
    if (existing != null) return existing;
    final future = _refreshSourcesImpl();
    _refreshSourcesInFlight = future;
    return future.whenComplete(() {
      if (identical(_refreshSourcesInFlight, future)) _refreshSourcesInFlight = null;
    });
  }

  Future<void> _refreshSourcesImpl() async {
    // Show the rows cached from the last session immediately so Home never
    // starts from an empty spinner, then refresh in the background.
    if (catalogRows.isEmpty) {
      final cached = _storage.loadCatalogCache().where((r) => addons.any((a) => a.enabled && a.url == r.addonUrl)).toList();
      if (cached.isNotEmpty) catalogRows = cached;
    }
    catalogsLoading = true;
    if (!_disposed) notifyListeners();

    addonErrors.clear();
    final enabled = addons.where((a) => a.enabled).toList();
    final previousRows = List<CatalogRow>.of(catalogRows);
    final loaded = <String, AddonManifest>{};

    await Future.wait(enabled.map((cfg) async {
      try {
        loaded[cfg.url] = await _client.fetchManifest(cfg.url);
      } catch (e) {
        addonErrors[cfg.url] = e is AddonException ? e.message : 'Could not load this addon.';
      }
    }));
    if (_disposed) return;

    // Swap the manifest map only after every fetch finished: the previous
    // manifests stay usable for playback/search while the refresh runs, so a
    // stream request never sees an empty manifest list mid-refresh.
    manifests
      ..clear()
      ..addAll(loaded);

    if (enabled.isNotEmpty && loaded.isEmpty) {
      // Nothing reachable right now: keep whatever Home is already showing.
      catalogsLoading = false;
      if (!_disposed) notifyListeners();
      return;
    }
    // Previously shown rows (including rows of an addon whose manifest failed
    // this time) stay visible as fallbacks until/unless their catalog is
    // refreshed successfully.
    await _reloadCatalogs(notifyStart: false, fallbackRows: previousRows);
  }

  bool _supportsCatalog(AddonManifest manifest, String type) {
    final r = manifest.resource('catalog');
    return r != null && r.types.contains(type);
  }

  String _catalogRowKey(CatalogRow r) => '${r.addonUrl}|${r.catalog.type}|${r.catalog.id}';

  /// Keeps rows in the user's addon order and each manifest's catalog order,
  /// regardless of which HTTP response happened to finish first.
  List<CatalogRow> _orderCatalogRows(List<CatalogRow> rows) {
    final sorted = List<CatalogRow>.of(rows);
    sorted.sort((a, b) {
      final ai = addons.indexWhere((cfg) => cfg.url == a.addonUrl);
      final bi = addons.indexWhere((cfg) => cfg.url == b.addonUrl);
      if (ai != bi) return ai.compareTo(bi);
      final ac = manifests[a.addonUrl]?.catalogs.indexWhere((c) => c.id == a.catalog.id && c.type == a.catalog.type) ?? 0;
      final bc = manifests[b.addonUrl]?.catalogs.indexWhere((c) => c.id == b.catalog.id && c.type == b.catalog.type) ?? 0;
      return ac.compareTo(bc);
    });
    return sorted;
  }

  /// Reloads every catalog row of every enabled addon. Concurrent requests are
  /// queued so only one pass runs at a time (a request arriving during a pass
  /// schedules exactly one follow-up pass with the latest manifests).
  Future<void> _reloadCatalogs({bool notifyStart = true, List<CatalogRow> fallbackRows = const []}) {
    _reloadCatalogsRequested = true;
    _reloadCatalogsFallback = fallbackRows;
    _reloadCatalogsNotifyStart = notifyStart;
    final running = _reloadCatalogsLoop;
    if (running != null) return running;
    final future = () async {
      while (_reloadCatalogsRequested) {
        _reloadCatalogsRequested = false;
        final fallback = _reloadCatalogsFallback;
        final showLoading = _reloadCatalogsNotifyStart;
        _reloadCatalogsFallback = const [];
        _reloadCatalogsNotifyStart = true;
        await _reloadCatalogsImpl(notifyStart: showLoading, fallbackRows: fallback);
      }
    }();
    _reloadCatalogsLoop = future;
    return future.whenComplete(() {
      if (identical(_reloadCatalogsLoop, future)) _reloadCatalogsLoop = null;
    });
  }

  Future<void> _reloadCatalogsImpl({required bool notifyStart, required List<CatalogRow> fallbackRows}) async {
    if (notifyStart) {
      catalogsLoading = true;
      if (!_disposed) notifyListeners();
    }
    final slots = <({String addonUrl, String addonName, ManifestCatalog catalog})>[];
    for (final cfg in addons.where((a) => a.enabled)) {
      final manifest = manifests[cfg.url];
      if (manifest == null) continue;
      for (final catalog in manifest.catalogs) {
        if (!_supportsCatalog(manifest, catalog.type)) continue;
        slots.add((addonUrl: cfg.url, addonName: manifest.name, catalog: catalog));
      }
    }

    final results = List<CatalogRow?>.filled(slots.length, null);

    // Fresh rows win; the previously shown row for a slot that has not been
    // refreshed successfully yet (failed, rate-limited, still in flight) is
    // kept so Home never loses rows during a refresh.
    List<CatalogRow> mergedRows() {
      final fresh = [for (final r in results) ?r];
      final freshKeys = {for (final r in fresh) _catalogRowKey(r)};
      return _orderCatalogRows([
        ...fresh,
        for (final r in fallbackRows)
          if (!freshKeys.contains(_catalogRowKey(r)) && addons.any((a) => a.enabled && a.url == r.addonUrl)) r,
      ]);
    }

    // At most 4 catalog requests in flight at once: addons like Streaming
    // Catalogs Plus (100 catalogs) answer HTTP 429 when a whole manifest is
    // requested in one burst. A 429 is retried twice after a short backoff.
    const maxParallel = 4;
    const maxAttempts = 3;
    var nextSlot = 0;

    Future<void> worker() async {
      while (!_disposed) {
        final i = nextSlot++;
        if (i >= slots.length) return;
        final slot = slots[i];
        CatalogRow? row;
        for (var attempt = 0; attempt < maxAttempts && !_disposed; attempt++) {
          try {
            final items = await _client.fetchCatalog(slot.addonUrl, slot.catalog);
            if (items.isNotEmpty) {
              row = CatalogRow(
                addonName: slot.addonName,
                addonUrl: slot.addonUrl,
                catalog: slot.catalog,
                items: items,
              );
            }
            break;
          } on AddonException catch (e) {
            if (e.statusCode == 429 && attempt < maxAttempts - 1) {
              await Future<void>.delayed(Duration(milliseconds: 1100 * (attempt + 1) + (i % 4) * 140));
              continue;
            }
            break;
          } catch (_) {
            break;
          }
        }
        if (_disposed) return;
        if (row != null) {
          results[i] = row;
          // Publish this catalog the moment it arrives so Home fills in
          // progressively instead of waiting for the slowest addon.
          catalogRows = mergedRows();
          notifyListeners();
        }
      }
    }

    await Future.wait([
      for (var w = 0; w < maxParallel && w < slots.length; w++) worker(),
    ]);
    if (_disposed) return;
    catalogRows = mergedRows();
    catalogsLoading = false;
    unawaited(_storage.saveCatalogCache(catalogRows));
    notifyListeners();
  }

  Future<AddonManifest> addAddon(String input) async {
    final install = await _client.install(input);
    if (addons.any((a) => a.url == install.baseUrl)) {
      throw const AddonException('That addon is already added.');
    }
    addons = [...addons, AddonConfig(url: install.baseUrl)];
    manifests[install.baseUrl] = install.manifest;
    addonErrors.remove(install.baseUrl);
    await _storage.saveAddons(addons);
    notifyListeners();
    _markSyncDirty();
    await _reloadCatalogs();
    return install.manifest;
  }

  Future<void> removeAddon(String url) async {
    addons = addons.where((a) => a.url != url).toList();
    manifests.remove(url);
    addonErrors.remove(url);
    await _storage.saveAddons(addons);
    notifyListeners();
    _markSyncDirty();
    await _reloadCatalogs();
  }

  Future<void> setAddonEnabled(String url, bool enabled) async {
    addons = addons.map((a) => a.url == url ? a.copyWith(enabled: enabled) : a).toList();
    await _storage.saveAddons(addons);
    notifyListeners();
    _markSyncDirty();
    await refreshSources();
  }

  // ------------------------------------------------------------------- search

  Future<List<MediaItem>> search(String query, {void Function(List<MediaItem>)? onUpdate}) async {
    final q = query.trim();
    if (q.isEmpty) return [];

    final found = <String, MediaItem>{};

    void addIfMatch(MediaItem item) {
      if (searchScore(item.name, q) <= 0) return;
      found.putIfAbsent(item.key, () => item);
    }

    // Instant local matches: already-loaded catalogs, library and local files.
    for (final row in catalogRows) {
      for (final item in row.items) {
        addIfMatch(item);
      }
    }
    for (final item in _library) {
      addIfMatch(item);
    }
    for (final file in localMedia) {
      if (searchScore(file.name, q) > 0) {
        final item = MediaItem(id: 'local:${file.id}', type: 'local', name: file.name);
        found.putIfAbsent(item.key, () => item);
      }
    }
    if (found.isNotEmpty) onUpdate?.call(rankSearchResults(found.values, q));

    // Server-side search on catalogs that declare the "search" extra. Results
    // stream in as each addon answers; loosely related addon hits are filtered
    // out and same-title results from different addons are merged/ranked.
    final jobs = <Future<void>>[];
    for (final cfg in addons.where((a) => a.enabled)) {
      final manifest = manifests[cfg.url];
      if (manifest == null) continue;
      for (final catalog in manifest.catalogs) {
        if (!catalog.searchable) continue;
        if (!_supportsCatalog(manifest, catalog.type)) continue;
        jobs.add(() async {
          try {
            final items = await _client.fetchCatalog(cfg.url, catalog, extra: {'search': q});
            var changed = false;
            for (final item in items) {
              if (searchScore(item.name, q) <= 0) continue;
              if (found.containsKey(item.key)) continue;
              found[item.key] = item;
              changed = true;
            }
            if (changed) onUpdate?.call(rankSearchResults(found.values, q));
          } catch (_) {
            // Ignore this catalog's search failure.
          }
        }());
      }
    }
    await Future.wait(jobs);
    return rankSearchResults(found.values, q);
  }

  bool get hasSearchableCatalog {
    for (final cfg in addons.where((a) => a.enabled)) {
      final manifest = manifests[cfg.url];
      if (manifest == null) continue;
      if (manifest.catalogs.any((c) => c.searchable && _supportsCatalog(manifest, c.type))) return true;
    }
    return false;
  }

  // ------------------------------------------------------------------ details

  Future<MediaMeta> fetchMeta(String type, String id, {MediaItem? fallback}) async {
    final targets = addons
        .where((a) => a.enabled && (manifests[a.url]?.supports('meta', type, id) ?? false))
        .toList();

    if (targets.isNotEmpty) {
      final completer = Completer<MediaMeta?>();
      var remaining = targets.length;
      for (final cfg in targets) {
        () async {
          try {
            final meta = await _client.fetchMeta(cfg.url, type, id);
            if (!completer.isCompleted) completer.complete(meta);
          } catch (_) {
            // Try the next addon.
          } finally {
            remaining--;
            if (remaining == 0 && !completer.isCompleted) completer.complete(null);
          }
        }();
      }
      final meta = await completer.future.timeout(const Duration(seconds: 12), onTimeout: () => null);
      if (meta != null) return meta;
    }

    if (fallback != null) return MediaMeta.fromItem(fallback);
    for (final item in _library) {
      if (item.key == '$type:$id') return MediaMeta.fromItem(item);
    }
    for (final row in catalogRows) {
      for (final item in row.items) {
        if (item.key == '$type:$id') return MediaMeta.fromItem(item);
      }
    }
    throw const AddonException('No details were found for this title.');
  }

  /// Fetches stream sources from every enabled addon that supports `stream`
  /// for this title, ranked and filtered by the user's preferences.
  ///
  /// With [grace] > 0 the call returns as soon as an addon has answered with
  /// sources **plus** at most [grace] of waiting for the remaining addons
  /// (whichever comes first) — the player uses this to start playback quickly
  /// instead of waiting for the slowest addon (up to the 8 s addon timeout).
  /// With [grace] == 0 (default, e.g. the Sources sheet) it waits for all.
  Future<List<StreamCandidate>> fetchStreams(String type, String id, {Duration grace = Duration.zero}) async {
    final enabled = addons.where((a) => a.enabled).toList();
    // Manifests may be missing (fresh sign-in, a refresh in flight, or a
    // transient manifest failure): load them on demand so playback still works.
    final missing = enabled.where((a) => manifests[a.url] == null).toList();
    if (missing.isNotEmpty) {
      await Future.wait(missing.map((cfg) async {
        try {
          manifests[cfg.url] = await _client.fetchManifest(cfg.url);
        } catch (_) {
          // Leave it missing; the addon is simply skipped below.
        }
      }));
    }
    final targets = enabled.where((a) => manifests[a.url]?.supports('stream', type, id) ?? false).toList();
    if (targets.isEmpty) return [];
    final all = <StreamCandidate>[];
    final completer = Completer<void>();
    var remaining = targets.length;
    Timer? graceTimer;

    void finish() {
      graceTimer?.cancel();
      if (!completer.isCompleted) completer.complete();
    }

    for (final cfg in targets) {
      () async {
        try {
          final manifest = manifests[cfg.url]!;
          final list = await _client.fetchStreams(cfg.url, manifest.name, type, id);
          all.addAll(list);
          if (grace > Duration.zero && list.isNotEmpty) {
            graceTimer ??= Timer(grace, finish);
          }
        } catch (_) {
          // One addon failing must not block the others.
        }
        remaining--;
        if (remaining == 0) finish();
      }();
    }
    await completer.future;
    graceTimer?.cancel();
    return StreamRanker.applyPreferences(
      StreamRanker.rank(all),
      preferredQuality: settings.preferredQuality,
      allowCam: settings.allowCamSources,
      preferredAudioLanguage: settings.audioLanguage,
    );
  }

  Future<List<SubtitleTrack>> fetchSubtitles(String type, String id) async {
    final targets = addons
        .where((a) => a.enabled && (manifests[a.url]?.supports('subtitles', type, id) ?? false))
        .toList();
    final all = <SubtitleTrack>[];
    await Future.wait(targets.map((cfg) async {
      try {
        final manifest = manifests[cfg.url]!;
        all.addAll(await _client.fetchSubtitles(cfg.url, manifest.name, type, id));
      } catch (_) {}
    }));
    final seen = <String>{};
    return all.where((t) => seen.add('${t.lang}|${t.url}')).toList();
  }

  Future<String> loadSubtitle(SubtitleTrack track) => _client.fetchText(track.url);

  // ------------------------------------------------------------------ library

  List<MediaItem> get library => List.unmodifiable(_library);

  bool isInLibrary(String key) => _library.any((e) => e.key == key);

  Future<void> addToLibrary(MediaItem item) async {
    if (isInLibrary(item.key)) return;
    final entry = MediaItem.fromJson(item.toJson());
    _library = [entry, ..._library];
    await _saveLibrary();
  }

  Future<void> removeFromLibrary(String key) async {
    _library = _library.where((e) => e.key != key).toList();
    await _saveLibrary();
  }

  Future<void> toggleLibrary(MediaItem item) async {
    if (isInLibrary(item.key)) {
      await removeFromLibrary(item.key);
    } else {
      await addToLibrary(item);
    }
  }

  Future<void> _saveLibrary() async {
    await _storage.saveLibrary(_library, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  // ----------------------------------------------------------------- progress

  List<ProgressEntry> get continueWatching {
    final list = _progress.values
        .where((e) => e.positionMs >= 5000 && e.durationMs > 0 && e.positionMs < e.durationMs * 0.92)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  List<ProgressEntry> get history {
    final list = _progress.values.toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  ProgressEntry? progressFor(String key) => _progress[key];

  Future<void> recordProgress(MediaItem item, int positionMs, int durationMs) async {
    if (durationMs <= 0) return;
    if (positionMs < 0) positionMs = 0;
    _progress[item.key] = ProgressEntry(
      item: item,
      positionMs: positionMs,
      durationMs: durationMs,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _storage.saveProgress(_progress, profileId: activeProfileId);
    notifyListeners();
    // Progress changes every few seconds while playing: throttle harder so we
    // don't sync on every tick (the periodic auto-sync still covers long sessions).
    _markSyncDirty(slow: true);
  }

  Future<void> clearProgress(String key) async {
    _progress.remove(key);
    await _storage.saveProgress(_progress, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> clearHistory() async {
    _progress.clear();
    await _storage.saveProgress(_progress, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  // ------------------------------------------------------------------ live tv

  bool get hasPlaylists => playlists.isNotEmpty;

  bool get hasLiveSources => playlists.isNotEmpty || xtreamAccounts.isNotEmpty;

  int countChannelsForPlaylist(String url) => _playlistChannels[url]?.length ?? 0;

  int countChannelsForXtream(XtreamAccount account) => _xtreamChannels[account.key]?.length ?? 0;

  List<IptvChannel> get channels {
    final out = <IptvChannel>[];
    for (final cfg in playlists.where((p) => p.enabled)) {
      out.addAll(_playlistChannels[cfg.url] ?? const []);
    }
    for (final account in xtreamAccounts.where((a) => a.enabled)) {
      out.addAll(_xtreamChannels[account.key] ?? const []);
    }
    return out;
  }

  List<String> get channelGroups {
    final groups = <String>[];
    final seen = <String>{};
    for (final c in channels) {
      if (seen.add(c.group)) groups.add(c.group);
    }
    return groups;
  }

  bool isFavoriteChannel(String id) => _favoriteChannelIds.contains(id);

  Future<void> toggleFavoriteChannel(String id) async {
    final list = [..._favoriteChannelIds];
    if (!list.remove(id)) list.add(id);
    _favoriteChannelIds = list;
    await _storage.saveChannelFavorites(list, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> refreshPlaylists() async {
    if (!signedIn) return;
    final enabled = playlists.where((p) => p.enabled).toList();
    if (enabled.isEmpty) {
      _playlistChannels.clear();
      playlistErrors.clear();
      if (playlistsLoading) {
        playlistsLoading = false;
        notifyListeners();
      }
      return;
    }
    playlistsLoading = true;
    notifyListeners();

    await Future.wait(enabled.map((cfg) async {
      try {
        final text = cfg.content.trim().isNotEmpty ? cfg.content : await _client.fetchText(cfg.url);
        final parsed = parseM3u(text);
        if (parsed.isEmpty) {
          throw const PlaylistException('No channels were found in this M3U playlist.');
        }
        _playlistChannels[cfg.url] = [
          for (final c in parsed) c.withPlaylist(playlistName: cfg.name, playlistUrl: cfg.url),
        ];
        playlistErrors.remove(cfg.url);
      } on PlaylistException catch (e) {
        playlistErrors[cfg.url] = e.message;
        _playlistChannels.remove(cfg.url);
      } on AddonException catch (e) {
        playlistErrors[cfg.url] = e.message;
        _playlistChannels.remove(cfg.url);
      } catch (_) {
        playlistErrors[cfg.url] = 'Could not load this playlist.';
        _playlistChannels.remove(cfg.url);
      }
    }));

    final active = enabled.map((e) => e.url).toSet();
    _playlistChannels.removeWhere((url, _) => !active.contains(url));
    playlistErrors.removeWhere((url, _) => !active.contains(url));
    playlistsLoading = false;
    notifyListeners();
    await refreshEpg();
  }

  /// Fetches and merges XMLTV EPG data for every enabled playlist that has an
  /// EPG link. EPG failures never block channels from showing.
  Future<void> refreshEpg() async {
    if (!signedIn) return;
    final sources = <String>[
      for (final p in playlists.where((p) => p.enabled))
        if (p.epgUrl.trim().isNotEmpty) p.epgUrl.trim(),
      for (final a in xtreamAccounts.where((a) => a.enabled)) XtreamClient.xmltvUrl(a),
    ];
    if (sources.isEmpty) {
      final changed = epg.isNotEmpty || epgLoading || epgError != null;
      epg = EpgData.empty;
      epgLoading = false;
      epgError = null;
      if (changed) notifyListeners();
      return;
    }
    epgLoading = true;
    epgError = null;
    notifyListeners();

    final results = <EpgData>[];
    final errors = <String>[];
    await Future.wait(sources.map((url) async {
      try {
        final text = await _client.fetchText(url, requestTimeout: const Duration(seconds: 25));
        results.add(parseXmltv(text));
      } on FormatException {
        errors.add('That EPG link did not return valid XMLTV data.');
      } on AddonException catch (e) {
        errors.add(e.message);
      } catch (_) {
        errors.add('Could not load the EPG guide.');
      }
    }));
    epg = EpgData.merge(results);
    epgLoading = false;
    epgError = results.isEmpty ? (errors.isNotEmpty ? errors.first : 'Could not load the EPG guide.') : null;
    notifyListeners();
  }

  Future<PlaylistConfig> addPlaylist(String input, {String name = '', String epgUrl = ''}) async {
    final url = input.trim();
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      throw const PlaylistException('Enter a valid playlist link starting with http:// or https://');
    }
    if (playlists.any((p) => p.url == url)) {
      throw const PlaylistException('That playlist is already added.');
    }
    var explicitEpg = epgUrl.trim();
    if (explicitEpg.isNotEmpty) {
      final epgUri = Uri.tryParse(explicitEpg);
      if (epgUri == null || epgUri.host.isEmpty || !(epgUri.scheme == 'http' || epgUri.scheme == 'https')) {
        throw const PlaylistException('The EPG link must start with http:// or https://');
      }
    }
    String text;
    try {
      text = await _client.fetchText(url);
    } on AddonException catch (e) {
      throw PlaylistException(e.message);
    }
    final parsed = parseM3u(text);
    if (parsed.isEmpty) {
      throw const PlaylistException('No channels were found in that M3U playlist.');
    }
    // If no explicit EPG link was typed, use the playlist header's x-tvg-url / url-tvg.
    if (explicitEpg.isEmpty) {
      explicitEpg = parseM3uEpgUrl(text) ?? '';
    }
    final displayName = name.trim().isNotEmpty ? name.trim() : uri.host;
    final cfg = PlaylistConfig(url: url, name: displayName, enabled: true, epgUrl: explicitEpg);
    playlists = [...playlists, cfg];
    _playlistChannels[url] = [
      for (final c in parsed) c.withPlaylist(playlistName: displayName, playlistUrl: url),
    ];
    playlistErrors.remove(url);
    await _storage.savePlaylists(playlists);
    notifyListeners();
    _markSyncDirty();
    if (explicitEpg.isNotEmpty) unawaited(refreshEpg());
    return cfg;
  }

  static const int maxLocalPlaylistChars = 2 * 1024 * 1024;

  /// Adds a local M3U playlist from pasted text or an imported file. The
  /// content is kept on this device (and in the encrypted sync snapshot) and
  /// parsed directly instead of being fetched from a URL.
  Future<PlaylistConfig> addLocalPlaylist(String content, {String name = '', String epgUrl = ''}) async {
    final text = content.trim();
    if (text.isEmpty) {
      throw const PlaylistException('Paste an M3U playlist or choose a local .m3u file first.');
    }
    if (text.length > maxLocalPlaylistChars) {
      throw const PlaylistException('That playlist is too large (max 2 MB of text).');
    }
    if (!text.toUpperCase().startsWith('#EXTM3U')) {
      throw const PlaylistException('That does not look like an M3U playlist (it should start with #EXTM3U).');
    }
    var explicitEpg = epgUrl.trim();
    if (explicitEpg.isNotEmpty) {
      final epgUri = Uri.tryParse(explicitEpg);
      if (epgUri == null || epgUri.host.isEmpty || !(epgUri.scheme == 'http' || epgUri.scheme == 'https')) {
        throw const PlaylistException('The EPG link must start with http:// or https://');
      }
    }
    final parsed = parseM3u(text);
    if (parsed.isEmpty) {
      throw const PlaylistException('No channels were found in that M3U playlist.');
    }
    if (explicitEpg.isEmpty) {
      explicitEpg = parseM3uEpgUrl(text) ?? '';
    }
    final displayName = name.trim().isNotEmpty ? name.trim() : 'Local playlist';
    var url = 'local:${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
    while (playlists.any((p) => p.url == url)) {
      url = '${url}x';
    }
    final cfg = PlaylistConfig(url: url, name: displayName, enabled: true, epgUrl: explicitEpg, content: text);
    playlists = [...playlists, cfg];
    _playlistChannels[url] = [
      for (final c in parsed) c.withPlaylist(playlistName: displayName, playlistUrl: url),
    ];
    playlistErrors.remove(url);
    await _storage.savePlaylists(playlists);
    notifyListeners();
    _markSyncDirty();
    if (explicitEpg.isNotEmpty) unawaited(refreshEpg());
    return cfg;
  }

  Future<void> removePlaylist(String url) async {
    playlists = playlists.where((p) => p.url != url).toList();
    _playlistChannels.remove(url);
    playlistErrors.remove(url);
    await _storage.savePlaylists(playlists);
    notifyListeners();
    _markSyncDirty();
    unawaited(refreshEpg());
  }

  Future<void> setPlaylistEnabled(String url, bool enabled) async {
    playlists = playlists.map((p) => p.url == url ? p.copyWith(enabled: enabled) : p).toList();
    await _storage.savePlaylists(playlists);
    notifyListeners();
    _markSyncDirty();
    await refreshPlaylists();
  }

  // ------------------------------------------------------------ xtream accounts

  Future<void> refreshXtream() async {
    if (!signedIn) return;
    final enabled = xtreamAccounts.where((a) => a.enabled).toList();
    if (enabled.isEmpty) {
      _xtreamChannels.clear();
      xtreamErrors.clear();
      if (xtreamLoading) {
        xtreamLoading = false;
        notifyListeners();
      }
      return;
    }
    xtreamLoading = true;
    notifyListeners();

    await Future.wait(enabled.map((account) async {
      try {
        final list = await _xtreamClient.verifyAndFetchLiveChannels(account);
        _xtreamChannels[account.key] = list;
        xtreamErrors.remove(account.key);
      } on XtreamException catch (e) {
        xtreamErrors[account.key] = e.message;
        _xtreamChannels.remove(account.key);
      } catch (_) {
        xtreamErrors[account.key] = 'Could not load this Xtream account.';
        _xtreamChannels.remove(account.key);
      }
    }));

    final active = enabled.map((a) => a.key).toSet();
    _xtreamChannels.removeWhere((key, _) => !active.contains(key));
    xtreamErrors.removeWhere((key, _) => !active.contains(key));
    xtreamLoading = false;
    notifyListeners();
    await refreshEpg();
  }

  Future<XtreamAccount> addXtreamAccount({
    required String server,
    required String username,
    required String password,
    String name = '',
  }) async {
    final normalized = XtreamClient.normalizeServer(server);
    final user = username.trim();
    final pass = password.trim();
    if (user.isEmpty) throw const XtreamException('Enter the account username.');
    if (pass.isEmpty) throw const XtreamException('Enter the account password.');
    final candidate = XtreamAccount(
      server: normalized,
      username: user,
      password: pass,
      name: name.trim(),
      enabled: true,
    );
    if (xtreamAccounts.any((a) => a.key == candidate.key)) {
      throw const XtreamException('That Xtream account is already added.');
    }
    final list = await _xtreamClient.verifyAndFetchLiveChannels(candidate);
    if (list.isEmpty) {
      throw const XtreamException('Connected, but no live channels were found on this account.');
    }
    xtreamAccounts = [...xtreamAccounts, candidate];
    _xtreamChannels[candidate.key] = list;
    xtreamErrors.remove(candidate.key);
    await _storage.saveXtreamAccounts(xtreamAccounts);
    notifyListeners();
    _markSyncDirty();
    unawaited(refreshEpg());
    return candidate;
  }

  /// Edits an existing Xtream account in place: verifies the new details and
  /// reloads its live channels, keeping the enabled state and replacing the
  /// old cached channels. The account key (`server|username`) may change.
  Future<XtreamAccount> updateXtreamAccount(
    String key, {
    required String server,
    required String username,
    required String password,
    String name = '',
  }) async {
    final index = xtreamAccounts.indexWhere((a) => a.key == key);
    if (index < 0) throw const XtreamException('That Xtream account is no longer available.');
    final old = xtreamAccounts[index];
    final normalized = XtreamClient.normalizeServer(server);
    final user = username.trim();
    final pass = password.trim();
    if (user.isEmpty) throw const XtreamException('Enter the account username.');
    if (pass.isEmpty) throw const XtreamException('Enter the account password.');
    final candidate = XtreamAccount(
      server: normalized,
      username: user,
      password: pass,
      name: name.trim(),
      enabled: old.enabled,
    );
    if (candidate.key != old.key && xtreamAccounts.any((a) => a.key == candidate.key)) {
      throw const XtreamException('That Xtream account is already added.');
    }
    final list = await _xtreamClient.verifyAndFetchLiveChannels(candidate);
    if (list.isEmpty) {
      throw const XtreamException('Connected, but no live channels were found on this account.');
    }
    final next = [...xtreamAccounts];
    next[index] = candidate;
    xtreamAccounts = next;
    _xtreamChannels.remove(key);
    xtreamErrors.remove(key);
    _xtreamChannels[candidate.key] = list;
    await _storage.saveXtreamAccounts(xtreamAccounts);
    notifyListeners();
    _markSyncDirty();
    unawaited(refreshEpg());
    return candidate;
  }

  Future<void> removeXtreamAccount(String key) async {
    xtreamAccounts = xtreamAccounts.where((a) => a.key != key).toList();
    _xtreamChannels.remove(key);
    xtreamErrors.remove(key);
    await _storage.saveXtreamAccounts(xtreamAccounts);
    notifyListeners();
    _markSyncDirty();
    unawaited(refreshEpg());
  }

  Future<void> setXtreamEnabled(String key, bool enabled) async {
    xtreamAccounts = xtreamAccounts.map((a) => a.key == key ? a.copyWith(enabled: enabled) : a).toList();
    await _storage.saveXtreamAccounts(xtreamAccounts);
    notifyListeners();
    _markSyncDirty();
    await refreshXtream();
  }

  // ------------------------------------------------------------ xtream library

  Future<List<XtreamCategory>> xtreamVodCategories(XtreamAccount account) async {
    if (!account.enabled) throw const XtreamException('This Xtream account is disabled.');
    return _xtreamClient.fetchVodCategories(account);
  }

  Future<List<XtreamVodItem>> xtreamVodItems(XtreamAccount account) async {
    if (!account.enabled) throw const XtreamException('This Xtream account is disabled.');
    return _xtreamClient.fetchVodStreams(account);
  }

  Future<List<XtreamCategory>> xtreamSeriesCategories(XtreamAccount account) async {
    if (!account.enabled) throw const XtreamException('This Xtream account is disabled.');
    return _xtreamClient.fetchSeriesCategories(account);
  }

  Future<List<XtreamSeriesItem>> xtreamSeriesItems(XtreamAccount account) async {
    if (!account.enabled) throw const XtreamException('This Xtream account is disabled.');
    return _xtreamClient.fetchSeries(account);
  }

  Future<List<XtreamEpisode>> xtreamSeriesEpisodes(XtreamAccount account, String seriesId) async {
    if (!account.enabled) throw const XtreamException('This Xtream account is disabled.');
    return _xtreamClient.fetchSeriesEpisodes(account, seriesId);
  }

  Future<void> refreshLiveSources() async {
    await Future.wait([refreshPlaylists(), refreshXtream()]);
  }

  // ------------------------------------------------------------- cloud sync

  bool get syncEnabled => syncConfig?.enabled == true;

  DateTime? get lastSyncedAt {
    final ms = syncConfig?.lastSyncedAt ?? 0;
    return ms > 0 ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }

  /// Number of watch-progress entries across history for the active profile.
  int get progressCount => _progress.length;

  /// True when sync is on and the local data differs from the snapshot that
  /// was last uploaded or restored (i.e. there are local changes to push).
  bool get syncHasPendingChanges {
    final cfg = syncConfig;
    if (cfg == null || !cfg.enabled) return false;
    return _hashSyncPayload(_encodeSyncPayload()) != cfg.lastSyncedHash;
  }

  void _maybeAutoSync() {
    final cfg = syncConfig;
    if (cfg != null && cfg.enabled && signedIn) {
      _startSyncRuntimeIfNeeded();
      unawaited(syncNow(silent: true));
    }
  }

  void _ensureLifecycleObserver() {
    if (_lifecycleObserved) return;
    WidgetsBinding.instance.addObserver(this);
    _lifecycleObserved = true;
  }

  /// Starts the automatic sync runtime: app lifecycle observer + periodic
  /// pull/push timer while the app is open.
  void _startSyncRuntimeIfNeeded() {
    final cfg = syncConfig;
    if (cfg == null || !cfg.enabled || !signedIn) return;
    _ensureLifecycleObserver();
    _syncPeriodicTimer ??= Timer.periodic(const Duration(seconds: 45), (_) {
      if (syncEnabled && signedIn && !syncBusy) unawaited(syncNow(silent: true));
    });
  }

  void _stopSyncRuntime() {
    _autoSyncDebounce?.cancel();
    _autoSyncDebounce = null;
    _syncPeriodicTimer?.cancel();
    _syncPeriodicTimer = null;
  }

  /// Called after every change to synced data. Debounces briefly and then
  /// uploads automatically (no need to press "Sync now").
  void _markSyncDirty({bool slow = false}) {
    if (!signedIn || !syncEnabled) return;
    _autoSyncDebounce?.cancel();
    _autoSyncDebounce = Timer(Duration(seconds: slow ? 15 : 2), () {
      if (syncEnabled && signedIn && !syncBusy) unawaited(syncNow(silent: true));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!hasSession) return;
    // Leaving the app re-locks the active profile when it has a PIN (unless
    // disabled in Settings). The lock gate then asks for the PIN again.
    if ((state == AppLifecycleState.paused || state == AppLifecycleState.hidden) &&
        settings.relockOnBackground &&
        activeProfile.hasPin &&
        profileUnlocked) {
      profileUnlocked = false;
      notifyListeners();
      return;
    }
    if (state == AppLifecycleState.resumed && syncEnabled && !syncBusy) {
      unawaited(syncNow(silent: true));
    }
  }

  bool _disposed = false;

  /// Async work (catalog refreshes, sync passes) may finish after the state
  /// was disposed in tests; never notify a disposed ChangeNotifier.
  @override
  void notifyListeners() {
    if (_disposed || _batchNotify) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final id in _downloadClients.keys.toList()) {
      _canceledDownloads.add(id);
      try {
        _downloadClients[id]?.close();
      } catch (_) {}
    }
    _downloadClients.clear();
    _stopSyncRuntime();
    if (_lifecycleObserved) {
      WidgetsBinding.instance.removeObserver(this);
      _lifecycleObserved = false;
    }
    super.dispose();
  }

  String _deviceLabel() => '${defaultTargetPlatform.name} device';

  String _hashSyncPayload(String payload) => syncPayloadHash(payload);

  /// Decrypts the stored common-ancestor snapshot used for three-way merges.
  /// Returns null when it is missing or cannot be decrypted with [keyBytes].
  Future<Map<String, dynamic>?> _loadSyncBase(Uint8List keyBytes) async {
    final blob = _storage.loadSyncBaseBlob();
    if (blob == null) return null;
    try {
      final plain = await SyncPayloadCodec.decrypt(blob, keyBytes);
      final decoded = jsonDecode(plain);
      if (decoded is! Map) return null;
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
  }

  /// Persists the last-synced snapshot (encrypted with the sync key) so future
  /// conflicting pulls can be merged per item instead of overwriting.
  Future<void> _saveSyncBase(String payload, Uint8List keyBytes) async {
    try {
      final blob = await SyncPayloadCodec.encrypt(payload, keyBytes);
      await _storage.saveSyncBaseBlob(blob);
    } catch (_) {
      // A missing base only means the next conflicting sync falls back to
      // last-write-wins; never fail a successful sync because of it.
    }
  }

  /// Deterministic JSON snapshot of everything that syncs (version 2:
  /// shared sources + every profile with its own library, progress,
  /// channel favourites and settings). Sync config/key and the local account
  /// password hash never leave the device; the active profile selection is
  /// per-device and not synced.
  Map<String, dynamic> _profileDataFor(String profileId) {
    final isActive = profileId == activeProfileId;
    final lib = isActive ? _library : _storage.loadLibrary(profileId: profileId);
    final prog = isActive ? _progress : _storage.loadProgress(profileId: profileId);
    final sett = isActive ? settings : _storage.loadSettings(profileId: profileId);
    final favs = isActive ? _favoriteChannelIds : _storage.loadChannelFavorites(profileId: profileId);
    return {
      'library': lib.map((e) => e.toJson()).toList(),
      'progress': prog.map((key, value) => MapEntry(key, value.toJson())),
      'settings': sett.toJson(),
      'channelFavorites': favs,
    };
  }

  String _encodeSyncPayload() {
    final profileList = profiles.isEmpty
        ? [const Profile(id: Profile.defaultId, name: 'Main', createdAt: 0)]
        : profiles;
    final data = <String, dynamic>{
      'version': 2,
      'data': {
        'addons': addons.map((a) => a.toJson()).toList(),
        'playlists': playlists.map((p) => p.toJson()).toList(),
        'xtreamAccounts': xtreamAccounts.map((a) => a.toJson()).toList(),
        'introMarkers': introMarkers.map((key, value) => MapEntry(key, value.toJson())),
        'mediaServers': mediaServers.map((s) => s.toJson()).toList(),
        'onboarded': true,
        'profiles': profileList.map((p) => p.toJson()).toList(),
        'profilesData': {
          for (final p in profileList) p.id: _profileDataFor(p.id),
        },
      },
    };
    return jsonEncode(data);
  }

  void _clearLiveCaches() {
    manifests.clear();
    addonErrors.clear();
    catalogRows = [];
    _playlistChannels.clear();
    playlistErrors.clear();
    _xtreamChannels.clear();
    xtreamErrors.clear();
    epg = EpgData.empty;
    epgLoading = false;
    epgError = null;
    playlistsLoading = false;
    xtreamLoading = false;
  }

  List<MediaItem> _parseLibraryData(dynamic raw) {
    final out = <MediaItem>[];
    if (raw is! List) return out;
    for (final item in raw) {
      if (item is! Map) continue;
      final media = MediaItem.fromJson(Map<String, dynamic>.from(item));
      if (media.id.isNotEmpty) out.add(media);
    }
    return out;
  }

  Map<String, ProgressEntry> _parseProgressData(dynamic raw) {
    final out = <String, ProgressEntry>{};
    if (raw is! Map) return out;
    raw.forEach((key, value) {
      if (value is Map) {
        final entry = ProgressEntry.fromJson(Map<String, dynamic>.from(value));
        if (entry.item.id.isNotEmpty) out[key.toString()] = entry;
      }
    });
    return out;
  }

  List<String> _parseFavoritesData(dynamic raw) {
    if (raw is! List) return [];
    return [for (final f in raw) f.toString()];
  }

  AppSettings _parseSettingsData(dynamic raw) =>
      raw is Map ? AppSettings.fromJson(Map<String, dynamic>.from(raw)) : const AppSettings();

  List<MediaServerConfig> _parseMediaServers(dynamic raw) {
    final out = <MediaServerConfig>[];
    if (raw is! List) return out;
    for (final item in raw) {
      if (item is! Map) continue;
      final cfg = MediaServerConfig.fromJson(Map<String, dynamic>.from(item));
      if (cfg.url.trim().isEmpty || cfg.username.trim().isEmpty) continue;
      out.add(cfg.id.isEmpty
          ? MediaServerConfig(id: 'dav-sync-${out.length}', kind: cfg.kind, name: cfg.name, url: cfg.url, username: cfg.username, password: cfg.password, enabled: cfg.enabled)
          : cfg);
    }
    return out;
  }

  Map<String, IntroMarker> _parseIntroMarkers(dynamic raw) {
    final out = <String, IntroMarker>{};
    if (raw is! Map) return out;
    raw.forEach((key, value) {
      if (value is Map) {
        final marker = IntroMarker.fromJson(Map<String, dynamic>.from(value));
        if (key.toString().isNotEmpty && marker.isValid) out[key.toString()] = marker;
      }
    });
    return out;
  }

  Future<void> _persistProfileData(String profileId, Map<String, dynamic> data) async {
    await _storage.saveLibrary(_parseLibraryData(data['library']), profileId: profileId);
    await _storage.saveProgress(_parseProgressData(data['progress']), profileId: profileId);
    await _storage.saveSettings(_parseSettingsData(data['settings']), profileId: profileId);
    await _storage.saveChannelFavorites(_parseFavoritesData(data['channelFavorites']), profileId: profileId);
  }

  /// Replaces the local data with a snapshot decrypted from the sync server.
  /// Accepts both version 2 (profiles) and legacy version 1 (single profile)
  /// snapshots.
  Future<void> _applySyncData(Map<String, dynamic> root) async {
    final rawData = root['data'];
    if (rawData is! Map) throw const SyncException('Cloud data is not in a Vela sync format.');
    final data = Map<String, dynamic>.from(rawData);

    final newAddons = <AddonConfig>[];
    for (final item in (data['addons'] as List? ?? const [])) {
      if (item is! Map) continue;
      var cfg = AddonConfig.fromJson(Map<String, dynamic>.from(item));
      if (cfg.url.trim().isEmpty) continue;
      try {
        cfg = AddonConfig(url: AddonClient.normalizeBaseUrl(cfg.url), enabled: cfg.enabled);
      } catch (_) {
        continue;
      }
      newAddons.add(cfg);
    }
    final newPlaylists = <PlaylistConfig>[];
    for (final item in (data['playlists'] as List? ?? const [])) {
      if (item is! Map) continue;
      final cfg = PlaylistConfig.fromJson(Map<String, dynamic>.from(item));
      if (cfg.url.trim().isNotEmpty || cfg.content.trim().isNotEmpty) {
        newPlaylists.add(cfg.url.trim().isEmpty
            ? PlaylistConfig(url: 'local:sync-${newPlaylists.length}', name: cfg.name, enabled: cfg.enabled, epgUrl: cfg.epgUrl, content: cfg.content)
            : cfg);
      }
    }
    final newXtream = <XtreamAccount>[];
    for (final item in (data['xtreamAccounts'] as List? ?? const [])) {
      if (item is! Map) continue;
      final acct = XtreamAccount.fromJson(Map<String, dynamic>.from(item));
      if (acct.server.trim().isNotEmpty && acct.username.trim().isNotEmpty) newXtream.add(acct);
    }

    addons = newAddons;
    playlists = newPlaylists;
    xtreamAccounts = newXtream;
    await _storage.saveAddons(addons);
    await _storage.savePlaylists(playlists);
    await _storage.saveXtreamAccounts(xtreamAccounts);

    final rawProfiles = data['profiles'];
    if ((root['version'] as num?)?.toInt() == 2 && rawProfiles is List) {
      // Multi-profile snapshot.
      final parsed = <Profile>[];
      final seen = <String>{};
      for (final item in rawProfiles) {
        if (item is! Map) continue;
        final p = Profile.fromJson(Map<String, dynamic>.from(item));
        if (p.id.isEmpty || p.name.isEmpty || !seen.add(p.id)) continue;
        parsed.add(p);
      }
      if (parsed.isNotEmpty) {
        final profilesData = data['profilesData'] is Map ? Map<String, dynamic>.from(data['profilesData'] as Map) : const <String, dynamic>{};
        // Drop data for profiles that no longer exist in the cloud snapshot.
        for (final old in profiles) {
          if (!seen.contains(old.id)) await _storage.removeProfileData(old.id);
        }
        for (final p in parsed) {
          final pd = profilesData[p.id] is Map ? Map<String, dynamic>.from(profilesData[p.id] as Map) : const <String, dynamic>{};
          await _persistProfileData(p.id, pd);
        }
        profiles = parsed;
        if (!profiles.any((p) => p.id == activeProfileId)) {
          activeProfileId = profiles.first.id;
        }
        await _storage.saveProfiles(profiles);
        await _storage.saveActiveProfileId(activeProfileId);
        profileUnlocked = !activeProfile.hasPin;
        _loadActiveProfileData();
        introMarkers = _parseIntroMarkers(data['introMarkers']);
        await _storage.saveIntroMarkers(introMarkers);
        mediaServers = _parseMediaServers(data['mediaServers']);
        await _storage.saveMediaServers(mediaServers);
        onboarded = true;
        await _storage.setOnboarded(true);
        _clearLiveCaches();
        notifyListeners();

        unawaited(refreshSources());
        unawaited(refreshPlaylists());
        unawaited(refreshXtream());
        return;
      }
    }

    // Legacy version 1 single-profile snapshot: store it on the default profile.
    for (final old in profiles) {
      if (old.id != Profile.defaultId) await _storage.removeProfileData(old.id);
    }
    profiles = [const Profile(id: Profile.defaultId, name: 'Main', createdAt: 0)];
    activeProfileId = Profile.defaultId;
    profileUnlocked = true;
    await _storage.saveProfiles(profiles);
    await _storage.saveActiveProfileId(activeProfileId);

    addons = newAddons;
    playlists = newPlaylists;
    xtreamAccounts = newXtream;
    _library = _parseLibraryData(data['library']);
    _progress = _parseProgressData(data['progress']);
    settings = _parseSettingsData(data['settings']);
    _favoriteChannelIds = _parseFavoritesData(data['channelFavorites']);
    introMarkers = _parseIntroMarkers(data['introMarkers']);
    await _storage.saveIntroMarkers(introMarkers);
    mediaServers = _parseMediaServers(data['mediaServers']);
    await _storage.saveMediaServers(mediaServers);
    onboarded = true;
    VelaColors.applyAccent(settings.accent);
    VelaColors.applyTheme(settings.theme);
    _clearLiveCaches();

    await _storage.saveLibrary(_library, profileId: activeProfileId);
    await _storage.saveProgress(_progress, profileId: activeProfileId);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    await _storage.saveChannelFavorites(_favoriteChannelIds, profileId: activeProfileId);
    await _storage.setOnboarded(true);
    notifyListeners();

    unawaited(refreshSources());
    unawaited(refreshPlaylists());
    unawaited(refreshXtream());
  }

  /// Automatically turns on (or resumes) end-to-end encrypted cloud sync
  /// right after a successful sign-in / sign-up / password reset. The key is
  /// derived on this device from the account email + the password the user
  /// just entered, and the built-in server is used — no server URL or separate
  /// passphrase prompt. Does nothing when the user explicitly turned sync off
  /// on this device ([Storage.syncOptOut]) or when sync is already configured.
  /// Failures (offline, cloud copy protected by another password, …) leave the
  /// app usable and never rethrow.
  Future<void> autoEnableSync({required String email, required String password}) async {
    if (!autoSyncAfterSignIn || !signedIn || account == null) return;
    if (_storage.syncOptOut) return;
    final existing = syncConfig;
    if (existing != null) {
      if (existing.enabled) {
        _startSyncRuntimeIfNeeded();
        unawaited(syncNow(silent: true));
      }
      return;
    }
    if (password.length < 8) return;
    try {
      await enableSync(passphrase: password);
    } on SyncException catch (e) {
      // Only surface credential conflicts (e.g. cloud copy created with a
      // different password). Connectivity failures stay silent: the app keeps
      // working offline and sync can be turned on from Settings later.
      if (e.statusCode == 401 || syncConfig != null || (syncError ?? '').contains('Wrong passphrase')) {
        syncError ??= e.message;
      } else {
        syncError = null;
      }
      notifyListeners();
    } on SyncCryptoException catch (e) {
      syncError ??= e.message;
      notifyListeners();
    } catch (_) {
      // Ignore: nothing is shown at sign-in; retry from Settings → Sync.
    }
  }

  /// Links this device to encrypted cloud sync. If the account already has
  /// cloud data, it is decrypted and restored on this device; otherwise the
  /// current local data is uploaded as the first encrypted backup.
  ///
  /// KDF migration: keys are derived with the current v2 KDF (210k PBKDF2
  /// iterations). If the cloud copy still belongs to a pre-M27 build (legacy
  /// 60k KDF / old auth token), it is decrypted with the legacy key,
  /// re-encrypted with the v2 key and re-uploaded while rotating the server
  /// auth hash.
  Future<void> enableSync({String? serverUrl, required String passphrase}) async {
    if (!signedIn || account == null) {
      throw const SyncException('Sign in to your Vela account first.');
    }
    if (syncBusy) return;
    syncBusy = true;
    syncError = null;
    syncMessage = null;
    notifyListeners();
    try {
      final acct = account!;
      // The server URL is hidden from the UI: use the built-in backend unless
      // a caller (tests / self-hosters) passes one explicitly.
      final normalized = SyncClient.normalizeServer(
        (serverUrl == null || serverUrl.trim().isEmpty) ? kDefaultSyncServerUrl : serverUrl,
      );
      final keys = await deriveSyncKeys(email: acct.email, passphrase: passphrase);
      final now = DateTime.now().millisecondsSinceEpoch;
      final accountId = keys.accountId;

      SyncRemoteState? remote;
      var migratedFromLegacy = false;
      try {
        remote = await _syncHttpClient.pull(serverUrl: normalized, accountId: accountId, authToken: keys.authToken);
      } on SyncException catch (e) {
        if (e.statusCode != 401) rethrow;
        // The record exists but rejects the v2 auth token: either it was
        // created by a pre-M27 build with the legacy 60k KDF, or the
        // passphrase is wrong. Derive the legacy keys to find out.
        final legacy = await deriveLegacySyncKeys(email: acct.email, passphrase: passphrase);
        SyncRemoteState? legacyRemote;
        try {
          legacyRemote = await _syncHttpClient.pull(serverUrl: normalized, accountId: accountId, authToken: legacy.authToken);
        } on SyncException catch (legacyError) {
          if (legacyError.statusCode == 401) {
            throw const SyncException('Wrong passphrase for the existing cloud data on this account.', statusCode: 401);
          }
          rethrow;
        }
        if (legacyRemote == null) {
          throw const SyncException('Wrong passphrase for the existing cloud data on this account.', statusCode: 401);
        }
        final plain = await SyncPayloadCodec.decrypt(legacyRemote.blob, legacy.keyBytes);
        final decoded = jsonDecode(plain);
        if (decoded is! Map) throw const SyncException('Cloud data is not in a Vela sync format.');
        final newBlob = await SyncPayloadCodec.encrypt(plain, keys.keyBytes);
        SyncRemoteState pushedRemote;
        try {
          pushedRemote = await _syncHttpClient.push(
            serverUrl: normalized,
            accountId: accountId,
            authToken: legacy.authToken,
            blob: newBlob,
            deviceName: _deviceLabel(),
            rotateAuthToken: keys.authToken,
          );
        } on SyncException {
          // The rotating push may have reached the server even if its response
          // was lost; verify with the new key before giving up.
          final check = await _syncHttpClient.pull(serverUrl: normalized, accountId: accountId, authToken: keys.authToken);
          if (check == null) rethrow;
          pushedRemote = check;
        }
        final verified = jsonDecode(await SyncPayloadCodec.decrypt(pushedRemote.blob, keys.keyBytes));
        if (verified is! Map) throw const SyncException('Cloud data is not in a Vela sync format.');
        remote = SyncRemoteState(
          blob: pushedRemote.blob,
          revision: pushedRemote.revision,
          updatedAt: pushedRemote.updatedAt,
          updatedBy: pushedRemote.updatedBy,
        );
        migratedFromLegacy = true;
      }

      if (remote != null) {
        final plain = await SyncPayloadCodec.decrypt(remote.blob, keys.keyBytes);
        final decoded = jsonDecode(plain);
        if (decoded is! Map) throw const SyncException('Cloud data is not in a Vela sync format.');
        final payload = jsonEncode(decoded);
        await _applySyncData(Map<String, dynamic>.from(decoded));
        syncConfig = SyncConfig(
          serverUrl: normalized,
          keyBase64: base64Encode(keys.keyBytes),
          lastRevision: remote.revision,
          lastSyncedAt: remote.updatedAt > 0 ? remote.updatedAt : now,
          lastSyncedHash: syncPayloadHash(payload),
          enabled: true,
          kdfVersion: kSyncKdfVersion,
        );
        await _storage.saveSyncConfig(syncConfig!);
        await _saveSyncBase(payload, keys.keyBytes);
        syncMessage = migratedFromLegacy ? 'Restored your data from the cloud · security upgraded' : 'Restored your data from the cloud';
      } else {
        final localPayload = _encodeSyncPayload();
        final blob = await SyncPayloadCodec.encrypt(localPayload, keys.keyBytes);
        final pushed = await _syncHttpClient.push(
          serverUrl: normalized,
          accountId: accountId,
          authToken: keys.authToken,
          blob: blob,
          deviceName: _deviceLabel(),
        );
        syncConfig = SyncConfig(
          serverUrl: normalized,
          keyBase64: base64Encode(keys.keyBytes),
          lastRevision: pushed.revision,
          lastSyncedAt: pushed.updatedAt > 0 ? pushed.updatedAt : now,
          lastSyncedHash: syncPayloadHash(localPayload),
          enabled: true,
          kdfVersion: kSyncKdfVersion,
        );
        await _storage.saveSyncConfig(syncConfig!);
        await _saveSyncBase(localPayload, keys.keyBytes);
        syncMessage = 'Encrypted backup created in the cloud';
      }
      await _storage.setSyncOptOut(false);
      _startSyncRuntimeIfNeeded();
    } on SyncCryptoException catch (e) {
      syncError = e.message;
      throw SyncException(e.message);
    } on SyncException catch (e) {
      syncError = e.message;
      rethrow;
    } on FormatException {
      const message = 'Cloud data is damaged or not in a Vela sync format.';
      syncError = message;
      throw const SyncException(message);
    } catch (_) {
      const message = 'Could not turn on sync. Check the server URL and try again.';
      syncError = message;
      throw const SyncException(message);
    } finally {
      syncBusy = false;
      notifyListeners();
    }
  }

  /// Manual (silent=false) or automatic (silent=true) sync pass.
  ///
  /// Per-item three-way merge protocol (server stays zero-knowledge):
  /// - no cloud copy → upload the local snapshot and remember it as the base
  /// - remote content == local content → align revision/base only
  /// - local unchanged, remote newer → fast-forward (apply the cloud snapshot)
  /// - local changed, remote unchanged → push the local snapshot
  /// - both changed → merge base/local/remote per item ([mergeSyncPayloads]),
  ///   apply the merged result locally and push it when it differs from the
  ///   remote copy. Conflicts resolve deterministically on every device.
  /// - no stored base yet (upgrading from pre-M27 builds) → previous
  ///   last-write-wins behaviour for that first conflicting sync.
  Future<void> syncNow({bool silent = false}) async {
    final cfg = syncConfig;
    final acct = account;
    if (cfg == null || !cfg.enabled || acct == null || syncBusy) return;
    syncBusy = true;
    syncError = null;
    if (!silent) syncMessage = null;
    notifyListeners();
    try {
      final keyBytes = Uint8List.fromList(base64Decode(cfg.keyBase64));
      final accountId = syncAccountIdForEmail(acct.email);
      final authToken = syncAuthTokenForKey(keyBytes);
      final now = DateTime.now().millisecondsSinceEpoch;
      final remote = await _syncHttpClient.pull(serverUrl: cfg.serverUrl, accountId: accountId, authToken: authToken);

      if (remote == null) {
        // No cloud copy yet (first device or server data reset): upload ours.
        final localPayload = _encodeSyncPayload();
        final blob = await SyncPayloadCodec.encrypt(localPayload, keyBytes);
        final pushed = await _syncHttpClient.push(
          serverUrl: cfg.serverUrl,
          accountId: accountId,
          authToken: authToken,
          blob: blob,
          deviceName: _deviceLabel(),
        );
        syncConfig = cfg.copyWith(
          lastRevision: pushed.revision,
          lastSyncedAt: pushed.updatedAt > 0 ? pushed.updatedAt : now,
          lastSyncedHash: _hashSyncPayload(localPayload),
        );
        await _storage.saveSyncConfig(syncConfig!);
        await _saveSyncBase(localPayload, keyBytes);
        syncMessage = 'Synced to the cloud';
        return;
      }

      final localPayload = _encodeSyncPayload();
      final localHash = _hashSyncPayload(localPayload);
      final localChanged = localHash != cfg.lastSyncedHash;

      Future<void> applyAndAlign(Map<String, dynamic> payloadMap, {required String payloadText, required int revision, required int updatedAt}) async {
        await _applySyncData(payloadMap);
        syncConfig = cfg.copyWith(
          lastRevision: revision,
          lastSyncedAt: updatedAt > 0 ? updatedAt : now,
          lastSyncedHash: _hashSyncPayload(payloadText),
        );
        await _storage.saveSyncConfig(syncConfig!);
        await _saveSyncBase(payloadText, keyBytes);
      }

      final remotePlain = await SyncPayloadCodec.decrypt(remote.blob, keyBytes);
      final remoteDecoded = jsonDecode(remotePlain);
      if (remoteDecoded is! Map) throw const SyncException('Cloud data is not in a Vela sync format.');
      final remoteMap = Map<String, dynamic>.from(remoteDecoded);
      final remoteHash = _hashSyncPayload(remotePlain);

      if (remote.revision == cfg.lastRevision && !localChanged) {
        // Remote revision unchanged and nothing local to push.
        if (_storage.loadSyncBaseBlob() == null) await _saveSyncBase(localPayload, keyBytes);
        syncConfig = cfg.copyWith(lastSyncedAt: now);
        await _storage.saveSyncConfig(syncConfig!);
        syncMessage = 'Up to date';
        return;
      }

      if (remoteHash == localHash) {
        // Same content on both sides (e.g. our push echoed back or identical
        // edits): just align revision metadata and remember the base.
        await applyAndAlign(remoteMap, payloadText: localPayload, revision: remote.revision, updatedAt: remote.updatedAt);
        syncMessage = 'Up to date';
        return;
      }

      if (!localChanged) {
        // Only the cloud changed → fast-forward to the remote snapshot.
        await applyAndAlign(remoteMap, payloadText: remotePlain, revision: remote.revision, updatedAt: remote.updatedAt);
        syncMessage = 'Updated from the cloud';
        return;
      }

      // Local changed too. Merge per item when we know the common ancestor.
      final base = await _loadSyncBase(keyBytes);
      if (base == null) {
        // No ancestor yet (first sync after upgrading from a pre-merge build):
        // keep the previous behaviour for this pull and establish a base.
        await applyAndAlign(remoteMap, payloadText: remotePlain, revision: remote.revision, updatedAt: remote.updatedAt);
        syncMessage = 'Updated from the cloud';
        return;
      }

      final merged = mergeSyncPayloads(base: base, local: jsonDecode(localPayload) as Map<String, dynamic>, remote: remoteMap);
      final mergedPayload = jsonEncode(merged.payload);
      final mergedHash = _hashSyncPayload(mergedPayload);
      final applyNeeded = mergedHash != localHash;
      final pushNeeded = mergedHash != remoteHash;
      if (applyNeeded) await _applySyncData(merged.payload);

      var revision = remote.revision;
      var updatedAt = remote.updatedAt;
      if (pushNeeded) {
        final blob = await SyncPayloadCodec.encrypt(mergedPayload, keyBytes);
        final pushed = await _syncHttpClient.push(
          serverUrl: cfg.serverUrl,
          accountId: accountId,
          authToken: authToken,
          blob: blob,
          deviceName: _deviceLabel(),
        );
        revision = pushed.revision;
        if (pushed.updatedAt > 0) updatedAt = pushed.updatedAt;
      }
      syncConfig = cfg.copyWith(
        lastRevision: revision,
        lastSyncedAt: updatedAt > 0 ? updatedAt : now,
        lastSyncedHash: mergedHash,
      );
      await _storage.saveSyncConfig(syncConfig!);
      await _saveSyncBase(mergedPayload, keyBytes);

      if (merged.conflicts > 0) {
        syncMessage = 'Merged changes from another device · ${merged.conflicts} conflict${merged.conflicts == 1 ? '' : 's'} resolved';
      } else if (applyNeeded && !pushNeeded) {
        syncMessage = 'Updated from the cloud';
      } else if (pushNeeded && !applyNeeded) {
        syncMessage = 'Synced to the cloud';
      } else {
        syncMessage = 'Merged changes from another device';
      }
    } on SyncCryptoException catch (e) {
      syncError = e.message;
      if (!silent) throw SyncException(e.message);
    } on SyncException catch (e) {
      if (e.statusCode == 401 && (syncConfig?.kdfVersion ?? kSyncKdfVersion) < kSyncKdfVersion) {
        const message = 'Cloud data uses a newer security format. Turn sync off and on again with your passphrase.';
        syncError = message;
        if (!silent) throw const SyncException(message);
      } else {
        syncError = e.message;
        if (!silent) rethrow;
      }
    } on FormatException {
      const message = 'Cloud data is damaged or not in a Vela sync format.';
      syncError = message;
      if (!silent) throw const SyncException(message);
    } catch (_) {
      const message = 'Could not sync right now. Check the sync server and your connection.';
      syncError = message;
      if (!silent) throw const SyncException(message);
    } finally {
      syncBusy = false;
      notifyListeners();
    }
  }

  /// Turns sync off on this device. The encrypted cloud copy is kept so other
  /// devices (or this device after re-entering the passphrase) can restore it.
  Future<void> disableSync() async {
    _stopSyncRuntime();
    await _storage.clearSyncConfig();
    await _storage.clearSyncBaseBlob();
    // Remember that the user switched sync off, so signing in again on this
    // device does not silently turn it back on.
    await _storage.setSyncOptOut(true);
    syncConfig = null;
    syncBusy = false;
    syncError = null;
    syncMessage = null;
    notifyListeners();
  }

  // --------------------------------------------------------- home customization

  String _catalogSectionId(CatalogRow row) => 'catalog:${row.addonUrl}|${row.catalog.type}|${row.catalog.id}';

  List<HomeSectionInfo> get homeSections {
    final canonical = <HomeSectionInfo>[
      const HomeSectionInfo(
        id: 'continue',
        title: 'Continue Watching',
        subtitle: 'Titles you are part-way through',
        isContinue: true,
      ),
      const HomeSectionInfo(
        id: 'library',
        title: 'Your Library',
        subtitle: 'Your saved watchlist',
        isLibrary: true,
      ),
      const HomeSectionInfo(
        id: 'local',
        title: 'Local files',
        subtitle: 'Your own videos on this device',
        isLocal: true,
      ),
      for (final row in catalogRows)
        HomeSectionInfo(
          id: _catalogSectionId(row),
          title: row.catalog.name.isNotEmpty ? row.catalog.name : row.addonName,
          subtitle: 'Catalog · ${row.addonName}',
          catalog: row,
        ),
    ];
    final byId = {for (final s in canonical) s.id: s};
    final result = <HomeSectionInfo>[];
    final seen = <String>{};
    for (final pref in settings.homeSections) {
      final section = byId[pref.id];
      if (section != null && seen.add(pref.id)) {
        result.add(section.copyWith(visible: pref.visible));
      }
    }
    for (final section in canonical) {
      if (seen.add(section.id)) result.add(section);
    }
    return result;
  }

  /// Snapshot of the current Home sections in display order, keeping prefs for
  /// sections that are not loaded right now (e.g. an addon temporarily offline).
  List<HomeSectionPref> _homePrefsSnapshot() {
    final visibleList = homeSections;
    final snapshot = visibleList.map((s) => HomeSectionPref(id: s.id, visible: s.visible)).toList();
    final known = snapshot.map((p) => p.id).toSet();
    for (final old in settings.homeSections) {
      if (!known.contains(old.id)) snapshot.add(old);
    }
    return snapshot;
  }

  Future<void> _saveHomeLayout(List<HomeSectionPref> prefs) async {
    settings = settings.copyWith(homeSections: prefs);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> setHomeSectionVisible(String id, bool visible) async {
    final prefs = _homePrefsSnapshot();
    final index = prefs.indexWhere((p) => p.id == id);
    if (index >= 0) {
      prefs[index] = prefs[index].copyWith(visible: visible);
    } else {
      prefs.add(HomeSectionPref(id: id, visible: visible));
    }
    await _saveHomeLayout(prefs);
  }

  /// [oldIndex]/[newIndex] follow `ReorderableListView.onReorderItem`
  /// semantics (newIndex is already adjusted for the removed item).
  Future<void> reorderHomeSections(int oldIndex, int newIndex) async {
    final prefs = _homePrefsSnapshot();
    if (oldIndex < 0 || oldIndex >= prefs.length) return;
    final item = prefs.removeAt(oldIndex);
    prefs.insert(newIndex.clamp(0, prefs.length), item);
    await _saveHomeLayout(prefs);
  }

  Future<void> resetHomeCustomization() async {
    settings = settings.copyWith(showHeroSpotlight: true, posterScale: 1.0, homeSections: const []);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  // ----------------------------------------------------------------- settings

  WebDavClient get _dav => webDavClient ??= WebDavClient();

  /// Verifies and adds a WebDAV media server. Credentials are stored only in
  /// OS secure storage (and the encrypted sync snapshot), never in prefs.
  Future<MediaServerConfig> addWebDavServer({
    required String url,
    required String username,
    required String password,
    String name = '',
  }) async {
    final normalized = WebDavClient.normalizeUrl(url);
    final user = username.trim();
    final pass = password.trim();
    if (user.isEmpty) throw const WebDavException('Enter the WebDAV username.');
    if (pass.isEmpty) throw const WebDavException('Enter the WebDAV password.');
    await _dav.list('$normalized/', username: user, password: pass);
    final probe = MediaServerConfig(id: 'probe', name: name.trim(), url: normalized, username: user, password: pass);
    if (mediaServers.any((s) => s.key == probe.key)) {
      throw const WebDavException('That WebDAV server is already added.');
    }
    var id = 'dav${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
    while (mediaServers.any((s) => s.id == id)) {
      id = '${id}x';
    }
    final config = MediaServerConfig(id: id, name: name.trim(), url: normalized, username: user, password: pass);
    mediaServers = [...mediaServers, config];
    await _storage.saveMediaServers(mediaServers);
    notifyListeners();
    _markSyncDirty();
    return config;
  }

  /// Lists folders and files in a WebDAV server (top-level share when
  /// [folderUrl] is null).
  Future<List<WebDavEntry>> browseWebDav(MediaServerConfig server, {String? folderUrl}) {
    if (!server.enabled) {
      throw const WebDavException('This media server is disabled.');
    }
    if (server.kind != 'webdav') {
      throw const WebDavException('That is not a WebDAV server.');
    }
    return _dav.list(folderUrl ?? '${server.url}/', username: server.username, password: server.password);
  }

  JellyfinClient get _jellyfinMedia => jellyfinClient ??= JellyfinClient();

  /// Verifies and adds a Jellyfin or Emby media server. Credentials are kept
  /// only in OS secure storage (and the encrypted sync snapshot).
  Future<MediaServerConfig> addJellyfinServer({
    required String kind,
    required String url,
    required String username,
    required String password,
    String name = '',
  }) async {
    final k = kind == 'emby' ? 'emby' : (kind == 'jellyfin' ? 'jellyfin' : '');
    if (k.isEmpty) throw const JellyfinException('Choose Jellyfin or Emby.');
    final normalized = JellyfinClient.normalizeUrl(url);
    final user = username.trim();
    final pass = password.trim();
    if (user.isEmpty) throw const JellyfinException('Enter the server username.');
    if (pass.isEmpty) throw const JellyfinException('Enter the server password.');
    final client = _jellyfinMedia;
    final session = await client.login(normalized, username: user, password: pass);
    await client.items(normalized, session);
    final probe = MediaServerConfig(id: 'probe', kind: k, name: name.trim(), url: normalized, username: user, password: pass);
    if (mediaServers.any((s) => s.key == probe.key)) {
      throw JellyfinException('That ${JellyfinClient.kindLabel(k)} server is already added.');
    }
    var id = '${k == 'emby' ? 'emby' : 'jf'}${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
    while (mediaServers.any((s) => s.id == id)) {
      id = '${id}x';
    }
    final config = MediaServerConfig(id: id, kind: k, name: name.trim(), url: normalized, username: user, password: pass);
    mediaServers = [...mediaServers, config];
    await _storage.saveMediaServers(mediaServers);
    notifyListeners();
    _markSyncDirty();
    return config;
  }

  /// Signs in again and lists movies + episodes from a Jellyfin/Emby server.
  Future<List<JellyfinItem>> browseJellyfin(MediaServerConfig server) async {
    if (!server.enabled) {
      throw const JellyfinException('This media server is disabled.');
    }
    if (server.kind != 'jellyfin' && server.kind != 'emby') {
      throw const JellyfinException('That is not a Jellyfin or Emby server.');
    }
    final client = _jellyfinMedia;
    final session = await client.login(server.url, username: server.username, password: server.password);
    return client.items(server.url, session);
  }

  Future<void> removeMediaServer(String key) async {
    mediaServers = mediaServers.where((s) => s.key != key).toList();
    await _storage.saveMediaServers(mediaServers);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> setMediaServerEnabled(String key, bool enabled) async {
    mediaServers = mediaServers.map((s) => s.key == key ? s.copyWith(enabled: enabled) : s).toList();
    await _storage.saveMediaServers(mediaServers);
    notifyListeners();
    _markSyncDirty();
  }

  Future<LocalMediaStore> _mediaStore() async {
    return localMediaStore ??= LocalMediaStore(await getApplicationSupportDirectory());
  }

  // ------------------------------------------------------------- downloads

  /// Offline download tasks started in this session (active, done, failed or
  /// canceled). Completed files live in [localMedia] and are device-only.
  List<DownloadTask> get downloads => List.unmodifiable(_downloads);

  void _setDownload(String id, DownloadTask Function(DownloadTask) update) {
    final i = _downloads.indexWhere((t) => t.id == id);
    if (i < 0) return;
    _downloads = [..._downloads]..[i] = update(_downloads[i]);
    if (!_disposed) notifyListeners();
  }

  /// Starts an offline download of a **direct video file** URL into app-private
  /// storage (M46). Only direct video file links are accepted
  /// ([isDownloadableVideoUrl]); HLS/DASH playlists, segmented streams, addon
  /// stream endpoints and web pages are rejected and return null. Pass
  /// [headers] for servers that need auth (e.g. WebDAV Basic auth).
  ///
  /// [trustedSource] relaxes the file-extension rule for **your own media
  /// servers** (WebDAV / Jellyfin / Emby): their stream URLs often have no
  /// file extension (e.g. `/Videos/<id>/stream?static=true&api_key=…`). The
  /// URL still has to be http(s), and the response is still rejected if it is
  /// HTML, an HLS/DASH manifest, JSON or XML.
  Future<DownloadTask?> startDownload(String url, {String? name, Map<String, String>? headers, bool trustedSource = false}) async {
    final trimmed = url.trim();
    final uri = Uri.tryParse(trimmed);
    final isHttp = uri != null && (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
    if (!isHttp) return null;
    if (!trustedSource && !isDownloadableVideoUrl(trimmed)) return null;
    var displayName = (name ?? '').trim();
    final urlName = downloadFileNameFromUrl(trimmed);
    if (displayName.isEmpty) {
      displayName = urlName.isEmpty ? 'video' : urlName;
    } else if (!displayName.contains('.') && urlName.contains('.')) {
      displayName = '$displayName.${urlName.split('.').last}';
    }
    final id = 'dl-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${++_downloadSeq}';
    _downloads = [
      DownloadTask(id: id, url: trimmed, name: displayName, status: DownloadStatus.downloading),
      ..._downloads,
    ];
    if (!_disposed) notifyListeners();
    unawaited(_runDownload(id, trimmed, displayName, headers ?? const {}));
    return _downloads.firstWhere((t) => t.id == id);
  }

  /// Cancels an active download; any partial file is removed.
  void cancelDownload(String id) {
    final i = _downloads.indexWhere((t) => t.id == id);
    if (i < 0 || !_downloads[i].isActive) return;
    _canceledDownloads.add(id);
    final client = _downloadClients.remove(id);
    try {
      client?.close();
    } catch (_) {}
    _setDownload(id, (t) => t.copyWith(status: DownloadStatus.canceled));
  }

  /// Removes a finished/failed/canceled task from the list (the saved file, if
  /// any, stays in [localMedia] until the user deletes the local file).
  void dismissDownload(String id) {
    final i = _downloads.indexWhere((t) => t.id == id);
    if (i < 0 || _downloads[i].isActive) return;
    _downloads = [..._downloads]..removeAt(i);
    if (!_disposed) notifyListeners();
  }

  static bool _hasVideoExtension(String name) {
    final lower = name.trim().toLowerCase();
    final dot = lower.lastIndexOf('.');
    if (dot <= 0 || dot == lower.length - 1) return false;
    return kDownloadableVideoExtensions.contains(lower.substring(dot + 1));
  }

  static String? _extensionForVideoContentType(String contentType) {
    final base = contentType.split(';').first.trim().toLowerCase();
    switch (base) {
      case 'video/mp4':
        return '.mp4';
      case 'video/x-matroska':
      case 'video/mkv':
        return '.mkv';
      case 'video/webm':
        return '.webm';
      case 'video/quicktime':
        return '.mov';
      case 'video/x-msvideo':
      case 'video/avi':
        return '.avi';
      case 'video/mp2t':
        return '.ts';
      case 'video/mpeg':
        return '.mpg';
      case 'video/x-ms-wmv':
        return '.wmv';
      case 'video/3gpp':
        return '.3gp';
      case 'video/x-flv':
        return '.flv';
      default:
        return null;
    }
  }

  Future<void> _runDownload(String id, String url, String name, Map<String, String> headers) async {
    final client = (downloadClientFactory ?? http.Client.new)();
    _downloadClients[id] = client;
    var received = 0;
    var lastNotify = 0;
    try {
      final request = http.Request('GET', Uri.parse(url));
      request.headers.addAll(headers);
      final response = await client.send(request);
      if (_canceledDownloads.contains(id)) throw const _DownloadCanceledException();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _DownloadFailedException('The server returned HTTP ${response.statusCode}.');
      }
      final total = response.contentLength ?? 0;
      if (total > LocalMediaStore.maxFileBytes) {
        throw const _DownloadFailedException('That file is too large (max 4 GB).');
      }
      final type = (response.headers['content-type'] ?? '').toLowerCase();
      if (type.startsWith('text/') || type.contains('mpegurl') || type.contains('dash+xml') || type.contains('json') || type.contains('xml')) {
        throw const _DownloadFailedException('That link did not return a video file.');
      }
      // Server streams without a file name extension (Jellyfin/Emby `/stream`)
      // get one from the response Content-Type so the saved file is recognised
      // as a video by the local player and the Local files list.
      var finalName = name;
      if (!_hasVideoExtension(finalName)) {
        final ext = _extensionForVideoContentType(type);
        if (ext != null) {
          finalName = '$finalName$ext';
          _setDownload(id, (t) => t.copyWith(name: finalName));
        }
      }
      if (total > 0) _setDownload(id, (t) => t.copyWith(totalBytes: total));
      final store = await _mediaStore();
      Stream<List<int>> chunks() async* {
        await for (final chunk in response.stream) {
          if (_canceledDownloads.contains(id)) throw const _DownloadCanceledException();
          received += chunk.length;
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          if (nowMs - lastNotify >= 90) {
            lastNotify = nowMs;
            _setDownload(id, (t) => t.copyWith(receivedBytes: received));
          }
          yield chunk;
        }
      }

      final file = await store.importFromStream(chunks(), displayName: finalName);
      if (_canceledDownloads.contains(id)) {
        await store.deleteFile(file);
        throw const _DownloadCanceledException();
      }
      localMedia = [file, ...localMedia];
      await _storage.saveLocalMedia(localMedia);
      _setDownload(id, (t) => t.copyWith(status: DownloadStatus.done, receivedBytes: received, totalBytes: received, mediaId: file.id));
    } on _DownloadCanceledException {
      _setDownload(id, (t) => t.copyWith(status: DownloadStatus.canceled));
    } on _DownloadFailedException catch (e) {
      _setDownload(id, (t) => t.copyWith(status: DownloadStatus.failed, error: e.message));
    } on FileSystemException catch (e) {
      final msg = e.message.contains('too large') ? 'That file is too large (max 4 GB).' : 'Could not save the file on this device.';
      _setDownload(id, (t) => t.copyWith(status: DownloadStatus.failed, error: msg));
    } on SocketException {
      _setDownload(id, (t) => t.copyWith(status: DownloadStatus.failed, error: 'Could not reach that link. Check the URL and your connection.'));
    } on TimeoutException {
      _setDownload(id, (t) => t.copyWith(status: DownloadStatus.failed, error: 'The download timed out.'));
    } on http.ClientException {
      final canceled = _canceledDownloads.contains(id);
      _setDownload(id, (t) => t.copyWith(
            status: canceled ? DownloadStatus.canceled : DownloadStatus.failed,
            error: canceled ? null : 'Could not reach that link. Check the URL and your connection.',
          ));
    } catch (_) {
      final canceled = _canceledDownloads.contains(id);
      _setDownload(id, (t) => t.copyWith(
            status: canceled ? DownloadStatus.canceled : DownloadStatus.failed,
            error: canceled ? null : 'Could not download that file.',
          ));
    } finally {
      _downloadClients.remove(id);
      _canceledDownloads.remove(id);
      try {
        client.close();
      } catch (_) {}
    }
  }

  /// Copies a file already on disk into app-private storage and records it.
  Future<LocalMediaFile?> importLocalMediaFile(String sourcePath, {String? name}) async {
    try {
      final store = await _mediaStore();
      final file = await store.importFile(sourcePath, displayName: name);
      localMedia = [file, ...localMedia];
      await _storage.saveLocalMedia(localMedia);
      notifyListeners();
      return file;
    } catch (_) {
      return null;
    }
  }

  /// Streams picked bytes into app-private storage (works with content URIs).
  Future<LocalMediaFile?> importLocalMediaStream(Stream<List<int>> stream, {required String name}) async {
    try {
      final store = await _mediaStore();
      final file = await store.importFromStream(stream, displayName: name);
      localMedia = [file, ...localMedia];
      await _storage.saveLocalMedia(localMedia);
      notifyListeners();
      return file;
    } catch (_) {
      return null;
    }
  }

  Future<void> removeLocalMedia(String id) async {
    final index = localMedia.indexWhere((f) => f.id == id);
    if (index < 0) return;
    final file = localMedia[index];
    localMedia = [...localMedia]..removeAt(index);
    await _storage.saveLocalMedia(localMedia);
    try {
      final store = await _mediaStore();
      await store.deleteFile(file);
    } catch (_) {}
    notifyListeners();
  }

  IntroMarker? introMarkerFor(String seriesKey) => introMarkers[seriesKey];

  Future<void> saveIntroMarker(String seriesKey, IntroMarker marker) async {
    if (seriesKey.isEmpty || !marker.isValid) return;
    introMarkers = {...introMarkers, seriesKey: marker};
    await _storage.saveIntroMarkers(introMarkers);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> clearIntroMarker(String seriesKey) async {
    if (!introMarkers.containsKey(seriesKey)) return;
    final next = {...introMarkers}..remove(seriesKey);
    introMarkers = next;
    await _storage.saveIntroMarkers(introMarkers);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> setAutoSkipIntro(bool value) async {
    settings = settings.copyWith(autoSkipIntro: value);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> setAutoPick(bool value) async {
    settings = settings.copyWith(autoPickBestSource: value);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> setFastStart(bool value) async {
    settings = settings.copyWith(fastStart: value);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> setPreferredQuality(String value) async {
    if (!const ['best', '1080p', '720p'].contains(value)) return;
    settings = settings.copyWith(preferredQuality: value);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  /// Preferred audio/content language: an ISO 639-1 code or 'any' (invalid → any).
  Future<void> setAudioLanguage(String id) async {
    final valid = kAudioLanguageIds.contains(id) ? id : 'any';
    settings = settings.copyWith(audioLanguage: valid);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  /// Whether auto-pick tries the lightest source first.
  Future<void> setPreferLighterStreams(bool value) async {
    settings = settings.copyWith(preferLighterStreams: value);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  /// How the player sizes the video picture (see [kVideoFitIds]). Persisted per
  /// profile and synced; invalid values fall back to 'fit'.
  Future<void> setVideoFit(String id) async {
    final valid = normalizeVideoFit(id);
    if (settings.videoFit == valid) return;
    settings = settings.copyWith(videoFit: valid);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> setAllowCamSources(bool value) async {
    settings = settings.copyWith(allowCamSources: value);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> setAutoplayNext(bool value) async {
    settings = settings.copyWith(autoplayNext: value);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> setRelockOnBackground(bool value) async {
    settings = settings.copyWith(relockOnBackground: value);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> setAccent(String id) async {
    final valid = kAccentPresets.any((a) => a.id == id) ? id : 'ember';
    settings = settings.copyWith(accent: valid);
    VelaColors.applyAccent(valid);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  /// Switches the app appearance between dark, AMOLED (true black) and light.
  Future<void> setTheme(String id) async {
    final valid = VelaThemeMode.ids.contains(id) ? id : 'dark';
    settings = settings.copyWith(theme: valid);
    VelaColors.applyTheme(valid);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  /// Subtitle text size: small / medium / large / xlarge (invalid → medium).
  Future<void> setSubtitleSize(String id) async {
    final valid = SubtitleSize.ids.contains(id) ? id : 'medium';
    settings = settings.copyWith(subtitleSize: valid);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  /// Subtitle background opacity: off / low / medium / high (invalid → medium).
  Future<void> setSubtitleBackground(String id) async {
    final valid = SubtitleBackground.ids.contains(id) ? id : 'medium';
    settings = settings.copyWith(subtitleBackground: valid);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  /// Subtitle text colour: white / yellow / green (invalid → white).
  Future<void> setSubtitleColor(String id) async {
    final valid = SubtitleColor.ids.contains(id) ? id : 'white';
    settings = settings.copyWith(subtitleColor: valid);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  /// Subtitle timing offset in milliseconds (M45): clamped to ±10 s and snapped
  /// to 500 ms steps. 0 resets to the authored timing. Per profile and synced.
  Future<void> setSubtitleDelayMs(int ms) async {
    final valid = normalizeSubtitleDelayMs(ms);
    if (settings.subtitleDelayMs == valid) return;
    settings = settings.copyWith(subtitleDelayMs: valid);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  /// Interface language: 'system' (follow the device), 'en' or 'es'
  /// (invalid → system).
  Future<void> setLanguage(String id) async {
    final valid = const ['system', 'en', 'es'].contains(id) ? id : 'system';
    settings = settings.copyWith(language: valid);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    await _storage.saveUiLanguage(valid);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> setShowHeroSpotlight(bool value) async {
    settings = settings.copyWith(showHeroSpotlight: value);
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }

  Future<void> setPosterScale(double value) async {
    settings = settings.copyWith(posterScale: value.clamp(0.8, 1.25));
    await _storage.saveSettings(settings, profileId: activeProfileId);
    notifyListeners();
    _markSyncDirty();
  }
}

class _DownloadCanceledException implements Exception {
  const _DownloadCanceledException();
}

class _DownloadFailedException implements Exception {
  final String message;
  const _DownloadFailedException(this.message);
}

/// Result of [AppState.checkCloudSignIn]: whether the entered email + password
/// match an encrypted cloud account, without changing anything on the device.
enum CloudSignInCheck { verified, noBackup, wrongCredentials, unreachable, damaged }
