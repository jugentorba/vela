import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';

/// WCAG 2.x relative luminance of an opaque colour.
double relativeLuminance(Color color) {
  double channel(double c) => c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(color.r) + 0.7152 * channel(color.g) + 0.0722 * channel(color.b);
}

/// WCAG contrast ratio between two opaque colours (1.0 – 21.0).
double contrastRatio(Color a, Color b) {
  final la = relativeLuminance(a);
  final lb = relativeLuminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

/// Screen-reader label for a poster card: title, type, year and watch
/// progress when relevant. Purely data-driven so it can be unit tested.
String posterSemanticsLabel(MediaItem item, {double? progress, String? badge}) {
  final parts = <String>[];
  final name = item.name.trim();
  if (name.isNotEmpty) parts.add(name);
  final type = item.type == 'series' ? 'Series' : 'Movie';
  parts.add(type);
  final year = (item.releaseInfo ?? '').trim();
  if (year.isNotEmpty) parts.add(year);
  final rating = item.imdbRating;
  if (rating != null && rating > 0) parts.add('Rated ${rating.toStringAsFixed(1)}');
  if (badge != null && badge.trim().isNotEmpty) parts.add(badge.trim());
  if (progress != null && progress > 0) {
    final pct = (progress.clamp(0.0, 1.0) * 100).round();
    parts.add('$pct% watched');
  }
  return parts.join(', ');
}
