import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/models.dart';
import 'stream_ranker.dart';

class AddonInstall {
  final String baseUrl;
  final AddonManifest manifest;

  const AddonInstall({required this.baseUrl, required this.manifest});
}

class AddonClient {
  AddonClient({this.timeout = const Duration(seconds: 8)});

  final Duration timeout;

  /// One shared client keeps connections alive across manifest, catalog and
  /// search requests instead of a fresh TLS handshake per call.
  final http.Client _http = http.Client();

  /// Turns whatever the user pasted into the addon's base URL.
  static String normalizeBaseUrl(String input) {
    final raw = input.trim();
    if (raw.isEmpty) throw const AddonException('Paste an addon manifest link first.');
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.host.isEmpty || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      throw const AddonException('That link needs to start with http:// or https://');
    }
    var path = uri.path;
    const suffix = 'manifest.json';
    if (path.endsWith(suffix)) {
      path = path.substring(0, path.length - suffix.length);
    }
    if (path.endsWith('/')) path = path.substring(0, path.length - 1);
    return uri.replace(path: path, query: null, fragment: null).toString();
  }

  Future<AddonInstall> install(String input) async {
    final base = normalizeBaseUrl(input);
    final manifest = await fetchManifest(base);
    return AddonInstall(baseUrl: base, manifest: manifest);
  }

  Future<AddonManifest> fetchManifest(String base) async {
    final json = await _getJson(Uri.parse('$base/manifest.json'));
    final resources = json['resources'];
    final types = json['types'];
    if (json['id'] == null || json['name'] == null || resources is! List || resources.isEmpty || types is! List || types.isEmpty) {
      throw const AddonException('That link is not a valid addon manifest.');
    }
    return AddonManifest.fromJson(json);
  }

  Future<List<MediaItem>> fetchCatalog(
    String base,
    ManifestCatalog catalog, {
    Map<String, String> extra = const {},
  }) async {
    final extraSegment = extra.isEmpty
        ? ''
        : '/${extra.entries.map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}').join('&')}';
    final url = '$base/catalog/${Uri.encodeComponent(catalog.type)}/${Uri.encodeComponent(catalog.id)}$extraSegment.json';
    final json = await _getJson(Uri.parse(url));
    final metas = json['metas'];
    if (metas is! List) return const [];
    final items = <MediaItem>[];
    for (final m in metas) {
      if (m is Map) {
        final item = MediaItem.fromJson(Map<String, dynamic>.from(m), fallbackType: catalog.type);
        if (item.id.isNotEmpty) items.add(item);
      }
    }
    return items;
  }

  Future<MediaMeta> fetchMeta(String base, String type, String id) async {
    final url = '$base/meta/${Uri.encodeComponent(type)}/${Uri.encodeComponent(id)}.json';
    final json = await _getJson(Uri.parse(url));
    final meta = json['meta'];
    if (meta is! Map) throw const AddonException('No details returned for this title.');
    final parsed = MediaMeta.fromJson(Map<String, dynamic>.from(meta), fallbackType: type);
    if (parsed.id.isEmpty) throw const AddonException('No details returned for this title.');
    return parsed;
  }

  Future<List<StreamCandidate>> fetchStreams(String base, String addonName, String type, String id) async {
    final url = '$base/stream/${Uri.encodeComponent(type)}/${Uri.encodeComponent(id)}.json';
    final json = await _getJson(Uri.parse(url));
    final streams = json['streams'];
    if (streams is! List) return const [];
    final result = <StreamCandidate>[];
    for (final s in streams) {
      if (s is Map) {
        result.add(StreamRanker.fromJson(Map<String, dynamic>.from(s), addonName: addonName, addonUrl: base));
      }
    }
    return result;
  }

  Future<List<SubtitleTrack>> fetchSubtitles(String base, String addonName, String type, String id) async {
    final url = '$base/subtitles/${Uri.encodeComponent(type)}/${Uri.encodeComponent(id)}.json';
    final json = await _getJson(Uri.parse(url));
    final subs = json['subtitles'];
    if (subs is! List) return const [];
    final result = <SubtitleTrack>[];
    for (final s in subs) {
      if (s is! Map) continue;
      final rawUrl = (s['url'] ?? '').toString();
      if (rawUrl.isEmpty) continue;
      final resolved = Uri.tryParse(rawUrl)?.hasScheme == true ? rawUrl : Uri.parse(base).resolve(rawUrl).toString();
      result.add(SubtitleTrack(
        addonName: addonName,
        addonUrl: base,
        url: resolved,
        lang: (s['lang'] ?? 'Unknown').toString(),
        id: (s['id'] ?? resolved).toString(),
      ));
    }
    return result;
  }

  Future<String> fetchText(String url, {Duration? requestTimeout}) async {
    try {
      final response = await http.get(Uri.parse(url)).timeout(requestTimeout ?? timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AddonException('Request failed (${response.statusCode}).', statusCode: response.statusCode);
      }
      return utf8.decode(response.bodyBytes, allowMalformed: true);
    } on AddonException {
      rethrow;
    } on TimeoutException {
      throw const AddonException('The request timed out.');
    } on SocketException {
      throw const AddonException('Could not connect to that source.');
    }
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final response = await _http.get(uri, headers: const {'Accept': 'application/json'}).timeout(timeout);
      if (response.statusCode == 404) {
        throw const AddonException('That addon does not offer this resource (404).', statusCode: 404);
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AddonException('The addon responded with an error (${response.statusCode}).', statusCode: response.statusCode);
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
      if (decoded is! Map) throw const AddonException('The addon returned an unexpected response.');
      return Map<String, dynamic>.from(decoded);
    } on AddonException {
      rethrow;
    } on TimeoutException {
      throw const AddonException('The addon took too long to respond.');
    } on SocketException {
      throw const AddonException('Could not reach that addon. Check the link and your connection.');
    } on HandshakeException {
      throw const AddonException('Could not make a secure connection to that addon.');
    } on FormatException {
      throw const AddonException('That URL did not return valid JSON.');
    } on http.ClientException {
      throw const AddonException('Could not reach that addon. Check the link and your connection.');
    }
  }
}
