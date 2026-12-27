import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'secure_store.dart';

/// Local-first persistence. Nothing here leaves the device.
///
/// Profile-scoped data (library, progress, settings, channel favourites) is
/// stored under the legacy keys for the default profile ([Profile.defaultId])
/// so existing single-profile users keep their data, and under
/// `<key>.<profileId>` for any additional profile. Sources (addons, playlists,
/// Xtream accounts) are account-level and shared by every profile.
class Storage {
  static const _kAddons = 'vela.addons.v1';
  static const _kLibrary = 'vela.library.v1';
  static const _kProgress = 'vela.progress.v1';
  static const _kSettings = 'vela.settings.v1';
  static const _kOnboarded = 'vela.onboarded.v1';
  static const _kGuest = 'vela.guest.v1';
  static const _kPlaylists = 'vela.playlists.v1';
  static const _kChannelFavorites = 'vela.iptv.favorites.v1';
  static const _kXtreamAccounts = 'vela.xtream.v1';
  static const _kSyncConfig = 'vela.sync.v1';
  static const _kSyncBase = 'vela.sync.base.v1';
  static const _kSyncOptOut = 'vela.sync.optout.v1';
  static const _kMediaServers = 'vela.media_servers.v1';
  static const _kPinGuard = 'vela.pin.guard.v1';
  static const _kIntroMarkers = 'vela.intro.markers.v1';
  static const _kLocalMedia = 'vela.local.media.v1';
  static const _kProfiles = 'vela.profiles.v1';
  static const _kActiveProfile = 'vela.profile.active.v1';
  static const _kUiLanguage = 'vela.language.v1';
  static const _kCatalogCache = 'vela.catalogs.cache.v1';

  static const _profileScopedBases = [_kLibrary, _kProgress, _kSettings, _kChannelFavorites];

  final SharedPreferences _prefs;
  final SecureStore _secure;

  /// In-memory mirrors of the secrets kept in secure storage, loaded once by
  /// [Storage.open] so existing synchronous call sites keep working.
  String? _playlistsRaw;
  String? _xtreamRaw;
  String? _syncRaw;
  String? _mediaServersRaw;
  bool _secureReady = false;

  /// Direct construction is used by unit tests; without [secureStore] secrets
  /// live in memory / legacy prefs on this instance. Use [Storage.open] in the
  /// app so secrets go to the platform secure store.
  Storage(this._prefs, {SecureStore? secureStore}) : _secure = secureStore ?? MemorySecureStore();

  static Future<Storage> open({SecureStore? secureStore}) async {
    final storage = Storage(await SharedPreferences.getInstance(), secureStore: secureStore ?? const PlatformSecureStore());
    await storage._initSecureStorage();
    return storage;
  }

  /// Moves secrets from legacy plaintext SharedPreferences keys into the
  /// secure store (one-time migration) and loads them into memory.
  Future<void> _initSecureStorage() async {
    const secretKeys = [_kSyncConfig, _kXtreamAccounts, _kPlaylists, _kMediaServers];
    for (final key in secretKeys) {
      final legacy = _prefs.getString(key);
      final existing = await _secure.read(key);
      if (existing == null && legacy != null && legacy.isNotEmpty) {
        await _secure.write(key, legacy);
      }
      if (legacy != null) await _prefs.remove(key);
    }
    _playlistsRaw = await _secure.read(_kPlaylists);
    _xtreamRaw = await _secure.read(_kXtreamAccounts);
    _syncRaw = await _secure.read(_kSyncConfig);
    _mediaServersRaw = await _secure.read(_kMediaServers);
    _secureReady = true;
  }

  String? _readSecret(String key) {
    switch (key) {
      case _kPlaylists:
        if (_playlistsRaw != null) return _playlistsRaw;
      case _kXtreamAccounts:
        if (_xtreamRaw != null) return _xtreamRaw;
      case _kSyncConfig:
        if (_syncRaw != null) return _syncRaw;
      case _kMediaServers:
        if (_mediaServersRaw != null) return _mediaServersRaw;
    }
    // Legacy read for Storage constructed directly in unit tests.
    if (!_secureReady) return _prefs.getString(key);
    return null;
  }

