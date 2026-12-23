import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';

Future<void> showAccentColorSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AccentColorSheet(),
  );
}

class _AccentColorSheet extends StatelessWidget {
  const _AccentColorSheet();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final current = state.settings.accent;
    return Container(
      decoration: const BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                decoration: BoxDecoration(color: const Color(0xFF3A3B46), borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 18),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 2),
              child: Text('Accent color', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
            ),
            const SizedBox(height: 4),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                'Used for buttons, highlights, focus states and the TV guide now line across the app.',
                style: TextStyle(fontSize: 12.5, height: 1.4, color: VelaColors.muted),
              ),
            ),
            const SizedBox(height: 16),
            for (final preset in kAccentPresets) ...[
              _AccentOption(
                preset: preset,
                selected: preset.id == current,
                onTap: () {
                  final appState = context.read<AppState>();
                  Navigator.of(context).pop();
                  appState.setAccent(preset.id);
                },
              ),
              const SizedBox(height: 8),
            ],
          ],
          ),
        ),
      ),
    );
  }
}

class _AccentOption extends StatelessWidget {
  const _AccentOption({required this.preset, required this.selected, required this.onTap});

  final VelaAccent preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? VelaColors.accent.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.035),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? VelaColors.accent.withValues(alpha: 0.55) : Colors.white.withValues(alpha: 0.06)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [preset.secondary, preset.primary],
                  ),
                  boxShadow: [
                    BoxShadow(color: preset.primary.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4)),
                  ],
                ),
                child: const Icon(Icons.play_arrow_rounded, size: 19, color: Color(0xFF1A0B05)),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  preset.name,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: VelaColors.text,
                  ),
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, size: 22, color: preset.primary)
              else
                const Icon(Icons.circle_outlined, size: 22, color: VelaColors.faint),
            ],
          ),
        ),
      ),
    );
  }
}
