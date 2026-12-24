import 'package:material_ui/material_ui.dart';

import '../models/models.dart';

/// Text size options for subtitles rendered by Vela in the player.
enum SubtitleSize {
  small('small', 'Small', 0.8),
  medium('medium', 'Medium', 1.0),
  large('large', 'Large', 1.25),
  xlarge('xlarge', 'Extra large', 1.5);

  final String id;
  final String label;
  final double scale;
  const SubtitleSize(this.id, this.label, this.scale);

  static const ids = ['small', 'medium', 'large', 'xlarge'];

  static SubtitleSize fromId(String? id) => values.firstWhere((s) => s.id == id, orElse: () => SubtitleSize.medium);
}

/// Background pill opacity behind subtitle cues.
enum SubtitleBackground {
  off('off', 'Off', 0.0),
  low('low', 'Subtle', 0.35),
  medium('medium', 'Medium', 0.62),
  high('high', 'Strong', 0.85);

  final String id;
  final String label;
  final double opacity;
  const SubtitleBackground(this.id, this.label, this.opacity);

  static const ids = ['off', 'low', 'medium', 'high'];

  static SubtitleBackground fromId(String? id) => values.firstWhere((b) => b.id == id, orElse: () => SubtitleBackground.medium);
}

/// Subtitle text colours chosen for contrast on video.
enum SubtitleColor {
  white('white', 'White', Color(0xFFFFFFFF)),
  yellow('yellow', 'Yellow', Color(0xFFFFE082)),
  green('green', 'Green', Color(0xFFB9F6CA));

  final String id;
  final String label;
  final Color color;
  const SubtitleColor(this.id, this.label, this.color);

  static const ids = ['white', 'yellow', 'green'];

  static SubtitleColor fromId(String? id) => values.firstWhere((c) => c.id == id, orElse: () => SubtitleColor.white);
}

/// Resolved subtitle appearance used by the player and the settings preview.
class SubtitleStyle {
  final SubtitleSize size;
  final SubtitleBackground background;
  final SubtitleColor color;

  const SubtitleStyle({
    this.size = SubtitleSize.medium,
    this.background = SubtitleBackground.medium,
    this.color = SubtitleColor.white,
  });

  factory SubtitleStyle.fromSettings(AppSettings settings) => SubtitleStyle(
        size: SubtitleSize.fromId(settings.subtitleSize),
        background: SubtitleBackground.fromId(settings.subtitleBackground),
        color: SubtitleColor.fromId(settings.subtitleColor),
      );

  double get fontScale => size.scale;
  double get backgroundOpacity => background.opacity;
  Color get textColor => color.color;

  /// Font size for a base (Medium) size in logical pixels.
  double fontSize({double base = 18}) => base * size.scale;

  /// Horizontal/vertical padding of the subtitle pill, scaled with the text.
  double padH({double base = 12}) => base * size.scale;
  double padV({double base = 6}) => base * size.scale;

  /// Drop shadow is only needed when the background pill doesn't carry the
  /// contrast (Off / Subtle).
  bool get needsShadow => backgroundOpacity < 0.5;

  SubtitleStyle copyWith({SubtitleSize? size, SubtitleBackground? background, SubtitleColor? color}) => SubtitleStyle(
        size: size ?? this.size,
        background: background ?? this.background,
        color: color ?? this.color,
      );
}
