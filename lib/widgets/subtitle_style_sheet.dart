import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/subtitle_style.dart';
import '../state/app_state.dart';
import '../theme.dart';

Future<void> showSubtitleStyleSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _SubtitleStyleSheet(),
  );
}

class _SubtitleStyleSheet extends StatelessWidget {
  const _SubtitleStyleSheet();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final style = SubtitleStyle.fromSettings(state.settings);
    return Container(
      key: const Key('subtitle-style-sheet'),
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(color: VelaColors.tint(0.2), borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 18),
              Text('Subtitle appearance', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: VelaColors.text)),
              const SizedBox(height: 4),
              Text(
                'Used for subtitles rendered by Vela in the player. Saved with your settings and synced across devices.',
                style: TextStyle(fontSize: 12.5, height: 1.4, color: VelaColors.muted),
              ),
              const SizedBox(height: 16),
              // Live preview on a dark "video" backdrop.
              Container(
                key: const Key('subtitle-style-preview'),
                height: 118,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: VelaColors.tint(0.08)),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF151823), Color(0xFF252B3D), Color(0xFF3A2A2A)],
                  ),
                ),
                alignment: Alignment.bottomCenter,
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
                child: Container(
                  key: const Key('subtitle-preview-box'),
                  padding: EdgeInsets.symmetric(horizontal: style.padH(), vertical: style.padV()),
                  decoration: style.backgroundOpacity > 0
                      ? BoxDecoration(
                          color: Colors.black.withValues(alpha: style.backgroundOpacity),
                          borderRadius: BorderRadius.circular(8),
                        )
                      : null,
                  child: Text(
                    'The quick brown fox jumps over the lazy dog.',
                    key: const Key('subtitle-preview-text'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: style.textColor,
                      fontSize: style.fontSize(),
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      shadows: style.needsShadow ? const [Shadow(color: Colors.black, blurRadius: 4)] : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _SectionTitle('Text size'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final size in SubtitleSize.values)
                    _OptionChip(
                      key: ValueKey('subtitle-size-${size.id}'),
                      label: size.label,
                      selected: style.size == size,
                      onTap: () => unawaited(context.read<AppState>().setSubtitleSize(size.id)),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              _SectionTitle('Background'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final bg in SubtitleBackground.values)
                    _OptionChip(
                      key: ValueKey('subtitle-bg-${bg.id}'),
                      label: bg.label,
                      selected: style.background == bg,
                      onTap: () => unawaited(context.read<AppState>().setSubtitleBackground(bg.id)),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              _SectionTitle('Text color'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final color in SubtitleColor.values)
                    _OptionChip(
                      key: ValueKey('subtitle-color-${color.id}'),
                      label: color.label,
                      dot: color.color,
                      selected: style.color == color,
                      onTap: () => unawaited(context.read<AppState>().setSubtitleColor(color.id)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 2),
      child: Text(label.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: VelaColors.faint)),
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({super.key, required this.label, required this.selected, required this.onTap, this.dot});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? VelaColors.onAccent : VelaColors.textDim;
    return Material(
      color: selected ? VelaColors.accent : VelaColors.tint(0.05),
      shape: StadiumBorder(side: BorderSide(color: selected ? VelaColors.accent : VelaColors.tint(0.09))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dot != null) ...[
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dot,
                    border: Border.all(color: selected ? VelaColors.onAccent : Colors.black.withValues(alpha: 0.35)),
                  ),
                ),
                const SizedBox(width: 7),
              ],
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}
