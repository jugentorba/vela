import '../models/models.dart';
import 'language_hints.dart';
import 'search_rank.dart' show foldSearchText;

class StreamRanker {
  static final RegExp _trailerPattern = RegExp(
    r'\btrailers?\b|\bteasers?\b|\bsamples?\b|\bpromos?\b|\bfirst look\b|\bsneak peek\b',
  );

  /// True when [rawText] describes a trailer, teaser, sample or promo clip
  /// rather than a full movie/episode. Case- and accent-insensitive
  /// (“Tráiler” counts); “Trailer Park …” titles are not flagged.
  static bool looksLikeTrailerOrSample(String rawText) {
    if (rawText.trim().isEmpty) return false;
    final folded = foldSearchText(rawText).replaceAll('trailer park', ' ');
    return _trailerPattern.hasMatch(folded);
  }

  /// Words from a URL (path + query) with separators turned into spaces, so
  /// `/media/official_trailer-1080p.mp4?token=x` → `media official trailer 1080p mp4 token x`.
  static String _urlWords(String url) {
    final uri = Uri.tryParse(url);
    final raw = uri == null ? url : '${uri.path} ${uri.query}';
    return raw.replaceAll(RegExp(r'[_\-./?&=+%]+'), ' ');
  }

  static StreamCandidate fromJson(
    Map<String, dynamic> json, {
    required String addonName,
    required String addonUrl,
  }) {
    final name = (json['name'] ?? '').toString();
    final title = (json['title'] ?? '').toString();
    final description = json['description']?.toString();
    final url = (json['url'] ?? '').toString();

    final behaviorHints = json['behaviorHints'] is Map ? Map<String, dynamic>.from(json['behaviorHints'] as Map) : <String, dynamic>{};
    final fileName = behaviorHints['filename']?.toString();
    final bingeGroup = behaviorHints['bingeGroup']?.toString();
    final videoSize = _toInt(behaviorHints['videoSize']) ?? _toInt(json['videoSize']);

    final text = [name, title, description ?? '', fileName ?? '', bingeGroup ?? ''].join(' ').toLowerCase();

    final resolution = _detectResolution(text);
    final tier = _detectTier(text);
    final qualityTag = resolution == null ? null : (resolution >= 2160 ? '4K' : '${resolution}p');

    final headers = <String, String>{};
    final proxyHeaders = behaviorHints['proxyHeaders'];
    if (proxyHeaders is Map && proxyHeaders['request'] is Map) {
      (proxyHeaders['request'] as Map).forEach((k, v) => headers[k.toString()] = v.toString());
    }
    if (json['headers'] is Map) {
      (json['headers'] as Map).forEach((k, v) => headers[k.toString()] = v.toString());
    }

    // Only plain direct HTTP(S) links are playable in Vela.
    if (url.isEmpty) {
      final hasHash = json['infoHash'] != null;
      final hasYt = json['ytId'] != null;
      final reason = hasHash
          ? 'Torrent / P2P streams are not supported'
          : hasYt
              ? 'YouTube streams are not supported here'
              : 'This source did not provide a playable link';
      return StreamCandidate(
        addonName: addonName,
        addonUrl: addonUrl,
        url: '',
        name: name,
        title: title,
        description: description,
        fileName: fileName,
        resolution: resolution,
        qualityTag: qualityTag,
        sourceTier: tier.label,
        videoSize: videoSize,
        playable: false,
        unsupportedReason: reason,
        headers: headers,
      );
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      return StreamCandidate(
        addonName: addonName,
        addonUrl: addonUrl,
        url: '',
        name: name,
        title: title,
        description: description,
        fileName: fileName,
        resolution: resolution,
        qualityTag: qualityTag,
        sourceTier: tier.label,
        videoSize: videoSize,
        playable: false,
        unsupportedReason: 'Only http and https links can be played',
        headers: headers,
      );
    }

    // Trailers, teasers, samples and promo clips are never the movie: mark the
    // source as non-playable so auto-pick skips it and the Sources sheet lists
    // it as “Trailer or sample clip — not the full title”.
    final trailerLike = looksLikeTrailerOrSample(text) || looksLikeTrailerOrSample(_urlWords(url));
    final score = _score(text: text, resolution: resolution, tier: tier, videoSize: videoSize);
    return StreamCandidate(
      addonName: addonName,
      addonUrl: addonUrl,
      url: url,
      name: name,
      title: title,
      description: description,
      fileName: fileName,
      resolution: resolution,
      qualityTag: qualityTag,
      sourceTier: tier.label,
      videoSize: videoSize,
      score: trailerLike ? 0 : score,
      playable: !trailerLike,
      unsupportedReason: trailerLike ? 'Trailer or sample clip — not the full title' : null,
      headers: headers,
      isTrailer: trailerLike,
    );
  }

  static List<StreamCandidate> rank(List<StreamCandidate> candidates) {
    final playable = candidates.where((c) => c.playable).toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    final unsupported = candidates.where((c) => !c.playable).toList();
    return [...playable, ...unsupported];
  }

