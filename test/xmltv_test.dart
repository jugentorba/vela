import 'package:flutter_test/flutter_test.dart';
import 'package:vela/core/xmltv.dart';

void main() {
  group('XMLTV time parsing', () {
    test('parses UTC and timezone offsets into UTC instants', () {
      expect(parseXmltvTime('20261223180000 +0000'), DateTime.utc(2026, 12, 23, 18, 0, 0));
      expect(parseXmltvTime('20261223180000 +0200'), DateTime.utc(2026, 12, 23, 16, 0, 0));
      expect(parseXmltvTime('20261223180000 -0530'), DateTime.utc(2026, 12, 23, 23, 30, 0));
      expect(parseXmltvTime('202612231800 +0000'), DateTime.utc(2026, 12, 23, 18, 0, 0));
      expect(parseXmltvTime('not a date'), isNull);
      expect(parseXmltvTime('20261399180000 +0000'), isNull);
    });
  });

  group('XMLTV parsing', () {
    const sample = '''<?xml version="1.0" encoding="UTF-8"?>
<tv generator-info-name="Test">
  <channel id="aurora"><display-name>Aurora News</display-name><display-name>AN</display-name></channel>
  <channel id="sport"><display-name lang="en">Sport One</display-name></channel>
  <programme start="20261223180000 +0000" stop="20261223190000 +0000" channel="aurora">
    <title>Evening Briefing</title>
    <desc>Test description</desc>
    <category>News</category>
  </programme>
  <programme start="20261223190000 +0000" stop="20261223200000 +0000" channel="aurora">
    <title>World Tonight</title>
  </programme>
  <programme start="20261223183000 +0000" stop="20261223193000 +0000" channel="sport">
    <title>Matchday Live</title>
  </programme>
  <programme start="20261223180000 +0000" stop="20261223180000 +0000" channel="aurora">
    <title>Broken (zero length)</title>
  </programme>
</tv>''';

    test('parses channels, aliases and programmes; ignores invalid ranges', () {
      final data = parseXmltv(sample);
      expect(data.isNotEmpty, isTrue);
      expect(data.byChannelId['aurora']!.length, 2);
      expect(data.byChannelId['sport']!.length, 1);
      final first = data.byChannelId['aurora']!.first;
      expect(first.title, 'Evening Briefing');
      expect(first.description, 'Test description');
      expect(first.category, 'News');
      expect(first.start, DateTime.utc(2026, 12, 23, 18));
      expect(first.stop, DateTime.utc(2026, 12, 23, 19));
    });

    test('finds programmes by tvg id, channel id or display-name alias', () {
      final data = parseXmltv(sample);
      expect(data.forChannel(tvgId: 'aurora', name: 'Whatever').length, 2);
      expect(data.forChannel(channelId: 'sport', name: 'Sport One').length, 1);
      expect(data.forChannel(name: 'Aurora News').length, 2);
      expect(data.forChannel(name: 'AN').length, 2);
      expect(data.forChannel(name: 'Sports Prime').isEmpty, isTrue);
      expect(data.forChannel(name: 'Unknown').isEmpty, isTrue);
    });

    test('current and next programmes', () {
      final data = parseXmltv(sample);
      final programmes = data.byChannelId['aurora']!;
      final atFirst = DateTime.utc(2026, 12, 23, 18, 30);
      expect(currentProgramme(programmes, atFirst)?.title, 'Evening Briefing');
      expect(nextProgramme(programmes, atFirst)?.title, 'World Tonight');

      final atSecond = DateTime.utc(2026, 12, 23, 19, 0);
      expect(currentProgramme(programmes, atSecond)?.title, 'World Tonight');
      expect(nextProgramme(programmes, atSecond), isNull);

      expect(currentProgramme(programmes, DateTime.utc(2026, 12, 23, 17)), isNull);
    });

    test('merges EPG sources, sorting programmes by start', () {
      final a = EpgData(byChannelId: {
        'c': [
          EpgProgramme(channelId: 'c', title: 'Late', start: DateTime.utc(2026, 1, 1, 20), stop: DateTime.utc(2026, 1, 1, 21)),
        ],
      });
      final b = EpgData(byChannelId: {
        'c': [
          EpgProgramme(channelId: 'c', title: 'Early', start: DateTime.utc(2026, 1, 1, 18), stop: DateTime.utc(2026, 1, 1, 19)),
        ],
      });
      final merged = EpgData.merge([a, b]);
      expect(merged.byChannelId['c']!.map((p) => p.title).toList(), ['Early', 'Late']);
    });

    test('throws FormatException for invalid XML or empty guides', () {
      expect(() => parseXmltv('<tv><channel id="x">'), throwsFormatException);
      expect(() => parseXmltv('<tv><channel id="x"><display-name>X</display-name></channel></tv>'), throwsFormatException);
    });
  });
}
