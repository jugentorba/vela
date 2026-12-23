import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class CustomizeScreen extends StatelessWidget {
  const CustomizeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final sections = state.homeSections;
    final settings = state.settings;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  GlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onDark: false,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('Customize home', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 40),
                buildDefaultDragHandles: false,
                itemCount: sections.length,
                onReorderItem: (oldIndex, newIndex) => state.reorderHomeSections(oldIndex, newIndex),
                header: _Header(
                  settings: settings,
                  onToggleHero: (v) => state.setShowHeroSpotlight(v),
                  onPosterScale: (v) => state.setPosterScale(v),
                ),
                footer: _Footer(onReset: () => state.resetHomeCustomization()),
                itemBuilder: (context, index) {
                  final section = sections[index];
                  return _SectionTile(
                    key: ValueKey(section.id),
                    index: index,
                    section: section,
                    onVisible: (v) => state.setHomeSectionVisible(section.id, v),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.settings, required this.onToggleHero, required this.onPosterScale});

  final AppSettings settings;
  final ValueChanged<bool> onToggleHero;
  final ValueChanged<double> onPosterScale;

  static const _scales = [(0.85, 'Small'), (1.0, 'Medium'), (1.2, 'Large')];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('Home appearance'),
        _Panel(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hero spotlight', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                        SizedBox(height: 3),
                        Text(
                          'The big banner at the top of Home. Turn it off for a poster-only layout.',
                          style: TextStyle(fontSize: 12, height: 1.4, color: VelaColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch(value: settings.showHeroSpotlight, onChanged: onToggleHero),
                ],
              ),
            ),
            const Divider(height: 1, indent: 14, endIndent: 14, color: VelaColors.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 13, 16, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Poster size', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  const Text(
                    'How large posters appear in Home rows.',
                    style: TextStyle(fontSize: 12, height: 1.4, color: VelaColors.muted),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final (value, label) in _scales) ...[
                        Expanded(
                          child: _PillChoice(
                            label: label,
                            selected: (settings.posterScale - value).abs() < 0.03,
                            onTap: () => onPosterScale(value),
                          ),
                        ),
                        if (label != 'Large') const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const _SectionLabel('Sections on Home'),
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(
            'Hold the handle to drag sections into the order you want. Use the switch to show or hide a section.',
            style: TextStyle(fontSize: 12.5, height: 1.45, color: VelaColors.muted),
          ),
        ),
      ],
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({
    super.key,
    required this.index,
    required this.section,
    required this.onVisible,
  });

  final int index;
  final HomeSectionInfo section;
  final ValueChanged<bool> onVisible;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white.withValues(alpha: section.visible ? 0.045 : 0.02),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.07)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.drag_indicator_rounded, size: 22, color: VelaColors.faint),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Opacity(
                  opacity: section.visible ? 1 : 0.5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(section.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                    ],
                  ),
                ),
              ),
              Switch(value: section.visible, onChanged: onVisible),
            ],
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GhostButton(
            label: 'Reset to defaults',
            icon: Icons.restart_alt_rounded,
            onTap: onReset,
          ),
          const SizedBox(height: 12),
          const Text(
            'Catalog rows come only from addons you added. Hidden sections can be shown again at any time.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, height: 1.45, color: VelaColors.faint),
          ),
        ],
      ),
    );
  }
}

class _PillChoice extends StatelessWidget {
  const _PillChoice({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? VelaColors.accent : Colors.white.withValues(alpha: 0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(100),
        side: BorderSide(color: selected ? VelaColors.accent : Colors.white.withValues(alpha: 0.08)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? const Color(0xFF1B0A04) : VelaColors.textDim,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.035),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.07)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.6, color: VelaColors.faint),
      ),
    );
  }
}
