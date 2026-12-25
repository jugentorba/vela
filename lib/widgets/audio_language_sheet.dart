import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/language_hints.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';

Future<void> showAudioLanguageSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AudioLanguageSheet(),
  );
}

class _AudioLanguageSheet extends StatelessWidget {
  const _AudioLanguageSheet();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final l = AppL10n.of(context);
    final current = state.settings.audioLanguage;
    return Container(
      key: const Key('audio-language-sheet'),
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
                child: Text(l.settingsAudioLanguage, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: VelaColors.text)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 4, 2, 12),
                child: Text(l.settingsAudioLanguageBody, style: TextStyle(fontSize: 12.5, height: 1.4, color: VelaColors.muted)),
              ),
              _option(
                context,
                id: 'any',
                label: l.audioLanguageAny,
                selected: current == 'any',
              ),
              for (final id in kAudioLanguageIds)
                if (id != 'any')
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _option(
                      context,
                      id: id,
                      label: kAudioLanguageNativeNames[id] ?? id,
                      selected: current == id,
                    ),
                  ),
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 12, 2, 0),
                child: Text(l.audioLanguageSheetNote, style: TextStyle(fontSize: 11.5, height: 1.45, color: VelaColors.faint)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(BuildContext context, {required String id, required String label, required bool selected}) {
    return Material(
      color: selected ? VelaColors.accent.withValues(alpha: 0.12) : VelaColors.tint(0.035),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? VelaColors.accent.withValues(alpha: 0.55) : VelaColors.tint(0.06)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('audio-language-option-$id'),
        onTap: () {
          final appState = context.read<AppState>();
          Navigator.of(context).pop();
          appState.setAudioLanguage(id);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(id == 'any' ? Icons.translate_rounded : Icons.record_voice_over_outlined, size: 21, color: selected ? VelaColors.accent2 : VelaColors.muted),
              const SizedBox(width: 13),
              Expanded(
                child: Text(label, style: TextStyle(fontSize: 14.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w600, color: VelaColors.text)),
              ),
              if (selected) Icon(Icons.check_circle_rounded, size: 22, color: VelaColors.accent) else Icon(Icons.circle_outlined, size: 22, color: VelaColors.faint),
            ],
          ),
        ),
      ),
    );
  }
}
