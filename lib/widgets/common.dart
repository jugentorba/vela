import 'package:material_ui/material_ui.dart';

import '../core/accessibility.dart';
import '../models/models.dart';
import '../theme.dart';

class VelaLogo extends StatelessWidget {
  const VelaLogo({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.31),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [VelaColors.accent2, VelaColors.accent],
        ),
        boxShadow: [
          BoxShadow(
            color: VelaColors.accent.withValues(alpha: 0.32),
            blurRadius: size * 0.55,
            offset: Offset(0, size * 0.16),
          ),
        ],
      ),
      child: Icon(
        Icons.play_arrow_rounded,
        color: const Color(0xFF1A0B05),
        size: size * 0.62,
      ),
    );
  }
}

class VelaWordmark extends StatelessWidget {
  const VelaWordmark({super.key, this.logoSize = 30, this.fontSize = 20});

  final double logoSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        VelaLogo(size: logoSize),
        const SizedBox(width: 9),
        Flexible(
          child: Text(
            'Vela',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: VelaColors.text,
            ),
          ),
        ),
      ],
    );
  }
}

class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 40,
    this.iconSize = 20,
    this.onDark = true,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final double iconSize;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: onDark ? const Color(0x7313131D) : VelaColors.surface2,
      shape: CircleBorder(side: BorderSide(color: onDark ? Colors.white.withValues(alpha: 0.14) : VelaColors.tint(0.14))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: iconSize, color: onDark ? Colors.white : VelaColors.text),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.loading = false,
    this.height = 56,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool loading;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(colors: [VelaColors.accent2, VelaColors.accent]),
            boxShadow: [
              BoxShadow(
                color: VelaColors.accent.withValues(alpha: 0.30),
                blurRadius: 26,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: Color(0xFF1B0A04)),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 19, color: const Color(0xFF1B0A04)),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF1B0A04),
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.height = 48,
    this.filled = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final double height;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? VelaColors.text : (VelaColors.isLight ? VelaColors.surface2 : const Color(0x8014141C)),
      shape: StadiumBorder(side: BorderSide(color: VelaColors.tint(filled ? 0 : 0.16))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 19, color: filled ? VelaColors.bg : VelaColors.text),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: filled ? VelaColors.bg : VelaColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AddonLetterBadge extends StatelessWidget {
  const AddonLetterBadge({super.key, required this.name, this.size = 38});

  final String name;
  final double size;

  static const _palettes = [
    [Color(0xFFFF8A5C), Color(0xFFC2402B)],
    [Color(0xFF6AA9FF), Color(0xFF244E9E)],
    [Color(0xFF8BE0A8), Color(0xFF2B7D52)],
    [Color(0xFFFFD27A), Color(0xFFB5762A)],
    [Color(0xFF9F8CFF), Color(0xFF4D3AA8)],
    [Color(0xFFFF7DA8), Color(0xFFA83263)],
  ];

  static List<Color> paletteFor(String name) {
    final sum = name.codeUnits.fold<int>(0, (a, b) => a + b);
    return _palettes[sum % _palettes.length];
  }

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final colors = paletteFor(name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing, this.onTrailing});

  final String title;
  final String? trailing;
  final VoidCallback? onTrailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: VelaColors.text),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (trailing != null)
            GestureDetector(
              onTap: onTrailing,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  trailing!,
                  style: TextStyle(fontSize: 12.5, color: VelaColors.accent2, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class GlowBackdrop extends StatelessWidget {
  const GlowBackdrop({super.key, this.intensity = 1});

  final double intensity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -150,
            right: -130,
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: VelaColors.accent.withValues(alpha: 0.28 * intensity),
              ),
            ),
          ),
          Positioned(
            bottom: -160,
            left: -130,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF3D6BFF).withValues(alpha: 0.16 * intensity),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Abstract artwork used when a source does not provide a poster.
class PosterArtPainter extends CustomPainter {
  PosterArtPainter({required this.seed});

  final String seed;

