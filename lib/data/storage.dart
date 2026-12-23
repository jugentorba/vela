import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Local-first persistence. Nothing here leaves the device.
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

  final SharedPreferences _prefs;

  Storage(this._prefs);

  static Future<Storage> open() async => Storage(await SharedPreferences.getInstance());

  // --- onboarding ---
  bool get onboarded => _prefs.getBool(_kOnboarded) ?? false;
  Future<void> setOnboarded(bool value) => _prefs.setBool(_kOnboarded, value);

  // --- addons ---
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

  // --- library ---
  List<MediaItem> loadLibrary() {
    final raw = _prefs.getString(_kLibrary);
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

  Future<void> saveLibrary(List<MediaItem> items) =>
      _prefs.setString(_kLibrary, jsonEncode(items.map((e) => e.toJson()).toList()));

  // --- progress ---
  Map<String, ProgressEntry> loadProgress() {
    final raw = _prefs.getString(_kProgress);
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

  Future<void> saveProgress(Map<String, ProgressEntry> entries) => _prefs.setString(
      _kProgress, jsonEncode(entries.map((key, value) => MapEntry(key, value.toJson()))));

  // --- settings ---
  AppSettings loadSettings() {
    final raw = _prefs.getString(_kSettings);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) =>
      _prefs.setString(_kSettings, jsonEncode(settings.toJson()));

  // --- M3U playlists / live TV ---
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

  List<String> loadChannelFavorites() => _prefs.getStringList(_kChannelFavorites) ?? const [];

  Future<void> saveChannelFavorites(List<String> ids) => _prefs.setStringList(_kChannelFavorites, ids);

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

  /// Removes all on-device media/library/settings data (used when deleting the
  /// local account). The account record itself is handled by AccountStore.
  Future<void> clearUserData() async {
    await _prefs.remove(_kAddons);
    await _prefs.remove(_kLibrary);
    await _prefs.remove(_kProgress);
    await _prefs.remove(_kSettings);
    await _prefs.remove(_kOnboarded);
    await _prefs.remove(_kPlaylists);
    await _prefs.remove(_kChannelFavorites);
    await _prefs.remove(_kXtreamAccounts);
    await _prefs.remove(_kSyncConfig);
  }
}
