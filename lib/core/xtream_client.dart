import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/models.dart';

class XtreamException implements Exception {
  final String message;
  const XtreamException(this.message);
  @override
  String toString() => message;
}

/// Minimal Xtream-compatible client for live TV accounts.
///
/// Uses the common `player_api.php` endpoints (account check, live categories,
/// live streams) and the standard `/live/<user>/<pass>/<stream_id>.m3u8` stream
/// URL pattern. EPG is fetched from `xmltv.php` and parsed as XMLTV.
class XtreamClient {
  XtreamClient({this.timeout = const Duration(seconds: 10)});

  final Duration timeout;

  /// Turns "host:port", "http://host:port/" or "http://host:port/player_api.php"
  /// into a clean base server URL.
  static String normalizeServer(String input) {
    var raw = input.trim();
    if (raw.isEmpty) throw const XtreamException('Enter your provider server URL first.');
    if (RegExp(r'\s').hasMatch(raw)) {
      throw const XtreamException('Enter a valid server URL, for example http://host:port');
    }
    if (!raw.contains('://')) raw = 'http://$raw';
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.host.isEmpty || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      throw const XtreamException('Enter a valid server URL, for example http://host:port');
    }
    var path = uri.path;
    const apiSuffix = '/player_api.php';
    if (path.toLowerCase().endsWith(apiSuffix)) {
      path = path.substring(0, path.length - apiSuffix.length);
    }
    if (path.toLowerCase().endsWith('player_api.php')) {
      path = path.substring(0, path.length - 'player_api.php'.length);
    }
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    if (path.isNotEmpty && !path.startsWith('/')) path = '/$path';
    // Build the string directly so query/fragment (which may contain tokens) are dropped.
    return '${uri.scheme}://${uri.authority}$path';
  }

  static Uri apiUri(XtreamAccount account, {String? action, Map<String, String>? extra}) {
    final query = <String, String>{'username': account.username, 'password': account.password};
    if (action != null) query['action'] = action;
    if (extra != null) query.addAll(extra);
    return Uri.parse('${account.server}/player_api.php').replace(queryParameters: query);
  }

  /// Only simple container extensions are accepted (falls back to `mp4`).
  static String normalizeContainer(String? raw) {
    final ext = (raw ?? '').trim().toLowerCase();
    return RegExp(r'^[a-z0-9]{2,6}$').hasMatch(ext) ? ext : 'mp4';
  }

  /// Direct VOD URL: `/movie/<user>/<pass>/<stream_id>.<container>`.
  static String vodStreamUrl(XtreamAccount account, String streamId, {String containerExtension = 'mp4'}) =>
      '${account.server}/movie/${Uri.encodeComponent(account.username)}/${Uri.encodeComponent(account.password)}/${Uri.encodeComponent(streamId)}.${normalizeContainer(containerExtension)}';

  /// Direct series episode URL: `/series/<user>/<pass>/<episode_id>.<container>`.
  static String seriesEpisodeUrl(XtreamAccount account, String episodeId, {String containerExtension = 'mp4'}) =>
      '${account.server}/series/${Uri.encodeComponent(account.username)}/${Uri.encodeComponent(account.password)}/${Uri.encodeComponent(episodeId)}.${normalizeContainer(containerExtension)}';

  static List<XtreamCategory> parseCategories(dynamic raw) {
    final source = raw is Map ? (raw['categories'] ?? raw['items']) : raw;
    if (source is! List) return const [];
    final out = <XtreamCategory>[];
    final seen = <String>{};
    for (final c in source) {
      if (c is! Map) continue;
      final id = (c['category_id'] ?? '').toString().trim();
      final name = (c['category_name'] ?? '').toString().trim();
      if (id.isEmpty || name.isEmpty || !seen.add(id)) continue;
      out.add(XtreamCategory(id: id, name: name));
    }
    return out;
  }

  static String? _icon(dynamic value) {
    final text = (value ?? '').toString().trim();
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) return null;
    return text;
  }

  static List<XtreamVodItem> parseVodItems(dynamic raw) {
    final source = raw is Map ? (raw['vod_streams'] ?? raw['items']) : raw;
    if (source is! List) return const [];
    final out = <XtreamVodItem>[];
    final seen = <String>{};
    for (final m in source) {
      if (m is! Map) continue;
      final id = (m['stream_id'] ?? m['id'] ?? '').toString().trim();
      final name = (m['name'] ?? '').toString().trim();
      if (id.isEmpty || name.isEmpty || !seen.add(id)) continue;
      out.add(XtreamVodItem(
        streamId: id,
        name: name,
        icon: _icon(m['stream_icon'] ?? m['cover']),
        categoryId: (m['category_id'] ?? '').toString().trim(),
        rating: (m['rating'] ?? '').toString().trim(),
        containerExtension: normalizeContainer((m['container_extension'] ?? 'mp4').toString()),
      ));
    }
    return out;
  }

  static List<XtreamSeriesItem> parseSeries(dynamic raw) {
    final source = raw is Map ? (raw['series'] ?? raw['items']) : raw;
    if (source is! List) return const [];
    final out = <XtreamSeriesItem>[];
    final seen = <String>{};
    for (final m in source) {
      if (m is! Map) continue;
      final id = (m['series_id'] ?? m['id'] ?? '').toString().trim();
      final name = (m['name'] ?? '').toString().trim();
      if (id.isEmpty || name.isEmpty || !seen.add(id)) continue;
      out.add(XtreamSeriesItem(
        seriesId: id,
        name: name,
        cover: _icon(m['cover'] ?? m['stream_icon']),
        categoryId: (m['category_id'] ?? '').toString().trim(),
        rating: (m['rating'] ?? '').toString().trim(),
        plot: (m['plot'] ?? '').toString().trim(),
      ));
    }
    return out;
  }

  /// Parses `get_series_info` episodes map (`{ "1": [ {...}, ... ] }`),
  /// sorted by season then episode number.
  static List<XtreamEpisode> parseSeriesEpisodes(dynamic raw) {
    final episodesRaw = raw is Map ? raw['episodes'] : null;
    if (episodesRaw is! Map) return const [];
    final out = <XtreamEpisode>[];
    final seen = <String>{};
    episodesRaw.forEach((seasonKey, list) {
      if (list is! List) return;
      final seasonFromKey = int.tryParse(seasonKey.toString()) ?? 1;
      for (final e in list) {
        if (e is! Map) continue;
        final id = (e['id'] ?? e['episode_id'] ?? '').toString().trim();
        if (id.isEmpty || !seen.add(id)) continue;
        final title = (e['title'] ?? e['name'] ?? '').toString().trim();
        final rawSeason = e['season'];
        final season = rawSeason is num ? rawSeason.toInt() : (int.tryParse(rawSeason?.toString() ?? '') ?? seasonFromKey);
        final rawNum = e['episode_num'];
        final epNum = rawNum is num ? rawNum.toInt() : (int.tryParse(rawNum?.toString() ?? '') ?? 0);
        out.add(XtreamEpisode(
          id: id,
          season: season,
          episodeNum: epNum,
          title: title.isEmpty ? 'Episode ${epNum > 0 ? epNum : out.length + 1}' : title,
          containerExtension: normalizeContainer((e['container_extension'] ?? 'mp4').toString()),
          rating: (e['rating'] ?? '').toString().trim(),
        ));
      }
    });
    out.sort((a, b) {
      final s = a.season.compareTo(b.season);
      if (s != 0) return s;
      final n = a.episodeNum.compareTo(b.episodeNum);
      return n != 0 ? n : a.id.compareTo(b.id);
    });
    return out;
  }

  Future<List<XtreamCategory>> fetchVodCategories(XtreamAccount account) async =>
      parseCategories(await _get(apiUri(account, action: 'get_vod_categories')));

  Future<List<XtreamVodItem>> fetchVodStreams(XtreamAccount account) async =>
      parseVodItems(await _get(apiUri(account, action: 'get_vod_streams')));

  Future<List<XtreamCategory>> fetchSeriesCategories(XtreamAccount account) async =>
      parseCategories(await _get(apiUri(account, action: 'get_series_categories')));

  Future<List<XtreamSeriesItem>> fetchSeries(XtreamAccount account) async =>
      parseSeries(await _get(apiUri(account, action: 'get_series')));

  Future<List<XtreamEpisode>> fetchSeriesEpisodes(XtreamAccount account, String seriesId) async =>
      parseSeriesEpisodes(await _get(apiUri(account, action: 'get_series_info', extra: {'series_id': seriesId})));

  static String xmltvUrl(XtreamAccount account) => Uri.parse('${account.server}/xmltv.php').replace(
        queryParameters: {'username': account.username, 'password': account.password},
      ).toString();

  static String liveStreamUrl(XtreamAccount account, String streamId, {String extension = 'm3u8'}) =>
      '${account.server}/live/${Uri.encodeComponent(account.username)}/${Uri.encodeComponent(account.password)}/${Uri.encodeComponent(streamId)}.$extension';

  /// Checks the account and returns its live channels mapped to [IptvChannel].
  Future<List<IptvChannel>> verifyAndFetchLiveChannels(XtreamAccount account) async {
    final base = await _get(apiUri(account));
    final userInfo = base is Map ? base['user_info'] : null;
    if (userInfo is! Map) {
      throw const XtreamException('That server did not respond like an Xtream account.');
    }
    final auth = userInfo['auth'];
    final status = (userInfo['status'] ?? '').toString().toLowerCase();
    if ((auth != null && auth.toString() != '1') ||
        status == 'disabled' ||
        status == 'expired' ||
        status == 'banned' ||
        status == 'suspended') {
      throw XtreamException('Server, username or password was not accepted${status.isNotEmpty && status != 'active' ? ' ($status)' : ''}.');
    }

    final results = await Future.wait([
      _get(apiUri(account, action: 'get_live_categories')),
      _get(apiUri(account, action: 'get_live_streams')),
    ]);
    final categoriesRaw = results[0];
    final streamsRaw = results[1];

    final categoryNames = <String, String>{};
    if (categoriesRaw is List) {
      for (final c in categoriesRaw) {
        if (c is Map) {
          final id = (c['category_id'] ?? '').toString();
          final name = (c['category_name'] ?? '').toString().trim();
          if (id.isNotEmpty && name.isNotEmpty) categoryNames[id] = name;
        }
      }
    }
    if (streamsRaw is! List) {
      throw const XtreamException('That server did not return a live channel list.');
    }

    final origin = _fnv1a('${account.server}|${account.username}');
    final channels = <IptvChannel>[];
    for (final s in streamsRaw) {
      if (s is! Map) continue;
      final rawId = s['stream_id'];
      if (rawId == null) continue;
      final streamId = rawId.toString();
      final name = (s['name'] ?? '').toString().trim();
      if (streamId.isEmpty || name.isEmpty) continue;
      final categoryId = (s['category_id'] ?? '').toString();
      final epgId = (s['epg_channel_id'] ?? '').toString().trim();
      final icon = (s['stream_icon'] ?? '').toString().trim();
      channels.add(IptvChannel(
        id: 'xc_${origin}_$streamId',
        name: name,
        url: liveStreamUrl(account, streamId),
        logo: icon.isNotEmpty ? icon : null,
        group: categoryNames[categoryId] ?? 'Uncategorised',
        tvgId: epgId.isNotEmpty ? epgId : streamId,
        playlistName: account.displayName,
        playlistUrl: account.server,
      ));
    }
    return channels;
  }

  Future<dynamic> _get(Uri uri) async {
    try {
      final response = await http.get(uri, headers: const {'Accept': 'application/json'}).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw XtreamException('The server responded with an error (${response.statusCode}).');
      }
      return jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
    } on XtreamException {
      rethrow;
    } on TimeoutException {
      throw const XtreamException('The server took too long to respond.');
    } on SocketException {
      throw const XtreamException('Could not reach that server. Check the address and your connection.');
    } on HandshakeException {
      throw const XtreamException('Could not make a secure connection to that server.');
    } on FormatException {
      throw const XtreamException('That server did not return Xtream-compatible data.');
    } on http.ClientException {
      throw const XtreamException('Could not reach that server. Check the address and your connection.');
    }
  }

  static String _fnv1a(String value) {
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(value)) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