  static const _palettes = [
    [Color(0xFF3B1F33), Color(0xFF7A3A46), Color(0xFFD98A5C)],
    [Color(0xFF12333B), Color(0xFF1F4E5A), Color(0xFF7BE0D0)],
    [Color(0xFF4C2A12), Color(0xFF8A4A20), Color(0xFFFFD27A)],
    [Color(0xFF2A2350), Color(0xFF473A86), Color(0xFF9F8CFF)],
    [Color(0xFF401C26), Color(0xFF7E3140), Color(0xFFFF7D6B)],
    [Color(0xFF17324E), Color(0xFF275681), Color(0xFF8FD0FF)],
    [Color(0xFF27351B), Color(0xFF4A6B30), Color(0xFFC9F27A)],
    [Color(0xFF4A1E3E), Color(0xFF8A376F), Color(0xFFFFA2D2)],
    [Color(0xFF1B2238), Color(0xFF2F3E66), Color(0xFFE0B36A)],
    [Color(0xFF0F2E2B), Color(0xFF1F5C50), Color(0xFFF2C46B)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final sum = seed.codeUnits.fold<int>(0, (a, b) => a + b);
    final palette = _palettes[sum % _palettes.length];
    final rect = Offset.zero & size;
    final bg = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [palette[0], palette[1], palette[2]],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    // Soft lens glow.
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [Colors.white.withValues(alpha: 0.26), Colors.white.withValues(alpha: 0.0)],
      ).createShader(Rect.fromCircle(center: Offset(size.width * 0.72, size.height * 0.24), radius: size.width * 0.55));
    canvas.drawCircle(Offset(size.width * 0.72, size.height * 0.24), size.width * 0.55, glow);

    // Ring.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.16);
    canvas.drawCircle(Offset(size.width * 0.72, size.height * 0.32), size.width * 0.36, ring);

    // Foreground ridge.
    final ridge = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.82)
      ..lineTo(size.width * 0.24, size.height * 0.66)
      ..lineTo(size.width * 0.42, size.height * 0.79)
      ..lineTo(size.width * 0.61, size.height * 0.50)
      ..lineTo(size.width * 0.80, size.height * 0.74)
      ..lineTo(size.width, size.height * 0.60)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(ridge, Paint()..color = const Color(0xFF0B0C12).withValues(alpha: 0.72));

    // Darker back ridge.
    final ridge2 = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.90)
      ..lineTo(size.width * 0.30, size.height * 0.74)
      ..lineTo(size.width * 0.52, size.height * 0.88)
      ..lineTo(size.width * 0.74, size.height * 0.62)
      ..lineTo(size.width, size.height * 0.80)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(ridge2, Paint()..color = const Color(0xFF08090D).withValues(alpha: 0.55));
  }

  @override
  bool shouldRepaint(covariant PosterArtPainter oldDelegate) => oldDelegate.seed != seed;
}

class PosterCard extends StatelessWidget {
  const PosterCard({
    super.key,
    required this.item,
    required this.onTap,
    this.width = 112,
    this.height = 158,
    this.progress,
    this.badge,
  });

  final MediaItem item;
  final VoidCallback onTap;
  final double width;
  final double height;
  final double? progress;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final poster = item.poster;
    // Screen readers get one descriptive label instead of the noisy children.
    final semanticsLabel = posterSemanticsLabel(item, progress: progress, badge: badge);
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 22, offset: const Offset(0, 8)),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: PosterArtPainter(seed: item.key)),
                    if (poster != null && poster.isNotEmpty)
                      Image.network(
                        poster,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        frameBuilder: (context, child, frame, wasSync) => AnimatedOpacity(
                          opacity: wasSync || frame != null ? 1 : 0,
                          duration: const Duration(milliseconds: 240),
                          child: child,
                        ),
                      ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.transparent, Colors.black.withValues(alpha: 0.78)],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                      ),
                    ),
                    if (badge != null)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.62),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge!,
                            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: VelaColors.text, letterSpacing: 0.3),
                          ),
                        ),
                      ),
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: progress != null ? 12 : 9,
                      child: Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: (11.5 * (width / 112).clamp(0.88, 1.16)).toDouble(),
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          color: Colors.white,
                          shadows: const [Shadow(color: Colors.black, blurRadius: 6)],
                        ),
                      ),
                    ),
                    if (progress != null && progress! > 0)
                      Positioned(
                        left: 9,
                        right: 9,
                        bottom: 5,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: progress!.clamp(0.0, 1.0),
                            minHeight: 3,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            valueColor: AlwaysStoppedAnimation(VelaColors.accent),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 30, vertical: compact ? 28 : 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: VelaColors.accent.withValues(alpha: 0.10),
              border: Border.all(color: VelaColors.accent.withValues(alpha: 0.25)),
            ),
            child: Icon(icon, color: VelaColors.accent2, size: 32),
          ),
          const SizedBox(height: 20),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center, style: velaMutedStyle.copyWith(fontSize: 13.5)),
          if (actionLabel != null) ...[
            const SizedBox(height: 22),
            PrimaryButton(label: actionLabel!, onTap: onAction, icon: Icons.add_rounded, height: 50),
          ],
        ],
      ),
    );
  }
}

void showVelaSnack(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
