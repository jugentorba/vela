import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/add_source_sheet.dart';
import '../widgets/common.dart';
import '../widgets/responsive.dart';
import '../widgets/source_picker_sheet.dart';
import 'customize_screen.dart';
import 'detail_screen.dart';
import 'player_screen.dart';
import 'profiles_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static void _openDetail(BuildContext context, MediaItem item) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => DetailScreen(item: item)));
  }

  static void _playLocal(BuildContext context, LocalMediaFile file) {
    final candidate = StreamCandidate(
      addonName: 'Local files',
      addonUrl: 'local',
      url: '',
      name: 'Local file',
      title: file.name,
      score: 1,
      playable: true,
      localPath: file.path,
    );
    final item = MediaItem(id: 'local:${file.id}', type: 'local', name: file.name);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        item: item,
        type: 'local',
        streamId: item.id,
        displayTitle: file.name,
        preCandidates: [candidate],
      ),
    ));
  }

  static Future<void> _resumeEntry(BuildContext context, ProgressEntry entry) async {
    final state = context.read<AppState>();
    final item = entry.item;
    if (!state.settings.autoPickBestSource) {
      final picked = await showSourcePickerSheet(
        context,
        item: item,
        streamId: item.id,
        title: item.name,
      );
      if (picked == null || !context.mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => PlayerScreen(
          item: item,
          type: item.type,
          streamId: item.id,
          displayTitle: item.name,
          preCandidates: [picked],
        ),
      ));
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        item: item,
        type: item.type,
        streamId: item.id,
        displayTitle: item.name,
      ),
    ));
  }

  Future<void> _retry(BuildContext context) => context.read<AppState>().refreshSources();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final l = AppL10n.of(context);
    final enabledAddons = state.addons.where((a) => a.enabled).toList();
    final watch = state.continueWatching;
    final library = state.library;
    final rows = state.catalogRows;
    final localMedia = state.localMedia;
    final hasContent = watch.isNotEmpty || library.isNotEmpty || rows.isNotEmpty || localMedia.isNotEmpty;

    if (enabledAddons.isEmpty && localMedia.isEmpty) {
      return _frame(
        context,
        children: [
          const _TopBar(showSearch: false),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: Icons.video_library_outlined,
                  title: l.homeEmptyTitle,
                  message: l.homeEmptyBody,
                  actionLabel: l.homeAddSource,
                  onAction: () => _openAddSource(context),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (!hasContent && state.catalogsLoading) {
      return _frame(
        context,
        children: [
          const _TopBar(showSearch: false),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4)),
                  SizedBox(height: 16),
                  Text(l.homeLoading, style: TextStyle(color: VelaColors.muted, fontSize: 13)),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (!hasContent) {
      final firstError = state.addonErrors.values.isNotEmpty ? state.addonErrors.values.first : null;
      return _frame(
        context,
        children: [
          const _TopBar(showSearch: false),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: l.homeLoadFailedTitle,
                  message: firstError ?? l.homeLoadFailedBody,
                  actionLabel: l.homeTryAgain,
                  onAction: () => _retry(context),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Spotlight: next thing to watch, else first thing in the first catalog.
    MediaItem? spotlight;
    double? spotlightProgress;
    String spotlightBadge = l.homeFeatured;
    ProgressEntry? spotlightEntry;
    if (watch.isNotEmpty) {
      spotlightEntry = watch.first;
      spotlight = spotlightEntry.item;
      spotlightProgress = spotlightEntry.durationMs > 0 ? spotlightEntry.positionMs / spotlightEntry.durationMs : null;
      spotlightBadge = l.homeContinueWatchingBadge;
    } else if (rows.isNotEmpty) {
      spotlight = rows.first.items.first;
      spotlightBadge = rows.first.addonName.toUpperCase();
    } else if (library.isNotEmpty) {
      spotlight = library.first;
      spotlightBadge = l.homeFromYourLibrary;
    }

    final showHero = state.settings.showHeroSpotlight && spotlight != null;
    final visibleSections = state.homeSections.where((section) => section.visible).toList();
    final posterScale = state.settings.posterScale;

    return RefreshIndicator(
      onRefresh: () => state.refreshSources(),
      color: VelaColors.accent,
      backgroundColor: VelaColors.surface2,
      // On tablets / wide windows the shelf stays centered at a readable width.
      child: ReadableWidth(
        child: ListView(
        key: const PageStorageKey('home-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          if (showHero)
            _HeroSection(
              item: spotlight,
              badge: spotlightBadge,
              progress: spotlightProgress,
              entry: spotlightEntry,
              onPrimary: () {
                if (spotlightEntry != null) {
                  _resumeEntry(context, spotlightEntry);
                } else {
                  _openDetail(context, spotlight!);
                }
              },
              onLibrary: () => state.toggleLibrary(spotlight!),
              onSearch: () => _openSearch(context),
            )
          else
            const _TopBar(showSearch: true),
          const SizedBox(height: 8),
          for (final section in visibleSections) ...[
            if (section.isContinue && watch.isNotEmpty) ...[
              SectionHeader(title: l.homeContinueWatching),
              _PosterRow(posterScale: posterScale, data: [
                for (final e in watch)
                  _PosterRowData(
                    item: e.item,
                    progress: e.durationMs > 0 ? (e.positionMs / e.durationMs).clamp(0.0, 1.0) : null,
                    onTap: () => _resumeEntry(context, e),
                    onLongPress: () => _openProgressOptions(context, e, state),
                  ),
              ]),
              const SizedBox(height: 22),
            ],
            if (section.isLibrary && library.isNotEmpty) ...[
              SectionHeader(title: l.homeYourLibrary, trailing: l.homeTitlesCount(library.length)),
              _PosterRow(posterScale: posterScale, data: [
                for (final item in library)
                  _PosterRowData(item: item, onTap: () => _openDetail(context, item)),
              ]),
              const SizedBox(height: 22),
            ],
            if (section.isLocal && localMedia.isNotEmpty) ...[
              SectionHeader(title: l.settingsLocalFiles, trailing: l.homeOnThisDevice(localMedia.length)),
              _PosterRow(posterScale: posterScale, data: [
                for (final f in localMedia)
                  _PosterRowData(
                    item: MediaItem(id: 'local:${f.id}', type: 'local', name: f.name),
                    onTap: () => _playLocal(context, f),
                  ),
              ]),
              const SizedBox(height: 22),
            ],
            if (section.catalog != null && section.catalog!.items.isNotEmpty) ...[
              SectionHeader(
                title: section.catalog!.catalog.name.isNotEmpty ? section.catalog!.catalog.name : section.catalog!.addonName,
                trailing: section.catalog!.addonName,
              ),
              _PosterRow(posterScale: posterScale, data: [
                for (final item in section.catalog!.items)
                  _PosterRowData(item: item, onTap: () => _openDetail(context, item)),
              ]),
              const SizedBox(height: 22),
            ],
          ],
          if (visibleSections.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 8),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: VelaColors.tint(0.03),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: VelaColors.tint(0.06)),
                ),
                child: Column(
                  children: [
                    Icon(Icons.visibility_off_outlined, size: 24, color: VelaColors.faint),
                    const SizedBox(height: 10),
                    Text(
                      l.homeAllSectionsHidden,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.homeAllSectionsHiddenBody,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, height: 1.4, color: VelaColors.muted),
                    ),
                    const SizedBox(height: 12),
                    GhostButton(
                      label: l.homeCustomize,
                      icon: Icons.dashboard_customize_outlined,
                      height: 42,
                      onTap: () => _openCustomize(context),
                    ),
                  ],
                ),
              ),
            ),
          if (state.catalogsLoading)
            const Padding(
              padding: EdgeInsets.only(top: 4, bottom: 12),
              child: Center(
                child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            ),
          const SizedBox(height: 104),
        ],
        ),
      ),
    );
  }

  Widget _frame(BuildContext context, {required List<Widget> children}) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const GlowBackdrop(intensity: 0.7),
        Column(children: children),
      ],
    );
  }

  Future<void> _openAddSource(BuildContext context) async {
    final manifest = await showAddSourceSheet(context);
    if (manifest != null && context.mounted) showVelaSnack(context, AppL10n.of(context).settingsAddedName(manifest.name));
  }

  void _openSearch(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen()));
  }

  void _openCustomize(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomizeScreen()));
  }

  Future<void> _openProgressOptions(BuildContext context, ProgressEntry entry, AppState state) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final l = AppL10n.of(sheetContext);
        return SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          decoration: BoxDecoration(
            color: VelaColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: VelaColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.bookmark_add_outlined, color: VelaColors.textDim),
                title: Text(entry.item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(l.homeRemoveFromCwQuestion, style: TextStyle(color: VelaColors.muted, fontSize: 12)),
              ),
              ListTile(
                leading: Icon(Icons.remove_circle_outline_rounded, color: VelaColors.accent2),
                title: Text(l.homeRemoveFromCw),
                onTap: () => Navigator.of(sheetContext).pop('remove'),
              ),
            ],
          ),
        ),
      );
      },
    );
    if (action == 'remove' && context.mounted) {
      await state.clearProgress(entry.item.key);
    }
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.showSearch});

  final bool showSearch;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 10, 16, 0),
        child: LayoutBuilder(
          builder: (context, bar) {
            // Very narrow widths (transient rotation layouts, split screen)
            // keep just the mark and the actions instead of overflowing.
            final compact = bar.maxWidth < 220;
            return Row(
              children: [
                if (compact) const VelaLogo(size: 28) else const Flexible(child: VelaWordmark(logoSize: 30, fontSize: 19)),
                const Spacer(),
                if (showSearch)
                  GlassIconButton(
                    icon: Icons.search_rounded,
                    tooltip: AppL10n.of(context).commonSearch,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
                  ),
                const SizedBox(width: 8),
                _Avatar(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar();

  @override
  Widget build(BuildContext context) {
    // Initial comes from the active viewer profile (falling back to the
    // account name/email); the gradient follows the profile's accent color.
    final state = context.watch<AppState>();
    final l = AppL10n.of(context);
    final profileName = state.activeProfile.name.trim();
    final account = state.account;
    final source = profileName.isNotEmpty
        ? profileName
        : ((account?.name.trim().isNotEmpty ?? false) ? account!.name.trim() : (account?.email ?? 'V'));
    final initial = source.isEmpty ? 'V' : source.characters.first.toUpperCase();
    return Semantics(
      button: true,
      label: state.hasMultipleProfiles ? l.homeSwitchProfile : l.profilesTitle,
      child: GestureDetector(
        key: const Key('home-avatar'),
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfilesScreen())),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [VelaColors.accent2, VelaColors.accent]),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
            boxShadow: [
              BoxShadow(color: VelaColors.accent.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4)),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF1B0A04)),
          ),
        ),
      ),
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.item,
    required this.badge,
    required this.progress,
    required this.entry,
    required this.onPrimary,
    required this.onLibrary,
    required this.onSearch,
  });

  final MediaItem item;
  final String badge;
  final double? progress;
  final ProgressEntry? entry;
  final VoidCallback onPrimary;
  final VoidCallback onLibrary;
  final VoidCallback onSearch;

  String _metaLine(AppState state, AppL10n l) {
    final parts = <String>[
      if (item.releaseInfo != null && item.releaseInfo!.isNotEmpty) item.releaseInfo!,
      item.type == 'series' ? l.commonSeries : l.commonFilm,
      if (progress != null) l.commonWatchedPercent((progress! * 100).round()),
    ];
    return parts.join('  ·  ');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final l = AppL10n.of(context);
    final art = (item.background != null && item.background!.isNotEmpty) ? item.background : item.poster;
    final inLibrary = state.isInLibrary(item.key);
    return SizedBox(
      height: 492,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: PosterArtPainter(seed: item.key)),
          if (art != null && art.isNotEmpty)
            Image.network(
              art,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
              frameBuilder: (context, child, frame, wasSync) => AnimatedOpacity(
                opacity: wasSync || frame != null ? 1 : 0,
                duration: const Duration(milliseconds: 260),
                child: child,
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  VelaColors.bg.withValues(alpha: 0.35),
                  Colors.transparent,
                  VelaColors.bg.withValues(alpha: 0.72),
                  VelaColors.bg,
                ],
                stops: const [0.0, 0.26, 0.74, 1.0],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 10, 16, 0),
                child: LayoutBuilder(
                  builder: (context, bar) {
                    // Very narrow widths (e.g. mid-rotation transient layouts)
                    // drop the wordmark text and keep just the logo + actions.
                    final compact = bar.maxWidth < 200;
                    return Row(
                      children: [
                        if (compact) const VelaLogo(size: 28) else const VelaWordmark(logoSize: 30, fontSize: 19),
                        const Spacer(),
                        GlassIconButton(icon: Icons.search_rounded, tooltip: l.commonSearch, onTap: onSearch),
                        const SizedBox(width: 8),
                        _Avatar(),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: progress != null ? VelaColors.accent.withValues(alpha: 0.18) : Colors.black.withValues(alpha: 0.32),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: progress != null ? VelaColors.accent.withValues(alpha: 0.42) : VelaColors.tint(0.16),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (progress != null) ...[
                        Container(width: 5, height: 5, decoration: BoxDecoration(color: VelaColors.accent, shape: BoxShape.circle)),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        badge,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                          color: progress != null ? VelaColors.accentText : VelaColors.textDim,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 11),
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.3,
                    height: 1.04,
                    color: VelaColors.text,
                    shadows: [Shadow(color: Colors.black, blurRadius: 18)],
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  _metaLine(state, l),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: VelaColors.textDim),
                ),
                if (progress != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress!.clamp(0.0, 1.0),
                      minHeight: 4,
                      backgroundColor: VelaColors.tint(0.22),
                      valueColor: AlwaysStoppedAnimation(VelaColors.accent),
                    ),
                  ),
                ],
                const SizedBox(height: 15),
                // Wrap (not Row) so the two buttons stack instead of
                // overflowing on very narrow widths.
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    GhostButton(
                      label: progress != null ? l.commonContinue : l.homeMoreInfo,
                      icon: progress != null ? Icons.play_arrow_rounded : Icons.info_outline_rounded,
                      filled: true,
                      height: 46,
                      onTap: onPrimary,
                    ),
                    GhostButton(
                      label: inLibrary ? l.commonInLibrary : l.commonLibrary,
                      icon: inLibrary ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
                      height: 46,
                      onTap: onLibrary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterRowData {
  final MediaItem item;
  final double? progress;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _PosterRowData({required this.item, this.progress, required this.onTap, this.onLongPress});
}

class _PosterRow extends StatelessWidget {
  const _PosterRow({required this.data, this.posterScale = 1.0});

  final List<_PosterRowData> data;
  final double posterScale;

  @override
  Widget build(BuildContext context) {
    // Larger poster cards on tablets / wide windows.
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final width = 112.0 * posterScale * (wide ? 1.25 : 1.0);
    final height = width * 158.0 / 112.0;
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        itemCount: data.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final d = data[index];
          final card = PosterCard(
            item: d.item,
            progress: d.progress,
            width: width,
            height: height,
            onTap: d.onTap,
          );
          if (d.onLongPress == null) return card;
          return GestureDetector(onLongPress: d.onLongPress, child: card);
        },
      ),
    );
  }
}
