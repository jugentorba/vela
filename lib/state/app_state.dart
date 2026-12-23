import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/addon_client.dart';
import '../core/stream_ranker.dart';
import '../data/storage.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  AppState(this._storage);

  final Storage _storage;
  final AddonClient _client = AddonClient();

  bool ready = false;
  bool onboarded = false;
  bool catalogsLoading = false;

  List<AddonConfig> addons = [];
  final Map<String, AddonManifest> manifests = {};
  final Map<String, String> addonErrors = {};
  List<CatalogRow> catalogRows = [];

  List<MediaItem> _library = [];
  Map<String, ProgressEntry> _progress = {};
  AppSettings settings = const AppSettings();

  // ---------------------------------------------------------------- lifecycle

  Future<void> init() async {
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
    _library = _storage.loadLibrary();
    _progress = _storage.loadProgress();
    settings = _storage.loadSettings();
    ready = true;
    notifyListeners();
    unawaited(refreshSources());
  }

  Future<void> completeOnboarding() async {
    onboarded = true;
    await _storage.setOnboarded(true);
    notifyListeners();
  }

  // ------------------------------------------------------------------ sources

  Future<void> refreshSources() async {
    catalogsLoading = true;
    notifyListeners();

    addonErrors.clear();
    if (manifests.isNotEmpty) manifests.clear();

    final enabled = addons.where((a) => a.enabled).toList();
    final loaded = <String, AddonManifest>{};

    await Future.wait(enabled.map((cfg) async {
      try {
        loaded[cfg.url] = await _client.fetchManifest(cfg.url);
      } catch (e) {
        addonErrors[cfg.url] = e is AddonException ? e.message : 'Could not load this addon.';
      }
    }));
    manifests.addAll(loaded);

    await _reloadCatalogs(notifyStart: false);
  }

  bool _supportsCatalog(AddonManifest manifest, String type) {
    final r = manifest.resource('catalog');
    return r != null && r.types.contains(type);
  }

  Future<void> _reloadCatalogs({bool notifyStart = true}) async {
    if (notifyStart) {
      catalogsLoading = true;
      notifyListeners();
    }
    final rows = <CatalogRow>[];
    final jobs = <Future<void>>[];

    for (final cfg in addons.where((a) => a.enabled)) {
      final manifest = manifests[cfg.url];
      if (manifest == null) continue;
      for (final catalog in manifest.catalogs) {
        if (!_supportsCatalog(manifest, catalog.type)) continue;
        jobs.add(() async {
          try {
            final items = await _client.fetchCatalog(cfg.url, catalog);
            if (items.isNotEmpty) {
              rows.add(CatalogRow(
                addonName: manifest.name,
                addonUrl: cfg.url,
                catalog: catalog,
                items: items,
              ));
            }
          } catch (e) {
            // A single failing catalog should never break the rest of the home screen.
          }
        }());
      }
    }

    await Future.wait(jobs);
    // Keep rows in the user's addon order and each manifest's catalog order,
    // regardless of which HTTP response happened to finish first.
    rows.sort((a, b) {
      final ai = addons.indexWhere((cfg) => cfg.url == a.addonUrl);
      final bi = addons.indexWhere((cfg) => cfg.url == b.addonUrl);
      if (ai != bi) return ai.compareTo(bi);
      final ac = manifests[a.addonUrl]?.catalogs.indexWhere((c) => c.id == a.catalog.id && c.type == a.catalog.type) ?? 0;
      final bc = manifests[b.addonUrl]?.catalogs.indexWhere((c) => c.id == b.catalog.id && c.type == b.catalog.type) ?? 0;
      return ac.compareTo(bc);
    });
    catalogRows = rows;
    catalogsLoading = false;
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
    await _reloadCatalogs();
    return install.manifest;
  }

  Future<void> removeAddon(String url) async {
    addons = addons.where((a) => a.url != url).toList();
    manifests.remove(url);
    addonErrors.remove(url);
    await _storage.saveAddons(addons);
    notifyListeners();
    await _reloadCatalogs();
  }

  Future<void> setAddonEnabled(String url, bool enabled) async {
    addons = addons.map((a) => a.url == url ? a.copyWith(enabled: enabled) : a).toList();
    await _storage.saveAddons(addons);
    notifyListeners();
    await refreshSources();
  }

  // ------------------------------------------------------------------- search

  Future<List<MediaItem>> search(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];

    final results = <String, MediaItem>{};

    // Instant local matches from catalogs the user already added.
    for (final row in catalogRows) {
      for (final item in row.items) {
        if (item.name.toLowerCase().contains(q)) {
          results.putIfAbsent(item.key, () => item);
        }
      }
    }
    for (final item in _library) {
      if (item.name.toLowerCase().contains(q)) {
        results.putIfAbsent(item.key, () => item);
      }
    }

    // Server-side search on catalogs that declare the "search" extra.
    final jobs = <Future<void>>[];
    for (final cfg in addons.where((a) => a.enabled)) {
      final manifest = manifests[cfg.url];
      if (manifest == null) continue;
      for (final catalog in manifest.catalogs) {
        if (!catalog.searchable) continue;
        if (!_supportsCatalog(manifest, catalog.type)) continue;
        jobs.add(() async {
          try {
            final items = await _client.fetchCatalog(cfg.url, catalog, extra: {'search': query.trim()});
            for (final item in items) {
              results.putIfAbsent(item.key, () => item);
            }
          } catch (_) {
            // Ignore this catalog's search failure.
          }
        }());
      }
    }
    await Future.wait(jobs);

    final list = results.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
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

  Future<List<StreamCandidate>> fetchStreams(String type, String id) async {
    final targets = addons
        .where((a) => a.enabled && (manifests[a.url]?.supports('stream', type, id) ?? false))
        .toList();
    final all = <StreamCandidate>[];
    await Future.wait(targets.map((cfg) async {
      try {
        final manifest = manifests[cfg.url]!;
        final list = await _client.fetchStreams(cfg.url, manifest.name, type, id);
        all.addAll(list);
      } catch (_) {
        // One addon failing must not block the others.
      }
    }));
    return StreamRanker.rank(all);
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
    await _storage.saveLibrary(_library);
    notifyListeners();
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
    await _storage.saveProgress(_progress);
    notifyListeners();
  }

  Future<void> clearProgress(String key) async {
    _progress.remove(key);
    await _storage.saveProgress(_progress);
    notifyListeners();
  }

  Future<void> clearHistory() async {
    _progress.clear();
    await _storage.saveProgress(_progress);
    notifyListeners();
  }

  // ----------------------------------------------------------------- settings

  Future<void> setAutoPick(bool value) async {
    settings = settings.copyWith(autoPickBestSource: value);
    await _storage.saveSettings(settings);
    notifyListeners();
  }

  Future<void> setFastStart(bool value) async {
    settings = settings.copyWith(fastStart: value);
    await _storage.saveSettings(settings);
    notifyListeners();
  }
}
