import 'dart:convert';

import 'package:http/http.dart' as http;

/// Error for Jellyfin / Emby media server calls with a user-friendly message.
class JellyfinException implements Exception {
  final String message;
  const JellyfinException(this.message);
  @override
  String toString() => message;
}

class JellyfinSession {
  final String token;
  final String userId;

  const JellyfinSession({required this.token, required this.userId});
}

/// A playable movie or episode returned by the server.
class JellyfinItem {
  final String id;
  final String displayName;
  final String subtitle;
  final String? posterUrl;
  final String streamUrl;

  const JellyfinItem({
    required this.id,
    required this.displayName,
    required this.subtitle,
    this.posterUrl,
    required this.streamUrl,
  });
}

/// Minimal Jellyfin / Emby client: user sign-in (`/Users/AuthenticateByName`)
/// and a recursive Movie + Episode item listing with direct stream URLs.
class JellyfinClient {
  JellyfinClient([http.Client? client]) : _http = client ?? http.Client();

  final http.Client _http;
  static const Duration defaultTimeout = Duration(seconds: 20);
  static const String _authHeader =
      'MediaBrowser Client="Vela", Device="Vela App", DeviceId="vela-mobile-1", Version="1.0.0"';

  /// Normalizes a server URL (http/https, no trailing slash, no player_api.php).
  static String normalizeUrl(String input) {
    var trimmed = input.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (trimmed.toLowerCase().endsWith('/player_api.php')) {
      trimmed = trimmed.substring(0, trimmed.length - '/player_api.php'.length);
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      throw const JellyfinException('Enter a valid server URL starting with http:// or https://');
    }
    return uri.replace(path: uri.path).toString().replaceAll(RegExp(r'/+$'), '');
  }

  static String kindLabel(String kind) {
    switch (kind) {
      case 'jellyfin':
        return 'Jellyfin';
      case 'emby':
        return 'Emby';
      default:
        return 'WebDAV';
    }
  }

  static Uri _api(String baseUrl, String path, [Map<String, String>? query]) {
    final base = Uri.parse(baseUrl);
    final prefix = base.path.endsWith('/') ? base.path.substring(0, base.path.length - 1) : base.path;
    return base.replace(path: '$prefix$path', queryParameters: query);
  }

  static Map<String, String> _jsonHeaders([String? token]) => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': _authHeader,
        'X-Emby-Authorization': _authHeader,
        'X-Emby-Token': ?token,
      };

  /// Signs in and returns an access token + user id.
  Future<JellyfinSession> login(String baseUrl, {required String username, required String password}) async {
    final http.Response response;
    try {
      response = await _http
          .post(
            _api(normalizeUrl(baseUrl), '/Users/AuthenticateByName'),
            headers: _jsonHeaders(),
            body: jsonEncode({'Username': username, 'Pw': password}),
          )
          .timeout(defaultTimeout);
    } catch (_) {
      throw const JellyfinException('Could not reach that media server. Check the URL and your network.');
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const JellyfinException('Wrong username or password for that media server.');
    }
    if (response.statusCode != 200) {
      throw JellyfinException('The server returned ${response.statusCode}. Is it a Jellyfin/Emby server?');
    }
    try {
      final json = jsonDecode(response.body);
      if (json is! Map) throw const FormatException('not a map');
      final token = (json['AccessToken'] ?? '').toString();
      final user = json['User'];
      final userId = user is Map ? (user['Id'] ?? '').toString() : '';
      if (token.isEmpty || userId.isEmpty) throw const FormatException('missing token/user');
      return JellyfinSession(token: token, userId: userId);
    } catch (_) {
      throw const JellyfinException('That server did not answer like a Jellyfin/Emby server.');
    }
  }

  /// Fetches all movies and episodes from the signed-in user's library.
  Future<List<JellyfinItem>> items(String baseUrl, JellyfinSession session) async {
    final http.Response response;
    try {
      response = await _http.get(
        _api(normalizeUrl(baseUrl), '/Users/${session.userId}/Items', {
          'Recursive': 'true',
          'IncludeItemTypes': 'Movie,Episode',
          'Fields': 'Overview,ProductionYear',
          'ImageTypeLimit': '1',
          'api_key': session.token,
        }),
        headers: _jsonHeaders(session.token),
      ).timeout(defaultTimeout);
    } catch (_) {
      throw const JellyfinException('Could not reach that media server. Check the URL and your network.');
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const JellyfinException('The server rejected the saved sign-in. Check the account on the server.');
    }
    if (response.statusCode != 200) {
      throw JellyfinException('The server returned ${response.statusCode} while loading its library.');
    }
    try {
      final json = jsonDecode(response.body);
      if (json is! Map) throw const FormatException('not a map');
      return parseItems(Map<String, dynamic>.from(json), normalizeUrl(baseUrl), session.token);
    } catch (_) {
      throw const JellyfinException('That server did not return a readable Jellyfin/Emby library.');
    }
  }

  /// Parses the `/Users/:id/Items` response into display entries with poster
  /// and direct stream URLs. Exposed for unit tests.
  static List<JellyfinItem> parseItems(Map<String, dynamic> json, String baseUrl, String token) {
    final raw = json['Items'];
    if (raw is! List) return const [];
    final out = <JellyfinItem>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final item = Map<String, dynamic>.from(entry);
      final id = (item['Id'] ?? '').toString();
      final name = (item['Name'] ?? '').toString().trim();
      if (id.isEmpty || name.isEmpty) continue;
      final type = (item['Type'] ?? '').toString();
      final year = (item['ProductionYear'] as num?)?.toInt();
      final series = (item['SeriesName'] ?? '').toString().trim();
      String displayName;
      String subtitle;
      if (type == 'Episode') {
        final season = (item['ParentIndexNumber'] as num?)?.toInt();
        final episode = (item['IndexNumber'] as num?)?.toInt();
        final tag = (season != null && episode != null)
            ? 'S${season.toString().padLeft(2, '0')}E${episode.toString().padLeft(2, '0')}'
            : '';
        displayName = series.isNotEmpty
            ? [series, if (tag.isNotEmpty) tag, name].join(' · ')
            : name;
        subtitle = ['Episode', if (year != null) '$year'].join(' · ');
      } else {
        displayName = name;
        subtitle = ['Movie', if (year != null) '$year'].join(' · ');
      }
      final tags = item['ImageTags'];
      final hasPrimary = tags is Map && (tags['Primary'] ?? '').toString().isNotEmpty;
      final posterUrl = hasPrimary
          ? _api(baseUrl, '/Items/$id/Images/Primary', {'maxHeight': '450', 'api_key': token}).toString()
          : null;
      final streamUrl = _api(baseUrl, '/Videos/$id/stream', {'static': 'true', 'api_key': token}).toString();
      out.add(JellyfinItem(id: id, displayName: displayName, subtitle: subtitle, posterUrl: posterUrl, streamUrl: streamUrl));
    }
    out.sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
    return out;
  }
}
