import 'package:xml/xml.dart';

class EpgProgramme {
  final String channelId;
  final String title;
  final String? description;
  final String? category;
  final DateTime start;
  final DateTime stop;

  const EpgProgramme({
    required this.channelId,
    required this.title,
    this.description,
    this.category,
    required this.start,
    required this.stop,
  });

  bool isNowAt(DateTime time) => !time.isBefore(start) && time.isBefore(stop);
}

/// Parsed XMLTV guide data.
class EpgData {
  final Map<String, List<EpgProgramme>> byChannelId;
  final Map<String, String> aliasToId;

  const EpgData({this.byChannelId = const {}, this.aliasToId = const {}});

  static const EpgData empty = EpgData();

  bool get isEmpty => byChannelId.isEmpty;

  bool get isNotEmpty => byChannelId.isNotEmpty;

  /// Finds programmes for a channel using its tvg-id/channel id or display-name alias.
  List<EpgProgramme> forChannel({String? tvgId, String? channelId, required String name}) {
    final candidates = <String>[
      if (tvgId != null && tvgId.trim().isNotEmpty) tvgId.trim(),
      if (channelId != null && channelId.trim().isNotEmpty) channelId.trim(),
    ];
    for (final c in candidates) {
      final direct = byChannelId[c];
      if (direct != null && direct.isNotEmpty) return direct;
    }
    final aliasId = aliasToId[name.trim().toLowerCase()];
    if (aliasId != null) {
      final viaAlias = byChannelId[aliasId];
      if (viaAlias != null && viaAlias.isNotEmpty) return viaAlias;
    }
    return const [];
  }

  static EpgData merge(Iterable<EpgData> sources) {
    final merged = <String, List<EpgProgramme>>{};
    final aliases = <String, String>{};
    for (final source in sources) {
      source.aliasToId.forEach((key, value) => aliases.putIfAbsent(key, () => value));
      source.byChannelId.forEach((channel, list) {
        merged.putIfAbsent(channel, () => []).addAll(list);
      });
    }
    for (final list in merged.values) {
      list.sort((a, b) => a.start.compareTo(b.start));
    }
    return EpgData(byChannelId: merged, aliasToId: aliases);
  }
}

XmlElement? _firstChild(XmlElement parent, String localName) {
  for (final child in parent.childElements) {
    if (child.name.local == localName) return child;
  }
  return null;
}

/// Parses XMLTV date/time values like `20261223180000 +0000` into a UTC instant.
DateTime? parseXmltvTime(String raw) {
  final m = RegExp(r'^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})?\s*([+-])(\d{2})(\d{2})?').firstMatch(raw.trim());
  if (m == null) return null;
  final year = int.parse(m.group(1)!);
  final month = int.parse(m.group(2)!);
  final day = int.parse(m.group(3)!);
  final hour = int.parse(m.group(4)!);
  final minute = int.parse(m.group(5)!);
  final second = int.tryParse(m.group(6) ?? '0') ?? 0;
  if (month < 1 || month > 12 || day < 1 || day > 31 || hour > 23 || minute > 59 || second > 60) return null;
  var utc = DateTime.utc(year, month, day, hour, minute, second);
  final sign = m.group(7) == '-' ? -1 : 1;
  final offsetHours = int.parse(m.group(8)!);
  final offsetMinutes = int.tryParse(m.group(9) ?? '0') ?? 0;
  utc = utc.subtract(Duration(hours: sign * offsetHours, minutes: sign * offsetMinutes));
  return utc;
}

/// Parses an XMLTV / EPG XML document. Throws [FormatException] when the XML
/// cannot be parsed or contains no programmes.
EpgData parseXmltv(String input) {
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(input);
  } catch (_) {
    throw const FormatException('Invalid XMLTV data');
  }

  final aliasToId = <String, String>{};
  for (final channel in doc.findAllElements('channel')) {
    final id = channel.getAttribute('id')?.trim() ?? '';
    if (id.isEmpty) continue;
    final names = <String>[];
    for (final element in channel.childElements) {
      if (element.name.local == 'display-name') {
        final text = element.innerText.trim();
        if (text.isNotEmpty) names.add(text);
      }
    }
    for (final name in names) {
      aliasToId.putIfAbsent(name.toLowerCase(), () => id);
    }
  }

  final byChannelId = <String, List<EpgProgramme>>{};
  for (final element in doc.findAllElements('programme')) {
    final channel = element.getAttribute('channel')?.trim() ?? '';
    if (channel.isEmpty) continue;
    final start = parseXmltvTime(element.getAttribute('start') ?? '');
    final stop = parseXmltvTime(element.getAttribute('stop') ?? '');
    if (start == null || stop == null || !stop.isAfter(start)) continue;

    final titleText = _firstChild(element, 'title')?.innerText.trim() ?? '';
    final descText = _firstChild(element, 'desc')?.innerText.trim();
    final categoryText = _firstChild(element, 'category')?.innerText.trim();
    byChannelId.putIfAbsent(channel, () => []).add(EpgProgramme(
          channelId: channel,
          title: titleText.isNotEmpty ? titleText : 'Untitled programme',
          description: descText != null && descText.isNotEmpty ? descText : null,
          category: categoryText != null && categoryText.isNotEmpty ? categoryText : null,
          start: start,
          stop: stop,
        ));
  }

  if (byChannelId.isEmpty) {
    throw const FormatException('No programmes found in XMLTV data');
  }
  for (final list in byChannelId.values) {
    list.sort((a, b) => a.start.compareTo(b.start));
  }
  return EpgData(byChannelId: byChannelId, aliasToId: aliasToId);
}

EpgProgramme? currentProgramme(List<EpgProgramme> programmes, DateTime now) {
  for (final p in programmes) {
    if (p.isNowAt(now)) return p;
  }
  return null;
}

EpgProgramme? nextProgramme(List<EpgProgramme> programmes, DateTime now) {
  for (final p in programmes) {
    if (p.start.isAfter(now)) return p;
  }
  return null;
}
