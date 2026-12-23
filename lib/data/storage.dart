import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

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
  static const _kPlaylists = 'vela.playlists.v1';
  static const _kChannelFavorites = 'vela.iptv.favorites.v1';
  static const _kXtreamAccounts = 'vela.xtream.v1';
  static const _kSyncConfig = 'vela.sync.v1';
  static const _kPinGuard = 'vela.pin.guard.v1';
  static const _kProfiles = 'vela.profiles.v1';
  static const _kActiveProfile = 'vela.profile.active.v1';

  static const _profileScopedBases = [_kLibrary, _kProgress, _kSettings, _kChannelFavorites];

  final SharedPreferences _prefs;

  Storage(this._prefs);

  static Future<Storage> open() async => Storage(await SharedPreferences.getInstance());

  static String _scoped(String base, String profileId) =>
      profileId == Profile.defaultId || profileId.isEmpty ? base : '$base.$profileId';

  // --- onboarding (account-level) ---
  bool get onboarded => _prefs.getBool(_kOnboarded) ?? false;
  Future<void> setOnboarded(bool value) => _prefs.setBool(_kOnboarded, value);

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

  // --- M3U playlists / live TV (account-level) ---
  List<PlaylistConfig> loadPlaylists() {
    final raw = _prefs.getString(_kPlaylists);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((e) => PlaylistConfig.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.url.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> savePlaylists(List<PlaylistConfig> playlists) =>
      _prefs.setString(_kPlaylists, jsonEncode(playlists.map((e) => e.toJson()).toList()));

  List<String> loadChannelFavorites({String profileId = Profile.defaultId}) =>
      _prefs.getStringList(_scoped(_kChannelFavorites, profileId)) ?? const [];

  Future<void> saveChannelFavorites(List<String> ids, {String profileId = Profile.defaultId}) =>
      _prefs.setStringList(_scoped(_kChannelFavorites, profileId), ids);

  List<XtreamAccount> loadXtreamAccounts() {
    final raw = _prefs.getString(_kXtreamAccounts);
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
      _prefs.setString(_kXtreamAccounts, jsonEncode(accounts.map((e) => e.toJson()).toList()));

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
    final raw = _prefs.getString(_kSyncConfig);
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

  Future<void> saveSyncConfig(SyncConfig config) => _prefs.setString(_kSyncConfig, jsonEncode(config.toJson()));

  Future<void> clearSyncConfig() => _prefs.remove(_kSyncConfig);

  /// Removes all on-device media/library/settings/profile data (used when
  /// deleting the local account). The account record itself is handled by
  /// AccountStore.
  Future<void> clearUserData() async {
    await _prefs.remove(_kAddons);
    await _prefs.remove(_kOnboarded);
    await _prefs.remove(_kPlaylists);
    await _prefs.remove(_kXtreamAccounts);
    await _prefs.remove(_kSyncConfig);
    await _prefs.remove(_kPinGuard);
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
