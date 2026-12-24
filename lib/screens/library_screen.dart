import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/responsive.dart';
import '../widgets/source_picker_sheet.dart';
import 'detail_screen.dart';
import 'player_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  Future<void> _resume(BuildContext context, ProgressEntry entry) async {
    final state = context.read<AppState>();
    final item = entry.item;
    if (!state.settings.autoPickBestSource) {
      final picked = await showSourcePickerSheet(context, item: item, streamId: item.id, title: item.name);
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
      builder: (_) => PlayerScreen(item: item, type: item.type, streamId: item.id, displayTitle: item.name),
    ));
  }

  Future<void> _confirmClearHistory(BuildContext context, AppState state) async {
    final l = AppL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VelaColors.surface2,
        title: Text(l.libraryClearHistoryTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: Text(l.libraryClearHistoryBody, style: velaMutedStyle),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(l.commonCancel)),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.commonClear, style: TextStyle(color: VelaColors.accent2, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) await state.clearHistory();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final l = AppL10n.of(context);
    final watch = state.continueWatching;
    final library = state.library;
    final history = state.history;

    return SafeArea(
      bottom: false,
      child: ReadableWidth(
        maxWidth: VelaLayout.maxSettingsWidth,
        child: ListView(
        key: const PageStorageKey('library-list'),
        padding: const EdgeInsets.only(top: 14, bottom: 118),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Flexible so the title + count ellipsize instead of overflowing
                // at large accessibility text sizes / longer translations.
                Flexible(
                  child: Text(
                    l.commonLibrary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1.0),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(
                      l.librarySavedCount(library.length),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: VelaColors.faint, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (watch.isNotEmpty) ...[
            SectionHeader(title: l.homeContinueWatching),
            SizedBox(
              height: 158,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 22),
                itemCount: watch.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final entry = watch[index];
                  return PosterCard(
                    item: entry.item,
                    progress: entry.durationMs > 0 ? (entry.positionMs / entry.durationMs).clamp(0.0, 1.0) : null,
                    onTap: () => _resume(context, entry),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
          SectionHeader(title: l.libraryWatchlist),
          if (library.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
              child: _HintBox(
                icon: Icons.bookmark_add_outlined,
                text: l.libraryEmptyWatchlist,
              ),
            )
          else
            for (final item in library) ...[
              _LibraryTile(
                item: item,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DetailScreen(item: item))),
                onRemove: () => state.removeFromLibrary(item.key),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 22),
          SectionHeader(
            title: l.libraryHistory,
            trailing: history.isEmpty ? null : l.commonClear,
            onTrailing: history.isEmpty ? null : () => _confirmClearHistory(context, state),
          ),
          if (history.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
              child: _HintBox(
                icon: Icons.history_rounded,
                text: l.libraryEmptyHistory,
              ),
            )
          else
            for (final entry in history) ...[
              _HistoryTile(
                entry: entry,
                onTap: () => _resume(context, entry),
                onRemove: () => state.clearProgress(entry.item.key),
              ),
              const SizedBox(height: 8),
            ],
        ],
        ),
      ),
    );
  }
}

class _HintBox extends StatelessWidget {
  const _HintBox({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VelaColors.tint(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VelaColors.tint(0.06)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: VelaColors.faint),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: velaMutedStyle)),
        ],
      ),
    );
  }
}

class _MiniArt extends StatelessWidget {
  const _MiniArt({required this.seed, required this.item, this.width = 64, this.height = 90});

  final String seed;
  final MediaItem item;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final poster = item.poster;
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: PosterArtPainter(seed: seed)),
            if (poster != null && poster.isNotEmpty)
              Image.network(poster, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
          ],
        ),
      ),
    );
  }
}

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({required this.item, required this.onTap, required this.onRemove});

  final MediaItem item;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final meta = [
      if (item.releaseInfo != null && item.releaseInfo!.isNotEmpty) item.releaseInfo!,
      item.type == 'series' ? l.commonSeries : l.commonFilm,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Material(
        color: VelaColors.tint(0.035),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                _MiniArt(seed: item.key, item: item),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.25),
                      ),
                      const SizedBox(height: 4),
                      Text(meta, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onRemove,
                  tooltip: l.libraryRemoveFromLibrary,
                  icon: Icon(Icons.bookmark_remove_outlined, size: 20, color: VelaColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry, required this.onTap, required this.onRemove});

  final ProgressEntry entry;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final ratio = entry.durationMs > 0 ? (entry.positionMs / entry.durationMs).clamp(0.0, 1.0) : 0.0;
    final finished = ratio >= 0.92;
    final label = finished ? l.libraryFinished : l.commonWatchedPercent((ratio * 100).round());
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Material(
        color: VelaColors.tint(0.035),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                _MiniArt(seed: entry.item.key, item: entry.item, width: 52, height: 72),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.25),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Text(label, style: TextStyle(fontSize: 11.5, color: VelaColors.muted)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 3,
                                backgroundColor: VelaColors.tint(0.1),
                                valueColor: AlwaysStoppedAnimation(finished ? VelaColors.green : VelaColors.accent),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onRemove,
                  tooltip: l.libraryRemoveFromHistory,
                  icon: Icon(Icons.close_rounded, size: 19, color: VelaColors.faint),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
