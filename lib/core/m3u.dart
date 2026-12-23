import 'dart:convert';

import '../models/models.dart';

final _attrPattern = RegExp(r'([A-Za-z0-9_-]+)\s*=\s*"([^"]*)"');

/// Parses an M3U / M3U8 playlist into channels.
///
/// Handles `#EXTINF` attributes (tvg-id, tvg-name, tvg-logo, group-title),
/// display names containing commas, `#EXTGRP`, and common `#EXTVLCOPT`
/// headers (User-Agent / Referer / Origin). Only http(s) stream URLs are kept.
List<IptvChannel> parseM3u(String content) {
  final text = content.replaceFirst('\uFEFF', '');
  final lines = text.split(RegExp(r'\r?\n'));

  final channels = <IptvChannel>[];
  final seen = <String>{};

  var pendingName = '';
  var pendingLogo = '';
  var pendingGroup = '';
  var pendingTvgId = '';
  var pendingHeaders = <String, String>{};
  var hasPending = false;

  void resetPending() {
    pendingName = '';
    pendingLogo = '';
    pendingGroup = '';
    pendingTvgId = '';
    pendingHeaders = <String, String>{};
    hasPending = false;
  }

  for (final rawLine in lines) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;

    if (line.startsWith('#EXTINF')) {
      resetPending();
      hasPending = true;
      final rest = line.length > 7 ? line.substring(7) : '';
      // Find the first comma outside of quoted attributes.
      var comma = -1;
      var inQuotes = false;
      for (var i = 0; i < rest.length; i++) {
        final c = rest[i];
        if (c == '"') {
          inQuotes = !inQuotes;
        } else if (c == ',' && !inQuotes) {
          comma = i;
          break;
        }
      }
      final attrPart = comma >= 0 ? rest.substring(0, comma) : rest;
      final namePart = comma >= 0 ? rest.substring(comma + 1).trim() : '';
      final attrs = <String, String>{};
      for (final m in _attrPattern.allMatches(attrPart)) {
        attrs[m.group(1)!.toLowerCase()] = m.group(2) ?? '';
      }
      pendingName = namePart.isNotEmpty ? namePart : (attrs['tvg-name'] ?? '').trim();
      pendingLogo = (attrs['tvg-logo'] ?? '').trim();
      pendingGroup = (attrs['group-title'] ?? '').trim();
      pendingTvgId = (attrs['tvg-id'] ?? '').trim();
      continue;
    }

    if (line.startsWith('#EXTGRP:')) {
      if (hasPending) {
        pendingGroup = line.substring(8).trim();
      }
      continue;
    }

    if (line.startsWith('#EXTVLCOPT:')) {
      if (hasPending) {
        final opt = line.substring(11).trim();
        final eq = opt.indexOf('=');
        if (eq > 0) {
          final key = opt.substring(0, eq).trim().toLowerCase();
          final value = opt.substring(eq + 1).trim();
          if (key == 'http-user-agent' && value.isNotEmpty) {
            pendingHeaders['User-Agent'] = value;
          } else if (key == 'http-referrer' && value.isNotEmpty) {
            pendingHeaders['Referer'] = value;
          } else if (key == 'http-origin' && value.isNotEmpty) {
            pendingHeaders['Origin'] = value;
          }
        }
      }
      continue;
    }

    if (line.startsWith('#')) continue;

    final lower = line.toLowerCase();
    if (!(lower.startsWith('http://') || lower.startsWith('https://'))) {
      // A non-http address (rtmp, rtsp, ftp, garbage) ends this EXTINF block.
      resetPending();
      continue;
    }

    final uri = Uri.tryParse(line);
    if (uri == null || uri.host.isEmpty) continue;

    var name = pendingName;
    if (name.isEmpty) {
      final lastSegment = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : '';
      name = lastSegment.isNotEmpty ? lastSegment : 'Channel';
    }
    final group = pendingGroup.isNotEmpty ? pendingGroup : 'Uncategorised';
    final dedupeKey = '$name|$line';
    if (seen.add(dedupeKey)) {
      final id = pendingTvgId.isNotEmpty ? pendingTvgId : 'ch_${_fnv1a('$name|$line')}';
      channels.add(IptvChannel(
        id: id,
        name: name,
        url: line,
        logo: pendingLogo.isNotEmpty ? pendingLogo : null,
        group: group,
        tvgId: pendingTvgId.isNotEmpty ? pendingTvgId : null,
        headers: Map.unmodifiable(pendingHeaders),
      ));
    }
    resetPending();
  }

  return channels;
}

/// Extracts an EPG URL from an M3U header such as
/// `#EXTM3U x-tvg-url="https://example.com/epg.xml"` or `url-tvg="..."`.
String? parseM3uEpgUrl(String content) {
  final text = content.replaceFirst('\uFEFF', '');
  for (final rawLine in text.split(RegExp(r'\r?\n'))) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    if (!line.startsWith('#EXTM3U')) break;
    final match = RegExp(r'(?:x-tvg-url|url-tvg)\s*=\s*"([^"]+)"', caseSensitive: false).firstMatch(line);
    if (match == null) continue;
    final first = match.group(1)!.split(',').first.trim();
    final uri = Uri.tryParse(first);
    if (uri != null && uri.host.isNotEmpty && (uri.scheme == 'http' || uri.scheme == 'https')) return first;
  }
  return null;
}

String _fnv1a(String value) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(value)) {
    hash ^= byte;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}
