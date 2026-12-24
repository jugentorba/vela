/// Helpers for presenting the audio tracks returned by the platform player.
///
/// Platforms report language codes differently (Android/ExoPlayer: ISO 639-2
/// like `eng`/`spa`; AVFoundation: often ISO 639-1 like `en`/`es`), and labels
/// may be missing. These helpers turn both into stable, human-readable names.
library;

const Map<String, String> _languageNames = {
  'en': 'English', 'eng': 'English',
  'es': 'Spanish', 'spa': 'Spanish',
  'fr': 'French', 'fra': 'French', 'fre': 'French',
  'de': 'German', 'deu': 'German', 'ger': 'German',
  'it': 'Italian', 'ita': 'Italian',
  'pt': 'Portuguese', 'por': 'Portuguese',
  'ru': 'Russian', 'rus': 'Russian',
  'ja': 'Japanese', 'jpn': 'Japanese',
  'ko': 'Korean', 'kor': 'Korean',
  'zh': 'Chinese', 'zho': 'Chinese', 'chi': 'Chinese',
  'ar': 'Arabic', 'ara': 'Arabic',
  'hi': 'Hindi', 'hin': 'Hindi',
  'nl': 'Dutch', 'nld': 'Dutch', 'dut': 'Dutch',
  'pl': 'Polish', 'pol': 'Polish',
  'tr': 'Turkish', 'tur': 'Turkish',
  'uk': 'Ukrainian', 'ukr': 'Ukrainian',
  'sv': 'Swedish', 'swe': 'Swedish',
  'da': 'Danish', 'dan': 'Danish',
  'no': 'Norwegian', 'nor': 'Norwegian', 'nb': 'Norwegian', 'nn': 'Norwegian',
  'fi': 'Finnish', 'fin': 'Finnish',
  'el': 'Greek', 'ell': 'Greek', 'gre': 'Greek',
  'he': 'Hebrew', 'heb': 'Hebrew',
  'th': 'Thai', 'tha': 'Thai',
  'vi': 'Vietnamese', 'vie': 'Vietnamese',
  'id': 'Indonesian', 'ind': 'Indonesian',
  'ms': 'Malay', 'msa': 'Malay', 'may': 'Malay',
  'cs': 'Czech', 'ces': 'Czech', 'cze': 'Czech',
  'hu': 'Hungarian', 'hun': 'Hungarian',
  'ro': 'Romanian', 'ron': 'Romanian', 'rum': 'Romanian',
  'bg': 'Bulgarian', 'bul': 'Bulgarian',
  'hr': 'Croatian', 'hrv': 'Croatian',
  'sr': 'Serbian', 'srp': 'Serbian',
  'sk': 'Slovak', 'slk': 'Slovak', 'slo': 'Slovak',
  'sl': 'Slovenian', 'slv': 'Slovenian',
  'ta': 'Tamil', 'tam': 'Tamil',
  'te': 'Telugu', 'tel': 'Telugu',
  'ml': 'Malayalam', 'mal': 'Malayalam',
  'bn': 'Bengali', 'ben': 'Bengali',
  'ur': 'Urdu', 'urd': 'Urdu',
  'fa': 'Persian', 'fas': 'Persian', 'per': 'Persian',
};

/// Normalized language code (lowercase, region/script suffix stripped).
String normalizeLanguageCode(String? code) {
  final raw = (code ?? '').trim().toLowerCase();
  if (raw.isEmpty) return '';
  return raw.split(RegExp(r'[-_]')).first;
}

/// English display name for a language code, or null when the code is missing,
/// undetermined (`und`/`zxx`/`mul`) or not in the table.
String? audioLanguageName(String? code) {
  final norm = normalizeLanguageCode(code);
  if (norm.isEmpty || norm == 'und' || norm == 'zxx' || norm == 'mul' || norm == 'unknown') return null;
  return _languageNames[norm];
}

/// Friendly track label: language name first (stable across platforms), then
/// the platform label, then "Track N".
String audioTrackLabel({String? language, String? label, required int index}) {
  final lang = audioLanguageName(language);
  if (lang != null) return lang;
  final raw = (label ?? '').trim();
  if (raw.isNotEmpty) return raw;
  final norm = normalizeLanguageCode(language);
  if (norm.isNotEmpty && norm != 'und' && norm != 'zxx' && norm != 'mul') return norm.toUpperCase();
  return 'Track ${index + 1}';
}

/// Secondary details line (codec · channels · bitrate) or null when unknown.
String? audioTrackDetails({String? codec, int? channelCount, int? sampleRate, int? bitrate}) {
  final parts = <String>[];
  final c = (codec ?? '').trim();
  if (c.isNotEmpty) parts.add(c.toUpperCase());
  if (channelCount != null && channelCount > 0) {
    if (channelCount == 1) {
      parts.add('Mono');
    } else if (channelCount == 2) {
      parts.add('Stereo');
    } else {
      parts.add('$channelCount channels');
    }
  }
  if (bitrate != null && bitrate > 0) {
    parts.add('${(bitrate / 1000).round()} kbps');
  } else if (sampleRate != null && sampleRate > 0) {
    parts.add('${(sampleRate / 1000).toStringAsFixed(1)} kHz');
  }
  return parts.isEmpty ? null : parts.join(' · ');
}
