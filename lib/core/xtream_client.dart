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

  static Uri apiUri(XtreamAccount account, {String? action}) {
    final query = <String, String>{'username': account.username, 'password': account.password};
    if (action != null) query['action'] = action;
    return Uri.parse('${account.server}/player_api.php').replace(queryParameters: query);
  }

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