  Future<void> _writeSecret(String key, String value) async {
    switch (key) {
      case _kPlaylists:
        _playlistsRaw = value;
      case _kXtreamAccounts:
        _xtreamRaw = value;
      case _kSyncConfig:
        _syncRaw = value;
      case _kMediaServers:
        _mediaServersRaw = value;
    }
    if (!_secureReady) {
      await _prefs.setString(key, value);
      return;
    }
    await _secure.write(key, value);
  }

  Future<void> _deleteSecret(String key) async {
    switch (key) {
      case _kPlaylists:
        _playlistsRaw = null;
      case _kXtreamAccounts:
        _xtreamRaw = null;
      case _kSyncConfig:
        _syncRaw = null;
      case _kMediaServers:
        _mediaServersRaw = null;
    }
    if (!_secureReady) {
      await _prefs.remove(key);
      return;
    }
    await _secure.delete(key);
  }

  static String _scoped(String base, String profileId) =>
      profileId == Profile.defaultId || profileId.isEmpty ? base : '$base.$profileId';

  // --- onboarding (account-level) ---
  bool get onboarded => _prefs.getBool(_kOnboarded) ?? false;
  Future<void> setOnboarded(bool value) => _prefs.setBool(_kOnboarded, value);

  /// True while this device is in a device-local guest session (no account,
  /// no sync). Cleared when an account is created/signed in or the user exits.
  bool get guestSession => _prefs.getBool(_kGuest) ?? false;
  Future<void> setGuestSession(bool value) =>
      value ? _prefs.setBool(_kGuest, true) : _prefs.remove(_kGuest);

