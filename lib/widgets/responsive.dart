import 'package:material_ui/material_ui.dart';

/// Layout + accessibility helpers shared by the responsive UI.
class VelaLayout {
  /// Window width at which the bottom navigation bar switches to a side rail.
  static const double railBreakpoint = 840;

  /// Shortest-side threshold treated as a tablet.
  static const double tabletBreakpoint = 600;

  static const double maxContentWidth = 1200;
  static const double maxSettingsWidth = 820;
  static const double maxLiveWidth = 1000;
  static const double maxFormWidth = 500;
  static const double maxLegalWidth = 760;

  static bool useNavRail(double width) => width >= railBreakpoint;

  static bool isTablet(Size size) => size.shortestSide >= tabletBreakpoint;

  /// Column count for poster grids: 3 on phones, more on tablets/windows.
  static int posterColumns(
    double availableWidth, {
    double spacing = 10,
    double targetCardWidth = 112,
    int min = 3,
    int max = 8,
  }) {
    if (availableWidth <= 0) return min;
    final count = ((availableWidth + spacing) / (targetCardWidth + spacing)).floor();
    return count.clamp(min, max);
  }
}

/// Centers [child] and caps its width on tablets and wide windows.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({
    super.key,
    required this.child,
    this.maxWidth = VelaLayout.maxContentWidth,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final double maxWidth;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Keeps system text scaling useful (90%–150%) so fixed-height controls stay
/// readable without breaking layouts at extreme accessibility sizes.
TextScaler clampVelaTextScaler(TextScaler scaler) => scaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.5);

/// Keeps page content at a sane minimum width during transient window resizes
/// (for example the brief tiny-size layout callbacks iOS delivers while
/// rotating between portrait and landscape). Content is laid out at
/// [minWidth] and clipped to the real window instead of squeezing fixed rows
/// into a few pixels and overflowing.
class MinWindowWidth extends StatelessWidget {
  const MinWindowWidth({super.key, required this.child, this.minWidth = 320});

  final Widget child;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth || constraints.maxWidth >= minWidth) return child;
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: minWidth,
            maxWidth: minWidth,
            child: child,
          ),
        );
      },
    );
  }
}
