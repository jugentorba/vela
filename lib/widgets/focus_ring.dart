import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Draws an accent focus ring around [child] while the enclosing focusable
/// (an [InkWell] or custom [Focus]) has keyboard / DPAD focus.
///
/// Place it directly inside an [InkWell]'s `child`: `Focus.of(context)`
/// resolves to the InkWell's focus node and rebuilds when focus changes.
/// A [DecoratedBox] is used instead of a decorated Container because Container
/// adds a border's width as layout padding; DecoratedBox paints the outline
/// inside the child's bounds, so the ring never changes layout or size.
class VelaFocusRing extends StatelessWidget {
  const VelaFocusRing({super.key, required this.borderRadius, required this.child});

  final BorderRadius borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final focused = Focus.of(context).hasFocus;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: focused ? 1 : 0),
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      builder: (context, t, child) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: Border.all(
            color: Color.lerp(Colors.transparent, VelaColors.accent, t)!,
            width: 2,
          ),
        ),
        child: child,
      ),
      child: child,
    );
  }
}