  // --- profiles ---
  List<Profile> loadProfiles() {
    final raw = _prefs.getString(_kProfiles);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      final seen = <String>{};
      final out = <Profile>[];
      for (final e in list) {
        if (e is! Map) continue;
        final p = Profile.fromJson(Map<String, dynamic>.from(e));
        if (p.id.isEmpty || p.name.isEmpty || !seen.add(p.id)) continue;
        out.add(p);
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveProfiles(List<Profile> profiles) =>
      _prefs.setString(_kProfiles, jsonEncode(profiles.map((e) => e.toJson()).toList()));

  String? loadActiveProfileId() {
    final id = _prefs.getString(_kActiveProfile);
    return (id == null || id.isEmpty) ? null : id;
  }

  Future<void> saveActiveProfileId(String id) => _prefs.setString(_kActiveProfile, id);

  Future<void> removeProfileData(String profileId) async {
    for (final base in _profileScopedBases) {
      await _prefs.remove(_scoped(base, profileId));
    }
  }

  // --- addons (account-level / shared by profiles) ---
  List<AddonConfig> loadAddons() {
    final raw = _prefs.getString(_kAddons);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.whereType<Map>().map((e) => AddonConfig.fromJson(Map<String, dynamic>.from(e))).where((e) => e.url.isNotEmpty).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAddons(List<AddonConfig> addons) =>
      _prefs.setString(_kAddons, jsonEncode(addons.map((e) => e.toJson()).toList()));

  // --- library (per profile) ---
  List<MediaItem> loadLibrary({String profileId = Profile.defaultId}) {
    final raw = _prefs.getString(_scoped(_kLibrary, profileId));
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.id.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveLibrary(List<MediaItem> items, {String profileId = Profile.defaultId}) =>
      _prefs.setString(_scoped(_kLibrary, profileId), jsonEncode(items.map((e) => e.toJson()).toList()));

  // --- progress (per profile) ---
  Map<String, ProgressEntry> loadProgress({String profileId = Profile.defaultId}) {
    final raw = _prefs.getString(_scoped(_kProgress, profileId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final map = jsonDecode(raw) as Map;
      final result = <String, ProgressEntry>{};
      map.forEach((key, value) {
        if (value is Map) {
          final entry = ProgressEntry.fromJson(Map<String, dynamic>.from(value));
          if (entry.item.id.isNotEmpty) result[key.toString()] = entry;
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveProgress(Map<String, ProgressEntry> entries, {String profileId = Profile.defaultId}) => _prefs.setString(
      _scoped(_kProgress, profileId),
      jsonEncode(entries.map((key, value) => MapEntry(key, value.toJson()))));

  // --- settings (per profile) ---
  AppSettings loadSettings({String profileId = Profile.defaultId}) {
    final raw = _prefs.getString(_scoped(_kSettings, profileId));
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings, {String profileId = Profile.defaultId}) =>
      _prefs.setString(_scoped(_kSettings, profileId), jsonEncode(settings.toJson()));

  /// Device-level interface language, remembered across sign-out so the
  /// sign-in and onboarding screens use the last language picked in a profile.
  String loadUiLanguage() {
    final value = _prefs.getString(_kUiLanguage);
    return const ['system', 'en', 'es'].contains(value) ? value! : 'system';
  }

  Future<void> saveUiLanguage(String id) =>
      _prefs.setString(_kUiLanguage, const ['system', 'en', 'es'].contains(id) ? id : 'system');

  // --- M3U playlists / live TV (account-level) ---
  List<PlaylistConfig> loadPlaylists() {
    final raw = _readSecret(_kPlaylists);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((e) => PlaylistConfig.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.url.isNotEmpty || e.content.trim().isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> savePlaylists(List<PlaylistConfig> playlists) =>
      _writeSecret(_kPlaylists, jsonEncode(playlists.map((e) => e.toJson()).toList()));

  List<String> loadChannelFavorites({String profileId = Profile.defaultId}) =>
      _prefs.getStringList(_scoped(_kChannelFavorites, profileId)) ?? const [];

  Future<void> saveChannelFavorites(List<String> ids, {String profileId = Profile.defaultId}) =>
      _prefs.setStringList(_scoped(_kChannelFavorites, profileId), ids);

  List<XtreamAccount> loadXtreamAccounts() {
    final raw = _readSecret(_kXtreamAccounts);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((e) => XtreamAccount.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.server.isNotEmpty && e.username.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveXtreamAccounts(List<XtreamAccount> accounts) =>
      _writeSecret(_kXtreamAccounts, jsonEncode(accounts.map((e) => e.toJson()).toList()));

  // --- media servers (WebDAV; credentials live in secure storage) ---
  List<MediaServerConfig> loadMediaServers() {
    final raw = _readSecret(_kMediaServers);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((e) => MediaServerConfig.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.id.isNotEmpty && e.url.isNotEmpty && e.username.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveMediaServers(List<MediaServerConfig> servers) =>
      _writeSecret(_kMediaServers, jsonEncode(servers.map((e) => e.toJson()).toList()));

  // --- local media files (device-only; paths are never synced) ---
  /// Last successfully loaded home catalogs (capped), shown instantly on the
  /// next launch while fresh data loads in the background.
  List<CatalogRow> loadCatalogCache() {
    final raw = _prefs.getString(_kCatalogCache);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final rows = <CatalogRow>[];
      for (final r in decoded) {
        if (r is! Map) continue;
        final addonName = (r['addonName'] ?? '').toString();
        final addonUrl = (r['addonUrl'] ?? '').toString();
        final catalogRaw = r['catalog'];
        if (addonUrl.isEmpty || catalogRaw is! Map) continue;
        final itemsRaw = r['items'];
        final items = <MediaItem>[];
        if (itemsRaw is List) {
          for (final it in itemsRaw) {
            if (it is Map) items.add(MediaItem.fromJson(Map<String, dynamic>.from(it)));
          }
        }
        if (items.isEmpty) continue;
        rows.add(CatalogRow(
          addonName: addonName,
          addonUrl: addonUrl,
          catalog: ManifestCatalog.fromJson(Map<String, dynamic>.from(catalogRaw)),
          items: items,
        ));
      }
      return rows;
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCatalogCache(List<CatalogRow> rows) async {
    try {
      const maxRows = 40;
      const maxItems = 40;
      final data = [
        for (final r in rows.where((r) => r.items.isNotEmpty).take(maxRows))
          {
            'addonName': r.addonName,
            'addonUrl': r.addonUrl,
            'catalog': r.catalog.toJson(),
            'items': r.items.take(maxItems).map((i) => i.toJson()).toList(),
          }
      ];
      await _prefs.setString(_kCatalogCache, jsonEncode(data));
    } catch (_) {
      // A missing cache only means the next launch starts from a spinner.
    }
  }

  Future<void> clearCatalogCache() => _prefs.remove(_kCatalogCache);

  List<LocalMediaFile> loadLocalMedia() {
    final raw = _prefs.getString(_kLocalMedia);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((e) => LocalMediaFile.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.id.isNotEmpty && e.path.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveLocalMedia(List<LocalMediaFile> files) =>
      _prefs.setString(_kLocalMedia, jsonEncode(files.map((e) => e.toJson()).toList()));

  // --- per-series intro markers (synced in the cloud snapshot) ---
  Map<String, IntroMarker> loadIntroMarkers() {
    final raw = _prefs.getString(_kIntroMarkers);
    if (raw == null || raw.isEmpty) return {};
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return {};
      final out = <String, IntroMarker>{};
      json.forEach((key, value) {
        if (value is Map) {
          final marker = IntroMarker.fromJson(Map<String, dynamic>.from(value));
          if (key.toString().isNotEmpty && marker.isValid) out[key.toString()] = marker;
        }
      });
      return out;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveIntroMarkers(Map<String, IntroMarker> markers) =>
      _prefs.setString(_kIntroMarkers, jsonEncode(markers.map((key, value) => MapEntry(key, value.toJson()))));

  // --- PIN attempt guard (local only; never synced) ---
  Map<String, dynamic> loadPinGuard() {
    final raw = _prefs.getString(_kPinGuard);
    if (raw == null || raw.isEmpty) return {};
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return {};
      return Map<String, dynamic>.from(json);
    } catch (_) {
      return {};
    }
  }

  Future<void> savePinGuard(Map<String, dynamic> data) => _prefs.setString(_kPinGuard, jsonEncode(data));

  // --- encrypted cloud sync config (local only; never included in synced data) ---
  SyncConfig? loadSyncConfig() {
    final raw = _readSecret(_kSyncConfig);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return null;
      final config = SyncConfig.fromJson(Map<String, dynamic>.from(json));
      if (config.serverUrl.isEmpty || config.keyBase64.isEmpty) return null;
      return config;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSyncConfig(SyncConfig config) => _writeSecret(_kSyncConfig, jsonEncode(config.toJson()));

  Future<void> clearSyncConfig() => _deleteSecret(_kSyncConfig);

  /// True when the user explicitly turned sync off on this device, so signing
  /// in again does not silently turn the automatic sync back on.
  bool get syncOptOut => _prefs.getBool(_kSyncOptOut) ?? false;

  Future<void> setSyncOptOut(bool value) =>
      value ? _prefs.setBool(_kSyncOptOut, true) : _prefs.remove(_kSyncOptOut);

  /// Encrypted last-synced snapshot (AES-GCM ciphertext, keyed by the sync key
  /// stored in OS secure storage). Used as the common ancestor for three-way
  /// merges; safe to keep in preferences because it is ciphertext only.
  String? loadSyncBaseBlob() {
    final raw = _prefs.getString(_kSyncBase);
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  Future<void> saveSyncBaseBlob(String blob) => _prefs.setString(_kSyncBase, blob);

  Future<void> clearSyncBaseBlob() => _prefs.remove(_kSyncBase);

  /// Removes all on-device media/library/settings/profile data (used when
  /// deleting the local account). The account record itself is handled by
  /// AccountStore.
  Future<void> clearUserData() async {
    await _prefs.remove(_kAddons);
    await _prefs.remove(_kOnboarded);
    await _prefs.remove(_kGuest);
    await _deleteSecret(_kPlaylists);
    await _deleteSecret(_kXtreamAccounts);
    await _deleteSecret(_kSyncConfig);
    await _prefs.remove(_kSyncBase);
    await _deleteSecret(_kMediaServers);
    await _prefs.remove(_kPinGuard);
    await _prefs.remove(_kIntroMarkers);
    await _prefs.remove(_kLocalMedia);
    await _prefs.remove(_kCatalogCache);
    await _prefs.remove(_kProfiles);
    await _prefs.remove(_kActiveProfile);
    final stale = <String>[];
    for (final key in _prefs.getKeys()) {
      for (final base in _profileScopedBases) {
        if (key == base || key.startsWith('$base.')) {
          stale.add(key);
          break;
        }
      }
    }
    for (final key in stale) {
      await _prefs.remove(key);
    }
  }
}
