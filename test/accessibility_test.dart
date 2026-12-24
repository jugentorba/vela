import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vela/core/accessibility.dart';
import 'package:vela/models/models.dart';
import 'package:vela/theme.dart';

void main() {
  tearDown(() {
    VelaColors.applyTheme('dark');
    VelaColors.applyAccent('ember');
  });

  test('contrastRatio computes WCAG 2.x ratios for black, white and greys', () {
    expect(contrastRatio(Colors.black, Colors.white), closeTo(21.0, 0.01));
    expect(contrastRatio(Colors.white, Colors.black), closeTo(21.0, 0.01));
    expect(contrastRatio(Colors.white, Colors.white), closeTo(1.0, 0.001));
    expect(contrastRatio(Colors.black, Colors.black), closeTo(1.0, 0.001));
    // #767676 on white is the classic 4.54:1 grey.
    expect(contrastRatio(const Color(0xFF767676), Colors.white), closeTo(4.54, 0.03));
    expect(relativeLuminance(Colors.white), closeTo(1.0, 0.001));
    expect(relativeLuminance(Colors.black), closeTo(0.0, 0.001));
  });

  test('all three themes keep every text tier at WCAG AA (>=4.5) on bg, surface and surface2', () {
    for (final mode in ['dark', 'amoled', 'light']) {
      VelaColors.applyTheme(mode);
      final backgrounds = {'bg': VelaColors.bg, 'surface': VelaColors.surface, 'surface2': VelaColors.surface2};
      for (final bg in backgrounds.entries) {
        final tiers = {'text': VelaColors.text, 'textDim': VelaColors.textDim, 'muted': VelaColors.muted, 'faint': VelaColors.faint};
        for (final tier in tiers.entries) {
          final ratio = contrastRatio(tier.value, bg.value);
          expect(ratio, greaterThanOrEqualTo(4.5), reason: '$mode ${tier.key} on ${bg.key} = ${ratio.toStringAsFixed(2)}');
        }
      }
    }
  });

  test('accent text and accent labels stay readable (>=4.5) for every theme and accent preset', () {
    for (final mode in ['dark', 'amoled', 'light']) {
      VelaColors.applyTheme(mode);
      for (final accent in kAccentPresets) {
        VelaColors.applyAccent(accent.id);
        for (final bg in {'bg': VelaColors.bg, 'surface': VelaColors.surface}.entries) {
          final textRatio = contrastRatio(VelaColors.accentText, bg.value);
          final labelRatio = contrastRatio(VelaColors.accent2, bg.value);
          expect(textRatio, greaterThanOrEqualTo(4.5), reason: '$mode/${accent.id} accentText on ${bg.key} = ${textRatio.toStringAsFixed(2)}');
          expect(labelRatio, greaterThanOrEqualTo(4.5), reason: '$mode/${accent.id} accent2 on ${bg.key} = ${labelRatio.toStringAsFixed(2)}');
        }
      }
    }
  });

  test('poster semantics labels describe title, type, year, rating, badge and progress', () {
    const movie = MediaItem(id: 'm1', type: 'movie', name: 'The Quiet Orbit', releaseInfo: '2024', imdbRating: 8.1);
    expect(posterSemanticsLabel(movie), 'The Quiet Orbit, Movie, 2024, Rated 8.1');

    const series = MediaItem(id: 's1', type: 'series', name: '  Vela Test Show  ', releaseInfo: '2026');
    expect(posterSemanticsLabel(series, progress: 0.416), 'Vela Test Show, Series, 2026, 42% watched');

    const orphan = MediaItem(id: 'x', type: 'movie', name: 'Orphan');
    expect(posterSemanticsLabel(orphan, badge: '4K', progress: 0), 'Orphan, Movie, 4K');
    expect(posterSemanticsLabel(const MediaItem(id: 'x', type: 'movie', name: '')), 'Movie');
    expect(posterSemanticsLabel(orphan, progress: 1.0), 'Orphan, Movie, 100% watched');
  });
}
