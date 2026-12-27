import '../models/models.dart';

const Map<String, String> _foldMap = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ā': 'a', 'ă': 'a', 'ą': 'a',
  'ç': 'c', 'ć': 'c', 'č': 'c',
  'ď': 'd', 'đ': 'd',
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e', 'ė': 'e', 'ę': 'e', 'ě': 'e',
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i', 'į': 'i',
  'ł': 'l', 'ñ': 'n', 'ń': 'n',
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o', 'ō': 'o', 'ő': 'o',
  'œ': 'oe',
  'ř': 'r', 'ś': 's', 'š': 's', 'ş': 's', 'ß': 'ss',
  'ť': 't', 'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ū': 'u', 'ů': 'u', 'ű': 'u',
  'ý': 'y', 'ÿ': 'y', 'ź': 'z', 'ż': 'z', 'ž': 'z', 'æ': 'ae',
};

/// Lowercases [input] and removes common accents/diacritics so “espanol”
/// matches “Español” and “POKÉMON” matches “pokemon”.
String foldSearchText(String input) {
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    final mapped = _foldMap[ch];
    if (mapped != null) {
      buffer.write(mapped);
    } else if (rune >= 0x0300 && rune <= 0x036f) {
      // Combining diacritical marks: drop them.
    } else {
      buffer.write(ch);
    }
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Unique, folded query words. Empty when the query has no usable characters.
List<String> searchTokens(String query) {
  final folded = foldSearchText(query);
  if (folded.isEmpty) return const [];
  final tokens = <String>[];
  for (final t in folded.split(' ')) {
    if (t.isNotEmpty && !tokens.contains(t)) tokens.add(t);
  }
  return tokens;
}

/// Relevance score of [title] for [query]; 0 means “does not match”.
///
/// Every query word must appear somewhere in the folded title (any order),
/// ignoring case and accents. Exact titles rank highest, then titles starting
/// with the query, then titles where each word starts with a query word, then
/// plain containment; scattered word matches rank lowest.
int searchScore(String title, String query) {
  final tokens = searchTokens(query);
  if (tokens.isEmpty) return 0;
  final t = foldSearchText(title);
  if (t.isEmpty) return 0;
  for (final tok in tokens) {
    if (!t.contains(tok)) return 0;
  }
  final q = tokens.join(' ');
  if (t == q) return 1000;
  if (t.startsWith(q)) return 850 - ((t.length - q.length).clamp(0, 100));
  final words = t.split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty).toList();
  if (tokens.every((tok) => words.any((w) => w.startsWith(tok)))) return 650;
  if (t.contains(q)) return 450;
  return 250;
}

/// Ranks [items] against [query]: drops non-matches, merges duplicates with
/// the same type + folded title (keeping the better-scored/first one) and
/// sorts by relevance, then alphabetically. Capped at [max] results.
List<MediaItem> rankSearchResults(Iterable<MediaItem> items, String query, {int max = 80}) {
  final tokens = searchTokens(query);
  if (tokens.isEmpty) return const [];
  final best = <String, ({MediaItem item, int score})>{};
  for (final item in items) {
    final score = searchScore(item.name, query);
    if (score <= 0) continue;
    final key = '${item.type}|${foldSearchText(item.name)}';
    final existing = best[key];
    if (existing == null) {
      best[key] = (item: item, score: score);
    } else if (score > existing.score || (score == existing.score && existing.item.poster == null && item.poster != null)) {
      // Same title on another addon: keep the higher-ranked entry, preferring
      // one with artwork on a tie.
      best[key] = (item: item, score: score);
    }
  }
  final ranked = best.values.toList()
    ..sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return foldSearchText(a.item.name).compareTo(foldSearchText(b.item.name));
    });
  return ranked.take(max).map((e) => e.item).toList();
}
