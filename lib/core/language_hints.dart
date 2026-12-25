import '../models/models.dart';

/// Native display names for the language options (same in every UI locale).
const Map<String, String> kAudioLanguageNativeNames = {
  'en': 'English',
  'es': 'Español',
  'pt': 'Português',
  'fr': 'Français',
  'de': 'Deutsch',
  'it': 'Italiano',
  'ru': 'Русский',
  'hi': 'हिन्दी',
  'ar': 'العربية',
  'ja': '日本語',
  'ko': '한국어',
  'zh': '中文',
};

/// Normalizes a language code or language name to one of the canonical codes
/// in [kAudioLanguageIds] (or '' when unknown). Understands ISO 639-1,
/// ISO 639-2/B and /T codes and common English language names.
String canonicalAudioLanguage(String? raw) {
  final value = (raw ?? '').trim().toLowerCase();
  if (value.isEmpty) return '';
  final first = value.split(RegExp(r'[-_\s(]')).first;
  const map = <String, String>{
    'en': 'en', 'eng': 'en', 'english': 'en', 'inglés': 'en', 'ingles': 'en',
    'es': 'es', 'spa': 'es', 'esp': 'es', 'spanish': 'es', 'español': 'es', 'espanol': 'es', 'castellano': 'es', 'latino': 'es',
    'pt': 'pt', 'por': 'pt', 'portuguese': 'pt', 'português': 'pt', 'portugues': 'pt',
    'fr': 'fr', 'fra': 'fr', 'fre': 'fr', 'french': 'fr', 'français': 'fr', 'francais': 'fr',
    'de': 'de', 'deu': 'de', 'ger': 'de', 'german': 'de', 'deutsch': 'de',
    'it': 'it', 'ita': 'it', 'italian': 'it', 'italiano': 'it',
    'ru': 'ru', 'rus': 'ru', 'russian': 'ru', 'русский': 'ru',
    'hi': 'hi', 'hin': 'hi', 'hindi': 'hi',
    'ar': 'ar', 'ara': 'ar', 'arabic': 'ar',
    'ja': 'ja', 'jpn': 'ja', 'japanese': 'ja',
    'ko': 'ko', 'kor': 'ko', 'korean': 'ko',
    'zh': 'zh', 'zho': 'zh', 'chi': 'zh', 'chinese': 'zh', 'mandarin': 'zh',
  };
  return map[first] ?? map[value] ?? '';
}

/// True when [code] (a track language code or label) matches the preferred
/// language [preference]. `any` matches everything.
bool languageMatchesPreference(String preference, String? code) {
  if (preference == 'any') return true;
  final canonical = canonicalAudioLanguage(code);
  if (canonical.isEmpty) return false;
  return canonical == preference;
}

/// Human-readable language name for a preference/code, e.g. `es` → `Español`
/// (falling back to the raw value).
String audioLanguageDisplayName(String preference) {
  if (preference == 'any') return '';
  return kAudioLanguageNativeNames[preference] ?? preference;
}

const Map<String, List<String>> _hintKeywords = {
  'es': ['spanish', 'español', 'espanol', 'castellano', 'latino', 'latina', 'spa', 'esp'],
  'en': ['english', 'inglés', 'ingles', 'eng'],
  'pt': ['portuguese', 'português', 'portugues', 'dublado', 'por'],
  'fr': ['french', 'français', 'francais', 'fra', 'fre'],
  'de': ['german', 'deutsch', 'aleman', 'alemán', 'ger', 'deu'],
  'it': ['italian', 'italiano', 'ita'],
  'ru': ['russian', 'ruso', 'русский', 'rus'],
  'hi': ['hindi', 'hin'],
  'ar': ['arabic', 'árabe', 'arabe', 'ara'],
  'ja': ['japanese', 'japonés', 'japones', 'jpn'],
  'ko': ['korean', 'coreano', 'kor'],
  'zh': ['chinese', 'chino', 'mandarin', 'zho', 'chi'],
};

const List<String> _multiKeywords = ['multi', 'dual', 'multiaudio', 'multi-audio', 'multi audio', 'doble audio', 'dual audio', 'multilenguaje'];

String _candidateText(StreamCandidate c) => [
      c.name,
      c.title,
      c.description ?? '',
      c.fileName ?? '',
      c.qualityTag ?? '',
    ].join(' ').toLowerCase();

/// Canonical audio languages hinted at by a source's name/title/description
/// (e.g. "Español Latino", "Dual Audio", "MULTI"). Empty when nothing is hinted.
Set<String> candidateLanguageHints(StreamCandidate c) {
  final text = _candidateText(c);
  final out = <String>{};
  for (final entry in _hintKeywords.entries) {
    for (final kw in entry.value) {
      if (_containsToken(text, kw)) {
        out.add(entry.key);
        break;
      }
    }
  }
  return out;
}

bool candidateHasMultiAudioHint(StreamCandidate c) {
  final text = _candidateText(c);
  return _multiKeywords.any((kw) => _containsToken(text, kw));
}

bool _containsToken(String text, String token) {
  // Whole-token match so "es" doesn't match "test" but "spa" matches "spa-eng".
  final escaped = RegExp.escape(token);
  return RegExp('(^|[^a-z0-9])$escaped([^a-z0-9]|\$)').hasMatch(text);
}

/// True when a source advertises the preferred audio language (or multi/dual
/// audio, which includes it). Unknown sources return false (neutral).
bool candidateMatchesAudioLanguage(StreamCandidate c, String preference) {
  if (preference == 'any') return true;
  if (candidateHasMultiAudioHint(c)) return true;
  return candidateLanguageHints(c).contains(preference);
}

/// Short chip label for a source's language hints, e.g. `ES`, `EN · ES`, or
/// `Multi`; null when the source doesn't hint any language.
String? candidateLanguageLabel(StreamCandidate c, {required String multiLabel}) {
  if (candidateHasMultiAudioHint(c)) return multiLabel;
  final hints = candidateLanguageHints(c);
  if (hints.isEmpty) return null;
  const order = ['en', 'es', 'pt', 'fr', 'de', 'it', 'ru', 'hi', 'ar', 'ja', 'ko', 'zh'];
  final sorted = order.where(hints.contains).toList();
  return sorted.map((e) => e.toUpperCase()).join(' · ');
}

/// Human-readable size like `12.3 MB` or null.
String? formatStreamSize(int? bytes) {
  if (bytes == null || bytes <= 0) return null;
  if (bytes >= 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  if (bytes >= 1024) return '${(bytes / 1024).round()} KB';
  return '$bytes B';
}