  /// Applies the user's playback preferences to a ranked list:
  /// - CAM/TS rips are moved to unsupported unless the user allows them.
  /// - Sources above the preferred quality cap get a large score penalty so
  ///   the auto-picker prefers the best source at or below the cap (but higher
  ///   quality stays selectable manually in the Sources sheet).
  static List<StreamCandidate> applyPreferences(
    List<StreamCandidate> ranked, {
    required String preferredQuality,
    required bool allowCam,
    String preferredAudioLanguage = 'any',
  }) {
    final cap = switch (preferredQuality) {
      '1080p' => 1080,
      '720p' => 720,
      _ => null,
    };
    final adjusted = ranked.map((c) {
      if (!c.playable) return c;
      if (!allowCam && c.sourceTier == 'CAM') {
        return c.copyWith(
          playable: false,
          unsupportedReason: 'CAM/TS rips are hidden by your quality filter',
        );
      }
      var score = c.score;
      if (cap != null && c.resolution != null && c.resolution! > cap) {
        score -= 1000;
      }
      // Sources advertising the preferred audio language (or multi/dual audio)
      // rank above otherwise-equivalent sources. The quality cap still wins.
      if (preferredAudioLanguage != 'any' && candidateMatchesAudioLanguage(c, preferredAudioLanguage)) {
        score += 400;
      }
      return score == c.score ? c : c.copyWith(score: score);
    }).toList();
    return rank(adjusted);
  }

  /// Order in which the auto-picker should try playable candidates.
  ///
  /// * When [preferLighter] is true the lightest link is tried first (known
  ///   file size, else a resolution-based estimate, else last) so playback
  ///   starts faster and uses less data.
  /// * Sources hinting the [preferredAudioLanguage] (or multi/dual audio) are
  ///   tried before the rest.
  /// * Ties keep the quality-ranked order from [rank].
  ///
  /// The source list shown to the user keeps the quality order from [rank].
  static List<StreamCandidate> autoPickOrder(
    List<StreamCandidate> ranked, {
    bool preferLighter = true,
    String preferredAudioLanguage = 'any',
  }) {
    final playable = ranked.where((c) => c.playable).toList();
    final indexed = playable.asMap().entries.toList();
    indexed.sort((a, b) {
      final aLang = preferredAudioLanguage == 'any' || candidateMatchesAudioLanguage(a.value, preferredAudioLanguage) ? 0 : 1;
      final bLang = preferredAudioLanguage == 'any' || candidateMatchesAudioLanguage(b.value, preferredAudioLanguage) ? 0 : 1;
      if (aLang != bLang) return aLang.compareTo(bLang);
      if (preferLighter) {
        final w = _estimatedWeight(a.value).compareTo(_estimatedWeight(b.value));
        if (w != 0) return w;
      }
      return a.key.compareTo(b.key);
    });
    return indexed.map((e) => e.value).toList();
  }

  static int _estimatedWeight(StreamCandidate c) {
    if (c.videoSize != null && c.videoSize! > 0) return c.videoSize!;
    if (c.resolution != null && c.resolution! > 0) return c.resolution! * 1024 * 1024;
    return 1 << 42;
  }

  static double _score({
    required String text,
    required int? resolution,
    required _Tier tier,
    required int? videoSize,
  }) {
    double score = tier.base;
    if (resolution != null) score += resolution * 0.1;

    // Codec / HDR friendliness (widely playable first).
    if (text.contains('av1')) {
      score -= 20;
    } else if (text.contains('x264') || text.contains('h264') || text.contains('h.264') || text.contains('avc')) {
      score += 15;
    } else if (text.contains('hevc') || text.contains('h265') || text.contains('h.265') || text.contains('x265')) {
      score += 0;
    }
    if (text.contains('dolby vision') || text.contains('dovi') || RegExp(r'\bdv\b').hasMatch(text) || text.contains('hdr10') || text.contains('hdr')) {
      score -= 10;
    }

    // Suspicious file sizes: a "4K" release smaller than 20 MB is almost certainly a sample/wrong label.
    if (videoSize != null && resolution != null && resolution >= 1080 && videoSize < 20 * 1024 * 1024) {
      score -= 150;
    }
    if (text.contains('sample') || text.contains('trailer')) {
      score -= 220;
    }
    return score;
  }

  static int? _detectResolution(String text) {
    if (RegExp(r'2160p|4k|uhd').hasMatch(text)) return 2160;
    if (RegExp(r'1440p|2k').hasMatch(text)) return 1440;
    if (RegExp(r'1080p|fullhd|fhd').hasMatch(text)) return 1080;
    if (RegExp(r'720p').hasMatch(text)) return 720;
    if (RegExp(r'576p').hasMatch(text)) return 576;
    if (RegExp(r'480p').hasMatch(text)) return 480;
    if (RegExp(r'360p').hasMatch(text)) return 360;
    return null;
  }

  static _Tier _detectTier(String text) {
    if (RegExp(r'\b(cam|hdcam|camrip|hdts|telesync|telecine|screener|ts)\b').hasMatch(text)) {
      return _Tier.cam;
    }
    if (text.contains('remux')) return _Tier.remux;
    if (RegExp(r'bluray|blu-ray|bdrip|brrip').hasMatch(text)) return _Tier.bluray;
    if (RegExp(r'web-dl|webdl').hasMatch(text)) return _Tier.webDl;
    if (RegExp(r'webrip|web-rip|\bweb\b').hasMatch(text)) return _Tier.web;
    if (RegExp(r'hdtv|tvrip|dvdrip|hdrip').hasMatch(text)) return _Tier.rip;
    return _Tier.unknown;
  }

  static int? _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v');
  }
}

enum _Tier {
  remux(400),
  bluray(320),
  webDl(280),
  web(240),
  unknown(200),
  rip(160),
  cam(-500);

  final double base;
  const _Tier(this.base);

  String get label => switch (this) {
        _Tier.remux => 'REMUX',
        _Tier.bluray => 'BluRay',
        _Tier.webDl => 'WEB-DL',
        _Tier.web => 'WEB',
        _Tier.rip => 'Rip',
        _Tier.cam => 'CAM',
        _Tier.unknown => 'Unknown',
      };
}
