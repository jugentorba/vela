import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../theme.dart';

Future<void> showThemeSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _ThemeSheet(),
  );
}

class _ThemeOption {
  final VelaThemeMode mode;
  final List<Color> preview;
  const _ThemeOption(this.mode, this.preview);
}

String _themeDescription(AppL10n l, VelaThemeMode mode) {
  switch (mode) {
    case VelaThemeMode.dark:
      return l.themeDescDark;
    case VelaThemeMode.amoled:
      return l.themeDescAmoled;
    case VelaThemeMode.light:
      return l.themeDescLight;
  }
}

const _options = [
  _ThemeOption(VelaThemeMode.dark, [Color(0xFF14161D), Color(0xFF0A0B10), Color(0xFFF4EEE6)]),
  _ThemeOption(VelaThemeMode.amoled, [Color(0xFF000000), Color(0xFF0B0B0F), Color(0xFFF7F3EE)]),
  _ThemeOption(VelaThemeMode.light, [Color(0xFFFFFFFF), Color(0xFFF5F2ED), Color(0xFF1A1B22)]),
];

class _ThemeSheet extends StatelessWidget {
  const _ThemeSheet();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final current = state.settings.theme;
    final l = AppL10n.of(context);
    return Container(
      key: const Key('theme-sheet'),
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(l.themeTitle, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: VelaColors.text)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 4, 2, 16),
                child: Text(
                  l.themeSubtitle,
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: VelaColors.muted),
                ),
              ),
              for (final option in _options) ...[
                _ThemeOptionTile(
                  key: ValueKey('theme-option-${option.mode.id}'),
                  option: option,
                  selected: option.mode.id == current,
                  onTap: () {
                    final appState = context.read<AppState>();
                    Navigator.of(context).pop();
                    appState.setTheme(option.mode.id);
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

class _ThemeOptionTile extends StatelessWidget {
  const _ThemeOptionTile({super.key, required this.option, required this.selected, required this.onTap});

  final _ThemeOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    return Material(
      color: selected ? VelaColors.accent.withValues(alpha: 0.12) : VelaColors.tint(0.035),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? VelaColors.accent.withValues(alpha: 0.55) : VelaColors.tint(0.06)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: VelaColors.tint(0.14)),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [option.preview[0], option.preview[1]],
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.play_arrow_rounded, size: 21, color: option.preview[2]),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(option.mode.label, style: TextStyle(fontSize: 14.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w600, color: VelaColors.text)),
                    const SizedBox(height: 2),
                    Text(_themeDescription(l, option.mode), style: TextStyle(fontSize: 11.5, height: 1.35, color: VelaColors.muted)),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, size: 22, color: VelaColors.accent)
              else
                Icon(Icons.circle_outlined, size: 22, color: VelaColors.faint),
            ],
          ),
        ),
      ),
    );
  }
}
