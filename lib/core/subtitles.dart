class SubtitleCue {
  final int startMs;
  final int endMs;
  final String text;

  const SubtitleCue({required this.startMs, required this.endMs, required this.text});

  bool isActiveAt(int ms) => ms >= startMs && ms < endMs;
}

final _timePattern = RegExp(r'(?:(\d{1,2}):)?(\d{1,2}):(\d{2})[.,](\d{1,3})');

int _parseTime(String raw) {
  final m = _timePattern.firstMatch(raw);
  if (m == null) return 0;
  final h = int.tryParse(m.group(1) ?? '0') ?? 0;
  final min = int.tryParse(m.group(2) ?? '0') ?? 0;
  final s = int.tryParse(m.group(3) ?? '0') ?? 0;
  final frac = (m.group(4) ?? '0').padRight(3, '0').substring(0, 3);
  return ((h * 3600 + min * 60 + s) * 1000) + (int.tryParse(frac) ?? 0);
}

String _cleanText(String text) {
  return text
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll(RegExp(r'\{\\[^}]+\}'), '')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('\r', '')
      .trim();
}

/// Parses both SRT and WebVTT subtitle text.
List<SubtitleCue> parseSubtitleCues(String content) {
  final normalized = content.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final blocks = normalized.split(RegExp(r'\n\s*\n'));
  final cues = <SubtitleCue>[];
  for (final block in blocks) {
    final lines = block.split('\n').map((l) => l.trimRight()).toList();
    var timingIndex = -1;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].contains('-->')) {
        timingIndex = i;
        break;
      }
    }
    if (timingIndex < 0) continue;
    final timing = lines[timingIndex];
    final parts = timing.split('-->');
    if (parts.length < 2) continue;
    final startMs = _parseTime(parts[0]);
    final endMs = _parseTime(parts[1]);
    if (endMs <= startMs) continue;
    final textLines = lines.skip(timingIndex + 1).where((l) => !l.startsWith('NOTE ')).toList();
    final text = _cleanText(textLines.join('\n'));
    if (text.isEmpty) continue;
    cues.add(SubtitleCue(startMs: startMs, endMs: endMs, text: text));
  }
  cues.sort((a, b) => a.startMs.compareTo(b.startMs));
  return cues;
}

/// Active cue at [positionMs] after shifting subtitle timing by [delayMs]
/// (positive = subtitles appear later, negative = earlier).
SubtitleCue? activeCueAtWithDelay(List<SubtitleCue> cues, int positionMs, int delayMs) {
  if (delayMs == 0) return activeCueAt(cues, positionMs);
  return activeCueAt(cues, positionMs - delayMs);
}

/// Formats a subtitle delay in milliseconds as a signed seconds label:
/// `0.0 s`, `+0.5 s`, `-1.0 s`.
String formatSubtitleDelay(int ms) {
  if (ms == 0) return '0.0 s';
  final abs = ms.abs() / 1000;
  return '${ms > 0 ? '+' : '-'}${abs.toStringAsFixed(1)} s';
}

SubtitleCue? activeCueAt(List<SubtitleCue> cues, int ms) {
  // Binary search for the last cue starting at or before ms.
  var lo = 0;
  var hi = cues.length - 1;
  var candidate = -1;
  while (lo <= hi) {
    final mid = (lo + hi) >> 1;
    if (cues[mid].startMs <= ms) {
      candidate = mid;
      lo = mid + 1;
    } else {
      hi = mid - 1;
    }
  }
  for (var i = candidate; i >= 0 && i >= candidate - 2; i--) {
    if (cues[i].isActiveAt(ms)) return cues[i];
  }
  return null;
}
