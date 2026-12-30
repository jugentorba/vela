import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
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
    final l = AppL10n.of(context);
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
                    tooltip: l.commonBack,
                    onDark: false,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(l.cusTitle, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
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
    final l = AppL10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(l.cusHomeAppearance),
        _Panel(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.cusHero, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                        SizedBox(height: 3),
                        Text(
                          l.cusHeroDesc,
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
            Divider(height: 1, indent: 14, endIndent: 14, color: VelaColors.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 13, 16, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.cusPosterSize, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(
                    l.cusPosterSizeDesc,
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
        _SectionLabel(l.cusSections),
        Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(
            l.cusDragHint,
            style: TextStyle(fontSize: 12.5, height: 1.45, color: VelaColors.muted),
          ),
        ),
      ],
    );
  }
}

String _homeSectionTitle(AppL10n l, HomeSectionInfo section) {
  if (section.isContinue) return l.homeContinueWatching;
  if (section.isLibrary) return l.homeYourLibrary;
  if (section.isLocal) return l.settingsLocalFiles;
  return section.title;
}

String _homeSectionSubtitle(AppL10n l, HomeSectionInfo section) {
  if (section.isContinue) return l.cusSectionContinueSubtitle;
  if (section.isLibrary) return l.cusSectionLibrarySubtitle;
  if (section.isLocal) return l.cusSectionLocalSubtitle;
  final catalog = section.catalog;
  if (catalog != null) return l.cusSectionCatalogSubtitle(catalog.addonName);
  return section.subtitle;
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
    final l = AppL10n.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: VelaColors.tint(section.visible ? 0.045 : 0.02),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: VelaColors.tint(0.07)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: Padding(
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
                        _homeSectionTitle(l, section),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(_homeSectionSubtitle(l, section), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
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
    final l = AppL10n.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GhostButton(
            label: l.cusReset,
            icon: Icons.restart_alt_rounded,
            onTap: onReset,
          ),
          const SizedBox(height: 12),
          Text(
            l.cusFooter,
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
      color: selected ? VelaColors.accent : VelaColors.tint(0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(100),
        side: BorderSide(color: selected ? VelaColors.accent : VelaColors.tint(0.08)),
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
      color: VelaColors.tint(0.035),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: VelaColors.tint(0.07)),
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
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.6, color: VelaColors.faint),
      ),
    );
  }
}
