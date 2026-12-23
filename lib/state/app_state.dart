import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/addon_client.dart';
import '../core/m3u.dart';
import '../core/xmltv.dart';
import '../core/xtream_client.dart';
import '../core/stream_ranker.dart';
import '../data/account_store.dart';
import '../data/storage.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  AppState(this._storage, this._accounts);

  final Storage _storage;
  final AccountStore _accounts;
  final AddonClient _client = AddonClient();
  final XtreamClient _xtreamClient = XtreamClient();

  bool ready = false;
  bool onboarded = false;
  bool catalogsLoading = false;

  LocalAccount? account;
  bool get signedIn => account != null;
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

  List<MediaItem> _library = [];
  Map<String, ProgressEntry> _progress = {};
  AppSettings settings = const AppSettings();

  // ---------------------------------------------------------------- lifecycle

  Future<void> init() async {
    account = _accounts.signedInAccount;
    if (account != null) _readLocalUserData();
    ready = true;
    notifyListeners();
    if (account != null) {
      unawaited(refreshSources());
      unawaited(refreshPlaylists());
      unawaited(refreshXtream());
    }
  }

  /// Reads the signed-in user's local data into memory.
  void _readLocalUserData() {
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
    playlists = _storage.loadPlaylists();
    _favoriteChannelIds = [..._storage.loadChannelFavorites()];
    _playlistChannels.clear();
    playlistErrors.clear();
    epg = EpgData.empty;
    epgLoading = false;
    epgError = null;
    xtreamAccounts = _storage.loadXtreamAccounts();
    _xtreamChannels.clear();
    xtreamErrors.clear();
    xtreamLoading = false;
    catalogRows = [];
    manifests.clear();
    addonErrors.clear();
  }

  void _clearInMemoryUserData() {
    onboarded = false;
    addons = [];
    manifests.clear();
    addonErrors.clear();
    catalogRows = [];
    catalogsLoading = false;
    _library = [];
    _progress = {};
    settings = const AppSettings();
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
  }

  // ------------------------------------------------------------------ account

  Future<void> createAccount({
    required String email,
    required String name,
    required String password,
  }) async {
    final created = await _accounts.createAccount(email: email, name: name, password: password);
    account = created;
    _readLocalUserData();
    notifyListeners();
    unawaited(refreshSources());
    unawaited(refreshPlaylists());
    unawaited(refreshXtream());
  }

  Future<void> signIn({required String email, required String password}) async {
    final signed = await _accounts.signIn(email: email, password: password);
    account = signed;
    _readLocalUserData();
    notifyListeners();
    unawaited(refreshSources());
    unawaited(refreshPlaylists());
    unawaited(refreshXtream());
  }

  Future<void> signOut() async {
    await _accounts.signOut();
    account = null;
    _clearInMemoryUserData();
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await _accounts.deleteAccount();
    await _storage.clearUserData();
    account = null;
    _clearInMemoryUserData();
    notifyListeners();
  }

  Future<void> updateDisplayName(String name) async {
    account = await _accounts.updateName(name);
    notifyListeners();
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
    return StreamRanker.applyPreferences(
      StreamRanker.rank(all),
      preferredQuality: settings.preferredQuality,
      allowCam: settings.allowCamSources,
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
    await _storage.saveChannelFavorites(list);
    notifyListeners();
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
        final text = await _client.fetchText(cfg.url);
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
    if (explicitEpg.isNotEmpty) unawaited(refreshEpg());
    return cfg;
  }

  Future<void> removePlaylist(String url) async {
    playlists = playlists.where((p) => p.url != url).toList();
    _playlistChannels.remove(url);
    playlistErrors.remove(url);
    await _storage.savePlaylists(playlists);
    notifyListeners();
    unawaited(refreshEpg());
  }

  Future<void> setPlaylistEnabled(String url, bool enabled) async {
    playlists = playlists.map((p) => p.url == url ? p.copyWith(enabled: enabled) : p).toList();
    await _storage.savePlaylists(playlists);
    notifyListeners();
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
    unawaited(refreshEpg());
    return candidate;
  }

  Future<void> removeXtreamAccount(String key) async {
    xtreamAccounts = xtreamAccounts.where((a) => a.key != key).toList();
    _xtreamChannels.remove(key);
    xtreamErrors.remove(key);
    await _storage.saveXtreamAccounts(xtreamAccounts);
    notifyListeners();
    unawaited(refreshEpg());
  }

  Future<void> setXtreamEnabled(String key, bool enabled) async {
    xtreamAccounts = xtreamAccounts.map((a) => a.key == key ? a.copyWith(enabled: enabled) : a).toList();
    await _storage.saveXtreamAccounts(xtreamAccounts);
    notifyListeners();
    await refreshXtream();
  }

  Future<void> refreshLiveSources() async {
    await Future.wait([refreshPlaylists(), refreshXtream()]);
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
    await _storage.saveSettings(settings);
    notifyListeners();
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
    await _storage.saveSettings(settings);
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

  Future<void> setPreferredQuality(String value) async {
    if (!const ['best', '1080p', '720p'].contains(value)) return;
    settings = settings.copyWith(preferredQuality: value);
    await _storage.saveSettings(settings);
    notifyListeners();
  }

  Future<void> setAllowCamSources(bool value) async {
    settings = settings.copyWith(allowCamSources: value);
    await _storage.saveSettings(settings);
    notifyListeners();
  }

  Future<void> setShowHeroSpotlight(bool value) async {
    settings = settings.copyWith(showHeroSpotlight: value);
    await _storage.saveSettings(settings);
    notifyListeners();
  }

  Future<void> setPosterScale(double value) async {
    settings = settings.copyWith(posterScale: value.clamp(0.8, 1.25));
    await _storage.saveSettings(settings);
    notifyListeners();
  }
}
