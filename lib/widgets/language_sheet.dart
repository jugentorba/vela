import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/app_state.dart';
import '../theme.dart';

Future<void> showLanguageSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _LanguageSheet(),
  );
}

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final l = AppL10n.of(context);
    final current = state.settings.language;
    final options = <(String, String, String)>[
      ('system', l.languageSystem, l.languageSystemDesc),
      ('en', l.languageEnglish, l.languageEnDesc),
      ('es', l.languageSpanish, l.languageEsDesc),
    ];
    return Container(
      key: const Key('language-sheet'),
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
                child: Text(l.languageSheetTitle, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: VelaColors.text)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 4, 2, 12),
                child: Text(l.languageSheetSubtitle, style: TextStyle(fontSize: 12.5, height: 1.4, color: VelaColors.muted)),
              ),
              for (final (id, label, description) in options) ...[
                _LanguageOption(
                  key: ValueKey('language-option-$id'),
                  label: label,
                  description: description,
                  selected: id == current,
                  onTap: () {
                    final appState = context.read<AppState>();
                    Navigator.of(context).pop();
                    appState.setLanguage(id);
                  },
                ),
                const SizedBox(height: 8),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
                child: Text(l.languageSheetNote, style: TextStyle(fontSize: 11.5, height: 1.45, color: VelaColors.faint)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({super.key, required this.label, required this.description, required this.selected, required this.onTap});

  final String label;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
              Icon(Icons.language_rounded, size: 22, color: selected ? VelaColors.accent2 : VelaColors.muted),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: TextStyle(fontSize: 14.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w600, color: VelaColors.text)),
                    const SizedBox(height: 2),
                    Text(description, style: TextStyle(fontSize: 11.5, height: 1.35, color: VelaColors.muted)),
                  ],
                ),
              ),
              if (selected) Icon(Icons.check_circle_rounded, size: 22, color: VelaColors.accent) else Icon(Icons.circle_outlined, size: 22, color: VelaColors.faint),
            ],
          ),
        ),
      ),
    );
  }
}
