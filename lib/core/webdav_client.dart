import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

class WebDavException implements Exception {
  final String message;
  const WebDavException(this.message);
  @override
  String toString() => message;
}

/// One WebDAV collection or file. [url] is the resolved absolute URL.
class WebDavEntry {
  final String name;
  final String url;
  final bool isDirectory;
  final int? sizeBytes;

  const WebDavEntry({required this.name, required this.url, required this.isDirectory, this.sizeBytes});
}

/// Small WebDAV client: PROPFIND directory listing with HTTP Basic auth.
class WebDavClient {
  WebDavClient([http.Client? client]) : _http = client ?? http.Client();

  final http.Client _http;
  static const Duration defaultTimeout = Duration(seconds: 15);
  static const Set<String> videoExtensions = {
    'mp4', 'm4v', 'mov', 'mkv', 'webm', 'avi', 'ts', 'm3u8', 'flv', 'wmv', 'mpg', 'mpeg', '3gp',
  };

  static String basicAuth(String username, String password) =>
      'Basic ${base64Encode(utf8.encode('$username:$password'))}';

  static bool isVideoFile(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return false;
    return videoExtensions.contains(name.substring(dot + 1).toLowerCase());
  }

  /// Normalizes a user-entered WebDAV share URL: http/https only, no trailing slash.
  static String normalizeUrl(String input) {
    final trimmed = input.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      throw const WebDavException('Enter a valid WebDAV URL starting with http:// or https://');
    }
    var path = uri.path;
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    return uri.replace(path: path, query: null, fragment: null).toString();
  }

  static String _withTrailingSlash(String url) => url.endsWith('/') ? url : '$url/';

  /// Lists a WebDAV folder (the URL should point at the folder; a trailing
  /// slash is added automatically). The self entry is removed.
  Future<List<WebDavEntry>> list(String folderUrl, {required String username, required String password}) async {
    final target = _withTrailingSlash(folderUrl);
    final http.Response response;
    try {
      final request = http.Request('PROPFIND', Uri.parse(target))
        ..headers.addAll({
          'Authorization': basicAuth(username, password),
          'Depth': '1',
          'Content-Type': 'application/xml; charset=utf-8',
        })
        ..body = '<?xml version="1.0" encoding="utf-8"?>'
            '<d:propfind xmlns:d="DAV:"><d:prop>'
            '<d:displayname/><d:resourcetype/><d:getcontentlength/>'
            '</d:prop></d:propfind>';
      final streamed = await _http.send(request).timeout(defaultTimeout);
      response = await http.Response.fromStream(streamed);
    } on WebDavException {
      rethrow;
    } catch (_) {
      throw const WebDavException('Could not reach that WebDAV server. Check the URL and your network.');
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const WebDavException('Wrong username or password for that WebDAV server.');
    }
    if (response.statusCode == 404) {
      throw const WebDavException('That WebDAV folder was not found on the server.');
    }
    if (response.statusCode != 207 && response.statusCode != 200) {
      throw WebDavException('The server returned ${response.statusCode}. Is that a WebDAV share?');
    }
    return parseMultistatus(response.body, target);
  }

  /// Parses a WebDAV multistatus XML body, skipping the requested folder's own
  /// entry. Exposed for unit tests.
  static List<WebDavEntry> parseMultistatus(String xmlBody, String requestUrl) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(xmlBody);
    } catch (_) {
      throw const WebDavException('The server did not return a valid WebDAV listing.');
    }
    final base = Uri.parse(requestUrl);
    final selfPath = _normalizePath(base.path);
    final out = <WebDavEntry>[];
    final seen = <String>{};
    for (final response in doc.descendants.whereType<XmlElement>().where((e) => e.name.local == 'response')) {
      final hrefEl = _first(response, 'href');
      if (hrefEl == null) continue;
      final href = hrefEl.innerText.trim();
      if (href.isEmpty) continue;
      Uri resolved;
      try {
        resolved = base.resolve(href);
      } catch (_) {
        continue;
      }
      final isDir = response.descendants.whereType<XmlElement>().any((e) => e.name.local == 'collection' && e.name.namespaceUri == 'DAV:') ||
          response.descendants.whereType<XmlElement>().any((e) => e.name.local == 'collection');
      // Skip the folder itself (requested URL).
      if (_normalizePath(resolved.path) == selfPath) continue;
      var url = resolved.toString();
      if (isDir && !url.endsWith('/')) url = '$url/';
      if (!seen.add(url)) continue;

      var name = '';
      final display = _firstDeep(response, 'displayname')?.innerText.trim() ?? '';
      if (display.isNotEmpty) name = display;
      if (name.isEmpty) {
        final segs = resolved.pathSegments.where((s) => s.isNotEmpty).toList();
        name = segs.isEmpty ? href : segs.last;
      }
      int? size;
      final lenText = _firstDeep(response, 'getcontentlength')?.innerText.trim();
      if (lenText != null && lenText.isNotEmpty) size = int.tryParse(lenText);
      out.add(WebDavEntry(name: name, url: url, isDirectory: isDir, sizeBytes: size));
    }
    out.sort((a, b) {
      if (a.isDirectory != b.isDirectory) return a.isDirectory ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return out;
  }

  static XmlElement? _firstDeep(XmlElement parent, String localName) {
    for (final e in parent.descendants.whereType<XmlElement>()) {
      if (e.name.local == localName) return e;
    }
    return null;
  }

  static XmlElement? _first(XmlElement parent, String localName) {
    for (final child in parent.childElements) {
      if (child.name.local == localName) return child;
    }
    return null;
  }

  static String _normalizePath(String path) {
    var p = path;
    while (p.length > 1 && p.endsWith('/')) {
      p = p.substring(0, p.length - 1);
    }
    return p;
  }
}
