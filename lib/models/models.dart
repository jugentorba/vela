import '../core/video_fit.dart';

class ManifestExtra {
  final String name;
  final bool isRequired;

  const ManifestExtra({required this.name, this.isRequired = false});

  factory ManifestExtra.fromJson(dynamic json) {
    if (json is String) return ManifestExtra(name: json);
    if (json is Map) {
      return ManifestExtra(
        name: (json['name'] ?? '').toString(),
        isRequired: json['isRequired'] == true,
      );
    }
    return const ManifestExtra(name: '');
  }

  Map<String, dynamic> toJson() => {'name': name, if (isRequired) 'isRequired': true};
}

class ManifestCatalog {
  final String type;
  final String id;
  final String name;
  final List<ManifestExtra> extra;

  const ManifestCatalog({
    required this.type,
    required this.id,
    required this.name,
    this.extra = const [],
  });

  bool get searchable => extra.any((e) => e.name == 'search');

  factory ManifestCatalog.fromJson(dynamic json) {
    final map = json is Map ? json : const {};
    return ManifestCatalog(
      type: (map['type'] ?? 'movie').toString(),
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      extra: ((map['extra'] as List?) ?? const [])
          .map(ManifestExtra.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type,
        'id': id,
        'name': name,
        'extra': extra.map((e) => e.toJson()).toList(),
      };
}

class ManifestResource {
  final String name;
  final List<String> types;
  final List<String>? idPrefixes;

  const ManifestResource({required this.name, required this.types, this.idPrefixes});
}

class AddonManifest {
  final String id;
  final String name;
  final String version;
  final String description;
  final String? logo;
  final List<String> types;
  final List<String> idPrefixes;
  final List<ManifestResource> resources;
  final List<ManifestCatalog> catalogs;
  final String? background;

  const AddonManifest({
    required this.id,
    required this.name,
    required this.version,
    required this.description,
    this.logo,
    required this.types,
    required this.idPrefixes,
    required this.resources,
    required this.catalogs,
    this.background,
  });

  factory AddonManifest.fromJson(Map<String, dynamic> json) {
    final types = ((json['types'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList();
    final idPrefixes = ((json['idPrefixes'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList();
    final resources = <ManifestResource>[];
    for (final r in (json['resources'] as List?) ?? const []) {
      if (r is String) {
        resources.add(ManifestResource(name: r, types: types));
      } else if (r is Map) {
        final rTypes = ((r['types'] as List?) ?? types).map((e) => e.toString()).toList();
        final prefixes = r['idPrefixes'] as List?;
        resources.add(ManifestResource(
          name: (r['name'] ?? '').toString(),
          types: rTypes,
          idPrefixes: prefixes?.map((e) => e.toString()).toList(),
        ));
      }
    }
    final catalogs = <ManifestCatalog>[];
    for (final c in (json['catalogs'] as List?) ?? const []) {
      catalogs.add(ManifestCatalog.fromJson(c));
    }
    return AddonManifest(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Unnamed addon').toString(),
      version: (json['version'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      logo: json['logo']?.toString(),
      types: types,
      idPrefixes: idPrefixes,
      resources: resources,
      catalogs: catalogs,
      background: json['background']?.toString(),
    );
  }

  ManifestResource? resource(String name) {
    for (final r in resources) {
      if (r.name == name) return r;
    }
    return null;
  }

  bool supports(String resourceName, String type, String id) {
    final r = resource(resourceName);
    if (r == null) return false;
    if (!r.types.contains(type)) return false;
    final prefixes = r.idPrefixes ?? (idPrefixes.isEmpty ? null : idPrefixes);
    if (prefixes != null && prefixes.isNotEmpty) {
      return prefixes.any((p) => id.startsWith(p));
    }
    return true;
  }
}

class AddonConfig {
  final String url;
  final bool enabled;

  const AddonConfig({required this.url, this.enabled = true});

  AddonConfig copyWith({bool? enabled}) => AddonConfig(url: url, enabled: enabled ?? this.enabled);

  Map<String, dynamic> toJson() => {'url': url, 'enabled': enabled};

  factory AddonConfig.fromJson(Map<String, dynamic> json) =>
      AddonConfig(url: (json['url'] ?? '').toString(), enabled: json['enabled'] != false);
}

class MediaItem {
  final String id;
  final String type;
  final String name;
  final String? poster;
  final String? background;
  final String? posterShape;
  final String? releaseInfo;
  final String? description;
  final double? imdbRating;

  const MediaItem({
    required this.id,
    required this.type,
    required this.name,
    this.poster,
    this.background,
    this.posterShape,
    this.releaseInfo,
    this.description,
    this.imdbRating,
  });

  String get key => '$type:$id';

  factory MediaItem.fromJson(Map<String, dynamic> json, {String? fallbackType}) {
    final rating = json['imdbRating'];
    return MediaItem(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? fallbackType ?? 'movie').toString(),
      name: (json['name'] ?? '').toString(),
      poster: json['poster']?.toString(),
      background: json['background']?.toString(),
      posterShape: json['posterShape']?.toString(),
      releaseInfo: json['releaseInfo']?.toString(),
      description: json['description']?.toString(),
      imdbRating: rating is num ? rating.toDouble() : double.tryParse('$rating'),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'name': name,
        'poster': poster,
        'background': background,
        'posterShape': posterShape,
        'releaseInfo': releaseInfo,
        'description': description,
        'imdbRating': imdbRating,
      };

  MediaItem copyWith({
    String? name,
    String? poster,
    String? background,
    String? releaseInfo,
    String? description,
    double? imdbRating,
  }) =>
      MediaItem(
        id: id,
        type: type,
        name: name ?? this.name,
        poster: poster ?? this.poster,
        background: background ?? this.background,
        posterShape: posterShape,
        releaseInfo: releaseInfo ?? this.releaseInfo,
        description: description ?? this.description,
        imdbRating: imdbRating ?? this.imdbRating,
      );
}

class MediaVideo {
  final String id;
  final String title;
  final int? season;
  final int? episode;
  final String? released;
  final String? thumbnail;
  final String? overview;

  const MediaVideo({
    required this.id,
    required this.title,
    this.season,
    this.episode,
    this.released,
    this.thumbnail,
    this.overview,
  });

  factory MediaVideo.fromJson(Map<String, dynamic> json, {required String seriesId, required String seriesName}) {
    final season = json['season'];
    final episode = json['episode'];
    final s = season is num ? season.toInt() : int.tryParse('$season');
    final e = episode is num ? episode.toInt() : int.tryParse('$episode');
    var id = (json['id'] ?? '').toString();
    if (id.isEmpty && s != null && e != null) id = '$seriesId:$s:$e';
    final titleRaw = (json['title'] ?? '').toString();
    final title = titleRaw.isNotEmpty
        ? titleRaw
        : (s != null && e != null ? '$seriesName S${s.toString().padLeft(2, '0')}E${e.toString().padLeft(2, '0')}' : seriesName);
    return MediaVideo(
      id: id,
      title: title,
      season: s,
      episode: e,
      released: json['released']?.toString(),
      thumbnail: json['thumbnail']?.toString(),
      overview: json['overview']?.toString(),
    );
  }
}

class MediaMeta extends MediaItem {
  final String? runtime;
  final List<String> genres;
  final List<String> cast;
  final List<MediaVideo> videos;

  const MediaMeta({
    required super.id,
    required super.type,
    required super.name,
    super.poster,
    super.background,
    super.posterShape,
    super.releaseInfo,
    super.description,
    super.imdbRating,
    this.runtime,
    this.genres = const [],
    this.cast = const [],
    this.videos = const [],
  });

  factory MediaMeta.fromJson(Map<String, dynamic> json, {String? fallbackType}) {
    final base = MediaItem.fromJson(json, fallbackType: fallbackType);
    return MediaMeta(
      id: base.id,
      type: base.type,
      name: base.name,
      poster: base.poster,
      background: base.background,
      posterShape: base.posterShape,
      releaseInfo: base.releaseInfo,
      description: base.description,
      imdbRating: base.imdbRating,
      runtime: json['runtime']?.toString(),
      genres: ((json['genres'] as List?) ?? const []).map((e) => e.toString()).toList(),
      cast: ((json['cast'] as List?) ?? const []).map((e) => e.toString()).toList(),
      videos: ((json['videos'] as List?) ?? const [])
          .whereType<Map>()
          .map((v) => MediaVideo.fromJson(Map<String, dynamic>.from(v), seriesId: base.id, seriesName: base.name))
          .toList(),
    );
  }

  factory MediaMeta.fromItem(MediaItem item) => MediaMeta(
        id: item.id,
        type: item.type,
        name: item.name,
        poster: item.poster,
        background: item.background,
        posterShape: item.posterShape,
        releaseInfo: item.releaseInfo,
        description: item.description,
        imdbRating: item.imdbRating,
      );

  bool get isSeries => type == 'series';
}

class StreamCandidate {
  final String addonName;
  final String addonUrl;
  final String url;
  final String name;
  final String title;
  final String? description;
  final String? fileName;
  final int? resolution;
  final String? qualityTag;
  final String? sourceTier;
  final int? videoSize;
  final double score;
  final bool playable;
  final String? unsupportedReason;
  final Map<String, String> headers;

  /// True when the source looks like a trailer / teaser / sample clip rather
  /// than the full title (always non-playable; never auto-picked).
  final bool isTrailer;

  /// Absolute path of a local device file; when set the player opens the file
  /// directly instead of [url].
  final String? localPath;

  const StreamCandidate({
    required this.addonName,
    required this.addonUrl,
    required this.url,
    this.name = '',
    this.title = '',
    this.description,
    this.fileName,
    this.resolution,
    this.qualityTag,
    this.sourceTier,
    this.videoSize,
    this.score = 0,
    this.playable = true,
    this.unsupportedReason,
    this.headers = const {},
    this.localPath,
    this.isTrailer = false,
  });

  StreamCandidate copyWith({double? score, bool? playable, String? unsupportedReason}) => StreamCandidate(
        addonName: addonName,
        addonUrl: addonUrl,
        url: url,
        name: name,
        title: title,
        description: description,
        fileName: fileName,
        resolution: resolution,
        qualityTag: qualityTag,
        sourceTier: sourceTier,
        videoSize: videoSize,
        score: score ?? this.score,
        playable: playable ?? this.playable,
        unsupportedReason: unsupportedReason ?? this.unsupportedReason,
        headers: headers,
        localPath: localPath,
        isTrailer: isTrailer,
      );

  String get displayTitle {
    if (title.isNotEmpty) return title;
    if (name.isNotEmpty) return name;
    if (description != null && description!.isNotEmpty) return description!;
    return addonName;
  }
}

class SubtitleTrack {
  final String addonName;
  final String addonUrl;
  final String url;
  final String lang;
  final String id;

  const SubtitleTrack({
    required this.addonName,
    required this.addonUrl,
    required this.url,
    required this.lang,
    required this.id,
  });
}

class ProgressEntry {
  final MediaItem item;
  final int positionMs;
  final int durationMs;
  final int updatedAt;

  const ProgressEntry({
    required this.item,
    required this.positionMs,
    required this.durationMs,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'item': item.toJson(),
        'positionMs': positionMs,
        'durationMs': durationMs,
        'updatedAt': updatedAt,
      };

  factory ProgressEntry.fromJson(Map<String, dynamic> json) => ProgressEntry(
        item: MediaItem.fromJson(Map<String, dynamic>.from(json['item'] as Map? ?? const {}), fallbackType: 'movie'),
        positionMs: (json['positionMs'] as num?)?.toInt() ?? 0,
        durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
        updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
      );
}

class CatalogRow {
  final String addonName;
  final String addonUrl;
  final ManifestCatalog catalog;
  final List<MediaItem> items;
  final String? error;

  const CatalogRow({
    required this.addonName,
    required this.addonUrl,
    required this.catalog,
    required this.items,
    this.error,
  });
}

class HomeSectionPref {
  final String id;
  final bool visible;

  const HomeSectionPref({required this.id, this.visible = true});

  HomeSectionPref copyWith({bool? visible}) => HomeSectionPref(id: id, visible: visible ?? this.visible);

  Map<String, dynamic> toJson() => {'id': id, 'visible': visible};

  factory HomeSectionPref.fromJson(Map<String, dynamic> json) =>
      HomeSectionPref(id: (json['id'] ?? '').toString(), visible: json['visible'] != false);
}

/// A Home row (or special section) as it should be shown right now, in order.
class HomeSectionInfo {
  final String id;
  final String title;
  final String subtitle;
  final bool visible;
  final bool isContinue;
  final bool isLibrary;
  final bool isLocal;
  final CatalogRow? catalog;

  const HomeSectionInfo({
    required this.id,
    required this.title,
    required this.subtitle,
    this.visible = true,
    this.isContinue = false,
    this.isLibrary = false,
    this.isLocal = false,
    this.catalog,
  });

  HomeSectionInfo copyWith({bool? visible}) => HomeSectionInfo(
        id: id,
        title: title,
        subtitle: subtitle,
        visible: visible ?? this.visible,
        isContinue: isContinue,
        isLibrary: isLibrary,
        isLocal: isLocal,
        catalog: catalog,
      );
}

/// A viewer profile. Sources (addons/playlists/Xtream) stay shared for the
/// whole account; library, play history, channel favourites and settings are
/// stored per profile.
class Profile {
  final String id;
  final String name;
  final int createdAt;

  /// Salted hash of the optional 4-digit profile PIN. Empty when unlocked.
  final String pinSalt;
  final String pinHash;

  /// PBKDF2 iterations used for [pinHash]; legacy PINs used 10,000, new PINs
  /// 50,000. Stored per profile so old PINs keep verifying after updates.
  final int pinIterations;

  const Profile({
    required this.id,
    required this.name,
    required this.createdAt,
    this.pinSalt = '',
    this.pinHash = '',
    this.pinIterations = 10000,
  });

  static const defaultId = 'main';

  /// True when the profile asks for a PIN before it can be watched.
  bool get hasPin => pinHash.isNotEmpty && pinSalt.isNotEmpty;

  /// Pass empty strings to [pinSalt]/[pinHash] to remove the PIN.
  Profile copyWith({String? name, String? pinSalt, String? pinHash, int? pinIterations}) => Profile(
        id: id,
        name: name ?? this.name,
        createdAt: createdAt,
        pinSalt: pinSalt ?? this.pinSalt,
        pinHash: pinHash ?? this.pinHash,
        pinIterations: pinIterations ?? this.pinIterations,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAt': createdAt,
        if (hasPin) 'pinSalt': pinSalt,
        if (hasPin) 'pinHash': pinHash,
        if (hasPin) 'pinIterations': pinIterations,
      };

  factory Profile.fromJson(Map<String, dynamic> json) {
    final iters = (json['pinIterations'] as num?)?.toInt() ?? 10000;
    return Profile(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString().trim(),
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      pinSalt: (json['pinSalt'] ?? '').toString(),
      pinHash: (json['pinHash'] ?? '').toString(),
      pinIterations: iters >= 1000 ? iters : 10000,
    );
  }
}

/// Audio language preferences offered in Settings (ISO 639-1 codes, plus `any`).
const List<String> kAudioLanguageIds = ['any', 'en', 'es', 'pt', 'fr', 'de', 'it', 'ru', 'hi', 'ar', 'ja', 'ko', 'zh'];

/// Subtitle timing offset (M45): positive values show subtitles later, negative
/// earlier. Stored per profile in [AppSettings.subtitleDelayMs] and synced.
const int kSubtitleDelayMaxMs = 10000;
const int kSubtitleDelayStepMs = 500;

/// Clamps a subtitle delay to ±[kSubtitleDelayMaxMs] and snaps it to
/// [kSubtitleDelayStepMs] steps.
int normalizeSubtitleDelayMs(int ms) {
  final clamped = ms.clamp(-kSubtitleDelayMaxMs, kSubtitleDelayMaxMs);
  return (clamped / kSubtitleDelayStepMs).round() * kSubtitleDelayStepMs;
}

class AppSettings {
  final bool autoPickBestSource;
  final bool fastStart;

  /// 'best', '1080p' or '720p'.
  final String preferredQuality;
  final bool allowCamSources;
  final bool autoplayNext;

  /// Ask for the active profile's PIN again when the app returns from the
  /// background (only matters for PIN-locked profiles).
  final bool relockOnBackground;

  /// Allow fingerprint / Face ID unlock on this profile's PIN gate when the
  /// device has an enrolled biometric. Off by default; the PIN always works.
  final bool biometricUnlock;

  /// Jump straight past a saved series intro automatically instead of only
  /// offering the Skip Intro button.
  final bool autoSkipIntro;
  final String accent;

  /// App appearance: 'dark' (default), 'amoled' (true black) or 'light'.
  final String theme;

  /// Subtitle appearance in the player: size ('small'/'medium'/'large'/'xlarge'),
  /// background pill opacity ('off'/'low'/'medium'/'high') and text colour
  /// ('white'/'yellow'/'green'). See `core/subtitle_style.dart`.
  final String subtitleSize;
  final String subtitleBackground;
  final String subtitleColor;

  /// Subtitle timing offset in milliseconds (0 = as authored, positive =
  /// subtitles appear later). Range ±[kSubtitleDelayMaxMs], 500 ms steps.
  final int subtitleDelayMs;

  /// Interface language: 'system' (default; follows the device), 'en' or 'es'.
  final String language;

  /// Preferred audio/content language for automatic source & audio-track
  /// selection: 'any' (default) or an ISO 639-1 code from [kAudioLanguageIds].
  final String audioLanguage;

  /// Auto-pick tries the lightest playable source first (smaller file / lower
  /// resolution) for faster starts and less data; lists stay quality-ordered.
  final bool preferLighterStreams;

  /// How the player sizes the video picture: 'fit' (default), 'fill',
  /// 'stretch', 'ratio16x9', 'ratio4x3' or 'original' (100%). See [kVideoFitIds].
  final String videoFit;
  final bool showHeroSpotlight;
  final double posterScale;
  final List<HomeSectionPref> homeSections;

  const AppSettings({
    this.autoPickBestSource = true,
    this.fastStart = true,
    this.preferredQuality = 'best',
    this.allowCamSources = false,
    this.autoplayNext = true,
    this.relockOnBackground = true,
    this.biometricUnlock = false,
    this.autoSkipIntro = false,
    this.accent = 'ember',
    this.theme = 'dark',
    this.subtitleSize = 'medium',
    this.subtitleBackground = 'medium',
    this.subtitleColor = 'white',
    this.subtitleDelayMs = 0,
    this.language = 'system',
    this.audioLanguage = 'any',
    this.preferLighterStreams = true,
    this.videoFit = kVideoFitDefault,
    this.showHeroSpotlight = true,
    this.posterScale = 1.0,
    this.homeSections = const [],
  });

  AppSettings copyWith({
    bool? autoPickBestSource,
    bool? fastStart,
    String? preferredQuality,
    bool? allowCamSources,
    bool? autoplayNext,
    bool? relockOnBackground,
    bool? biometricUnlock,
    bool? autoSkipIntro,
    String? accent,
    String? theme,
    String? subtitleSize,
    String? subtitleBackground,
    String? subtitleColor,
    int? subtitleDelayMs,
    String? language,
    String? audioLanguage,
    bool? preferLighterStreams,
    String? videoFit,
    bool? showHeroSpotlight,
    double? posterScale,
    List<HomeSectionPref>? homeSections,
  }) =>
      AppSettings(
        autoPickBestSource: autoPickBestSource ?? this.autoPickBestSource,
        fastStart: fastStart ?? this.fastStart,
        preferredQuality: preferredQuality ?? this.preferredQuality,
        allowCamSources: allowCamSources ?? this.allowCamSources,
        autoplayNext: autoplayNext ?? this.autoplayNext,
        relockOnBackground: relockOnBackground ?? this.relockOnBackground,
        biometricUnlock: biometricUnlock ?? this.biometricUnlock,
        autoSkipIntro: autoSkipIntro ?? this.autoSkipIntro,
        accent: accent ?? this.accent,
        theme: theme ?? this.theme,
        subtitleSize: subtitleSize ?? this.subtitleSize,
        subtitleBackground: subtitleBackground ?? this.subtitleBackground,
        subtitleColor: subtitleColor ?? this.subtitleColor,
        subtitleDelayMs: subtitleDelayMs ?? this.subtitleDelayMs,
        language: language ?? this.language,
        audioLanguage: audioLanguage ?? this.audioLanguage,
        preferLighterStreams: preferLighterStreams ?? this.preferLighterStreams,
        videoFit: videoFit ?? this.videoFit,
        showHeroSpotlight: showHeroSpotlight ?? this.showHeroSpotlight,
        posterScale: posterScale ?? this.posterScale,
        homeSections: homeSections ?? this.homeSections,
      );

  Map<String, dynamic> toJson() => {
        'autoPickBestSource': autoPickBestSource,
        'fastStart': fastStart,
        'preferredQuality': preferredQuality,
        'allowCamSources': allowCamSources,
        'autoplayNext': autoplayNext,
        'relockOnBackground': relockOnBackground,
        'biometricUnlock': biometricUnlock,
        'autoSkipIntro': autoSkipIntro,
        'accent': accent,
        'theme': theme,
        'subtitleSize': subtitleSize,
        'subtitleBackground': subtitleBackground,
        'subtitleColor': subtitleColor,
        'subtitleDelayMs': subtitleDelayMs,
        'language': language,
        'audioLanguage': audioLanguage,
        'preferLighterStreams': preferLighterStreams,
        'videoFit': videoFit,
        'showHeroSpotlight': showHeroSpotlight,
        'posterScale': posterScale,
        'homeSections': homeSections.map((s) => s.toJson()).toList(),
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawSections = json['homeSections'];
    final sections = <HomeSectionPref>[];
    if (rawSections is List) {
      for (final s in rawSections) {
        if (s is Map) {
          final pref = HomeSectionPref.fromJson(Map<String, dynamic>.from(s));
          if (pref.id.isNotEmpty) sections.add(pref);
        }
      }
    }
    final quality = (json['preferredQuality'] ?? 'best').toString();
    final scale = (json['posterScale'] as num?)?.toDouble() ?? 1.0;
    final rawDelay = json['subtitleDelayMs'];
    final delay = rawDelay is num ? normalizeSubtitleDelayMs(rawDelay.round()) : 0;
    return AppSettings(
      autoPickBestSource: json['autoPickBestSource'] != false,
      fastStart: json['fastStart'] != false,
      preferredQuality: const ['best', '1080p', '720p'].contains(quality) ? quality : 'best',
      allowCamSources: json['allowCamSources'] == true,
      autoplayNext: json['autoplayNext'] != false,
      relockOnBackground: json['relockOnBackground'] != false,
      biometricUnlock: json['biometricUnlock'] == true,
      autoSkipIntro: json['autoSkipIntro'] == true,
      accent: const ['ember', 'ocean', 'violet', 'emerald', 'rose', 'amber'].contains(json['accent']?.toString()) ? json['accent'].toString() : 'ember',
      theme: const ['dark', 'amoled', 'light'].contains(json['theme']?.toString()) ? json['theme'].toString() : 'dark',
      subtitleSize: const ['small', 'medium', 'large', 'xlarge'].contains(json['subtitleSize']?.toString()) ? json['subtitleSize'].toString() : 'medium',
      subtitleBackground: const ['off', 'low', 'medium', 'high'].contains(json['subtitleBackground']?.toString()) ? json['subtitleBackground'].toString() : 'medium',
      subtitleColor: const ['white', 'yellow', 'green'].contains(json['subtitleColor']?.toString()) ? json['subtitleColor'].toString() : 'white',
      subtitleDelayMs: delay,
      language: const ['system', 'en', 'es'].contains(json['language']?.toString()) ? json['language'].toString() : 'system',
      audioLanguage: kAudioLanguageIds.contains(json['audioLanguage']?.toString()) ? json['audioLanguage'].toString() : 'any',
      preferLighterStreams: json['preferLighterStreams'] != false,
      videoFit: normalizeVideoFit(json['videoFit']?.toString()),
      showHeroSpotlight: json['showHeroSpotlight'] != false,
      posterScale: scale < 0.7 ? 0.7 : (scale > 1.4 ? 1.4 : scale),
      homeSections: sections,
    );
  }
}

class PlaylistException implements Exception {
  final String message;
  const PlaylistException(this.message);
  @override
  String toString() => message;
}

class PlaylistConfig {
  final String url;
  final String name;
  final bool enabled;
  final String epgUrl;

  /// Local playlist text for imported M3U files / pasted playlists (empty for
  /// link-based playlists). When non-empty the app parses this instead of
  /// fetching [url]; [url] then acts as a stable synthetic key (`local:...`).
  final String content;

  const PlaylistConfig({
    required this.url,
    required this.name,
    this.enabled = true,
    this.epgUrl = '',
    this.content = '',
  });

  bool get isLocal => content.trim().isNotEmpty;

  PlaylistConfig copyWith({String? name, bool? enabled, String? epgUrl, String? content}) => PlaylistConfig(
        url: url,
        name: name ?? this.name,
        enabled: enabled ?? this.enabled,
        epgUrl: epgUrl ?? this.epgUrl,
        content: content ?? this.content,
      );

  Map<String, dynamic> toJson() => {
        'url': url,
        'name': name,
        'enabled': enabled,
        'epgUrl': epgUrl,
        if (content.isNotEmpty) 'content': content,
      };

  factory PlaylistConfig.fromJson(Map<String, dynamic> json) => PlaylistConfig(
        url: (json['url'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        enabled: json['enabled'] != false,
        epgUrl: (json['epgUrl'] ?? '').toString(),
        content: (json['content'] ?? '').toString(),
      );
}

class XtreamAccount {
  final String server;
  final String username;
  final String password;
  final String name;
  final bool enabled;

  const XtreamAccount({
    required this.server,
    required this.username,
    required this.password,
    this.name = '',
    this.enabled = true,
  });

  String get key => '$server|$username';

  String get host {
    final uri = Uri.tryParse(server);
    return uri == null ? server : '${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
  }

  String get displayName => name.trim().isNotEmpty ? name.trim() : '$username@$host';

  XtreamAccount copyWith({String? name, bool? enabled}) => XtreamAccount(
        server: server,
        username: username,
        password: password,
        name: name ?? this.name,
        enabled: enabled ?? this.enabled,
      );

  Map<String, dynamic> toJson() => {
        'server': server,
        'username': username,
        'password': password,
        'name': name,
        'enabled': enabled,
      };

  factory XtreamAccount.fromJson(Map<String, dynamic> json) => XtreamAccount(
        server: (json['server'] ?? '').toString(),
        username: (json['username'] ?? '').toString(),
        password: (json['password'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        enabled: json['enabled'] != false,
      );
}

/// A user-provided media server (currently WebDAV). Credentials are stored in
/// OS secure storage and inside the encrypted sync snapshot.
class MediaServerConfig {
  final String id;
  final String kind; // 'webdav'
  final String name;
  final String url;
  final String username;
  final String password;
  final bool enabled;

  const MediaServerConfig({
    required this.id,
    this.kind = 'webdav',
    required this.name,
    required this.url,
    required this.username,
    required this.password,
    this.enabled = true,
  });

  String get key => '$kind|$url|$username';

  String get host {
    final uri = Uri.tryParse(url);
    return uri == null ? url : '${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
  }

  String get displayName => name.trim().isNotEmpty ? name.trim() : '$username@$host';

  MediaServerConfig copyWith({String? name, bool? enabled}) => MediaServerConfig(
        id: id,
        kind: kind,
        name: name ?? this.name,
        url: url,
        username: username,
        password: password,
        enabled: enabled ?? this.enabled,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'name': name,
        'url': url,
        'username': username,
        'password': password,
        'enabled': enabled,
      };

  factory MediaServerConfig.fromJson(Map<String, dynamic> json) => MediaServerConfig(
        id: (json['id'] ?? '').toString(),
        kind: (json['kind'] ?? 'webdav').toString(),
        name: (json['name'] ?? '').toString(),
        url: (json['url'] ?? '').toString(),
        username: (json['username'] ?? '').toString(),
        password: (json['password'] ?? '').toString(),
        enabled: json['enabled'] != false,
      );
}

class XtreamCategory {
  final String id;
  final String name;
  const XtreamCategory({required this.id, required this.name});
}

/// One Xtream VOD (movie) entry.
class XtreamVodItem {
  final String streamId;
  final String name;
  final String? icon;
  final String categoryId;
  final String rating;
  final String containerExtension;

  const XtreamVodItem({
    required this.streamId,
    required this.name,
    this.icon,
    this.categoryId = '',
    this.rating = '',
    this.containerExtension = 'mp4',
  });
}

/// One Xtream series entry (episodes are fetched separately).
class XtreamSeriesItem {
  final String seriesId;
  final String name;
  final String? cover;
  final String categoryId;
  final String rating;
  final String plot;

  const XtreamSeriesItem({
    required this.seriesId,
    required this.name,
    this.cover,
    this.categoryId = '',
    this.rating = '',
    this.plot = '',
  });
}

/// One Xtream series episode.
class XtreamEpisode {
  final String id;
  final int season;
  final int episodeNum;
  final String title;
  final String containerExtension;
  final String rating;

  const XtreamEpisode({
    required this.id,
    required this.season,
    required this.episodeNum,
    required this.title,
    this.containerExtension = 'mp4',
    this.rating = '',
  });

  String get code => 'S${season.toString().padLeft(2, '0')}E${episodeNum.toString().padLeft(2, '0')}';
}

class IptvChannel {
  final String id;
  final String name;
  final String url;
  final String? logo;
  final String group;
  final String? tvgId;
  final Map<String, String> headers;
  final String? playlistName;
  final String? playlistUrl;

  const IptvChannel({
    required this.id,
    required this.name,
    required this.url,
    this.logo,
    this.group = 'Uncategorised',
    this.tvgId,
    this.headers = const {},
    this.playlistName,
    this.playlistUrl,
  });

  IptvChannel withPlaylist({required String playlistName, required String playlistUrl}) => IptvChannel(
        id: id,
        name: name,
        url: url,
        logo: logo,
        group: group,
        tvgId: tvgId,
        headers: headers,
        playlistName: playlistName,
        playlistUrl: playlistUrl,
      );
}

class SyncConfig {
  final String serverUrl;
  final String keyBase64;
  final int lastRevision;
  final int lastSyncedAt;
  final String lastSyncedHash;
  final bool enabled;

  /// KDF version used for [keyBase64] (1 = legacy 60k PBKDF2, 2 = 210k).
  final int kdfVersion;

  const SyncConfig({
    required this.serverUrl,
    required this.keyBase64,
    this.lastRevision = 0,
    this.lastSyncedAt = 0,
    this.lastSyncedHash = '',
    this.enabled = true,
    this.kdfVersion = 1,
  });

  SyncConfig copyWith({
    String? serverUrl,
    String? keyBase64,
    int? lastRevision,
    int? lastSyncedAt,
    String? lastSyncedHash,
    bool? enabled,
    int? kdfVersion,
  }) =>
      SyncConfig(
        serverUrl: serverUrl ?? this.serverUrl,
        keyBase64: keyBase64 ?? this.keyBase64,
        lastRevision: lastRevision ?? this.lastRevision,
        lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
        lastSyncedHash: lastSyncedHash ?? this.lastSyncedHash,
        enabled: enabled ?? this.enabled,
        kdfVersion: kdfVersion ?? this.kdfVersion,
      );

  Map<String, dynamic> toJson() => {
        'serverUrl': serverUrl,
        'keyBase64': keyBase64,
        'lastRevision': lastRevision,
        'lastSyncedAt': lastSyncedAt,
        'lastSyncedHash': lastSyncedHash,
        'enabled': enabled,
        'kdfVersion': kdfVersion,
      };

  factory SyncConfig.fromJson(Map<String, dynamic> json) => SyncConfig(
        serverUrl: (json['serverUrl'] ?? '').toString(),
        keyBase64: (json['keyBase64'] ?? '').toString(),
        lastRevision: (json['lastRevision'] as num?)?.toInt() ?? 0,
        lastSyncedAt: (json['lastSyncedAt'] as num?)?.toInt() ?? 0,
        lastSyncedHash: (json['lastSyncedHash'] ?? '').toString(),
        enabled: json['enabled'] != false,
        kdfVersion: (json['kdfVersion'] as num?)?.toInt() ?? 1,
      );
}

/// One of the user's own video files copied into app-private storage on this
/// device. Never uploaded or synced (paths are device-local).
/// State of an offline download started from a direct video file link (M46).
enum DownloadStatus { downloading, done, failed, canceled }

/// One offline download task. Completed downloads also exist as a
/// [LocalMediaFile] in the device-local library; tasks are session-only.
class DownloadTask {
  final String id;
  final String url;
  final String name;
  final DownloadStatus status;
  final int receivedBytes;

  /// Content-Length reported by the server, or 0 when unknown.
  final int totalBytes;
  final String? error;

  /// [LocalMediaFile.id] once the download finished.
  final String? mediaId;

  const DownloadTask({
    required this.id,
    required this.url,
    required this.name,
    required this.status,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.error,
    this.mediaId,
  });

  bool get isActive => status == DownloadStatus.downloading;

  /// 0..1 when the server reported a size, otherwise null (indeterminate).
  double? get progress => totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0).toDouble() : null;

  DownloadTask copyWith({
    String? name,
    DownloadStatus? status,
    int? receivedBytes,
    int? totalBytes,
    String? error,
    String? mediaId,
  }) =>
      DownloadTask(
        id: id,
        url: url,
        name: name ?? this.name,
        status: status ?? this.status,
        receivedBytes: receivedBytes ?? this.receivedBytes,
        totalBytes: totalBytes ?? this.totalBytes,
        error: error ?? this.error,
        mediaId: mediaId ?? this.mediaId,
      );
}

class LocalMediaFile {
  final String id;
  final String name;
  final String path;
  final int sizeBytes;
  final int addedAt;

  const LocalMediaFile({
    required this.id,
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.addedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'path': path,
        'sizeBytes': sizeBytes,
        'addedAt': addedAt,
      };

  factory LocalMediaFile.fromJson(Map<String, dynamic> json) => LocalMediaFile(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        path: (json['path'] ?? '').toString(),
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        addedAt: (json['addedAt'] as num?)?.toInt() ?? 0,
      );
}

/// A per-series intro range in milliseconds from the start of an episode.
class IntroMarker {
  final int startMs;
  final int endMs;

  const IntroMarker({required this.startMs, required this.endMs});

  bool get isValid => startMs >= 0 && endMs > startMs;

  Map<String, dynamic> toJson() => {'startMs': startMs, 'endMs': endMs};

  factory IntroMarker.fromJson(Map<String, dynamic> json) => IntroMarker(
        startMs: (json['startMs'] as num?)?.toInt() ?? 0,
        endMs: (json['endMs'] as num?)?.toInt() ?? 0,
      );
}

class PlaybackTarget {
  final String streamId;
  final String displayTitle;
  final MediaItem item;

  /// Ready-made stream candidate for live TV channel zapping (null for
  /// addon series episodes, which resolve sources through AppState).
  final List<StreamCandidate>? preCandidates;
  final bool isLive;

  const PlaybackTarget({
    required this.streamId,
    required this.displayTitle,
    required this.item,
    this.preCandidates,
    this.isLive = false,
  });
}

class AddonException implements Exception {
  final String message;

  /// HTTP status code when the addon server answered with an error (404, 429,
  /// 5xx, …), null for timeouts/connection/format errors.
  final int? statusCode;

  const AddonException(this.message, {this.statusCode});

  @override
  String toString() => message;
}
