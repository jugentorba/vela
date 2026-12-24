import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/source_picker_sheet.dart';
import 'player_screen.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.item});

  final MediaItem item;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late final Future<MediaMeta> _metaFuture;

  @override
  void initState() {
    super.initState();
    _metaFuture = context.read<AppState>().fetchMeta(widget.item.type, widget.item.id, fallback: widget.item);
  }

  MediaItem _asItem(MediaMeta meta) => MediaItem(
        id: meta.id,
        type: meta.type,
        name: meta.name,
        poster: meta.poster,
        background: meta.background,
        posterShape: meta.posterShape,
        releaseInfo: meta.releaseInfo,
        description: meta.description,
        imdbRating: meta.imdbRating,
      );

  String _pad(int? n) => (n ?? 0).toString().padLeft(2, '0');

  List<MediaVideo> _sortedVideos(MediaMeta meta) {
    final list = [...meta.videos];
    list.sort((a, b) {
      final sa = a.season ?? 0;
      final sb = b.season ?? 0;
      if (sa != sb) return sa.compareTo(sb);
      final ea = a.episode ?? 0;
      final eb = b.episode ?? 0;
      if (ea != eb) return ea.compareTo(eb);
      return a.id.compareTo(b.id);
    });
    return list;
  }

  MediaVideo? _nextVideo(MediaMeta meta) {
    final state = context.read<AppState>();
    final videos = _sortedVideos(meta);
    if (videos.isEmpty) return null;

    // Latest in-progress episode first.
    ProgressEntry? latest;
    for (final v in videos) {
      final entry = state.progressFor('${meta.type}:${v.id}');
      if (entry != null &&
          entry.positionMs >= 3000 &&
          entry.durationMs > 0 &&
          entry.positionMs < entry.durationMs * 0.95) {
        if (latest == null || entry.updatedAt > latest.updatedAt) latest = entry;
      }
    }
    if (latest != null) {
      for (final v in videos) {
        if (v.id == latest.item.id) return v;
      }
    }
    // Otherwise the first unfinished episode.
    for (final v in videos) {
      final entry = state.progressFor('${meta.type}:${v.id}');
      final finished = entry != null && entry.durationMs > 0 && entry.positionMs >= entry.durationMs * 0.92;
      if (!finished) return v;
    }
    return videos.first;
  }

  PlaybackTarget _targetFor(MediaMeta meta, {MediaVideo? video}) {
    if (meta.isSeries) {
      final chosen = video ?? _nextVideo(meta);
      if (chosen != null) {
        final streamId = chosen.id.isNotEmpty
            ? chosen.id
            : '${meta.id}:${chosen.season ?? 0}:${chosen.episode ?? 0}';
        final parts = <String>[
          meta.name,
          if (chosen.season != null && chosen.episode != null) 'S${_pad(chosen.season)}E${_pad(chosen.episode)}',
          if (chosen.title.isNotEmpty && chosen.title != meta.name) chosen.title,
        ];
        final displayTitle = parts.join(' · ');
        return PlaybackTarget(
          streamId: streamId,
          displayTitle: displayTitle,
          item: MediaItem(
            id: streamId,
            type: meta.type,
            name: displayTitle,
            poster: meta.poster,
            background: meta.background,
            releaseInfo: meta.releaseInfo,
          ),
        );
      }
    }
    return PlaybackTarget(
      streamId: meta.id,
      displayTitle: meta.name,
      item: _asItem(meta),
    );
  }

  List<PlaybackTarget> _queueFor(MediaMeta meta) {
    if (!meta.isSeries) return const [];
    return [for (final v in _sortedVideos(meta)) _targetFor(meta, video: v)];
  }

  (PlaybackTarget, List<PlaybackTarget>, int) _playContext(MediaMeta meta, {MediaVideo? video}) {
    final queue = _queueFor(meta);
    final target = _targetFor(meta, video: video);
    if (queue.isEmpty) return (target, queue, 0);
    var index = queue.indexWhere((t) => t.streamId == target.streamId);
    if (index < 0) index = 0;
    return (target, queue, index);
  }

  Future<void> _play(MediaMeta meta, {MediaVideo? video}) async {
    final (target, queue, index) = _playContext(meta, video: video);
    final state = context.read<AppState>();
    if (!state.settings.autoPickBestSource) {
      await _chooseSourceFor(target, queue: queue, queueIndex: index, seriesKey: meta.isSeries ? meta.key : null);
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        item: target.item,
        type: target.item.type,
        streamId: target.streamId,
        displayTitle: target.displayTitle,
        queue: queue.isEmpty ? null : queue,
        queueIndex: index,
        seriesKey: meta.isSeries ? meta.key : null,
      ),
    ));
  }

  Future<void> _chooseSourceFor(PlaybackTarget target, {required List<PlaybackTarget> queue, required int queueIndex, String? seriesKey}) async {
    final picked = await showSourcePickerSheet(
      context,
      item: target.item,
      streamId: target.streamId,
      title: target.displayTitle,
    );
    if (picked == null || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        item: target.item,
        type: target.item.type,
        streamId: target.streamId,
        displayTitle: target.displayTitle,
        queue: queue.isEmpty ? null : queue,
        queueIndex: queueIndex,
        seriesKey: seriesKey,
        preCandidates: [picked],
      ),
    ));
  }

  Future<void> _chooseSource(MediaMeta meta, {MediaVideo? video}) async {
    final (target, queue, index) = _playContext(meta, video: video);
    await _chooseSourceFor(target, queue: queue, queueIndex: index, seriesKey: meta.isSeries ? meta.key : null);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final l = AppL10n.of(context);
    return Scaffold(
      body: FutureBuilder<MediaMeta>(
        future: _metaFuture,
        initialData: MediaMeta.fromItem(widget.item),
        builder: (context, snapshot) {
          final meta = snapshot.data ?? MediaMeta.fromItem(widget.item);
          final inLibrary = state.isInLibrary(meta.key);
          final videos = meta.isSeries ? _sortedVideos(meta) : const <MediaVideo>[];
          // Wait for the episode list before starting a series so Play targets
          // the first episode rather than the series id itself.
          final metaLoading = meta.isSeries && videos.isEmpty && snapshot.connectionState != ConnectionState.done;

          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 56),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 468,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _DetailBackdrop(meta: meta),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                            child: Row(
                              children: [
                                GlassIconButton(
                                  icon: Icons.arrow_back_rounded,
                                  tooltip: l.commonBack,
                                  onTap: () => Navigator.of(context).pop(),
                                ),
                                const Spacer(),
                                if (state.settings.autoPickBestSource)
                                  GlassIconButton(
                                    icon: Icons.format_list_bulleted_rounded,
                                    tooltip: l.detailChooseSourceTooltip,
                                    onTap: () => _chooseSource(meta),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 22,
                        right: 22,
                        bottom: 18,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                color: VelaColors.accent.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(color: VelaColors.accent.withValues(alpha: 0.35)),
                              ),
                              child: Text(
                                meta.isSeries ? l.commonSeries.toUpperCase() : l.commonFilm.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                  color: VelaColors.accentText,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              meta.name,
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1.2,
                                height: 1.04,
                                color: VelaColors.text,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _MetaRow(meta: meta),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (meta.description != null && meta.description!.isNotEmpty) ...[
                        Text(
                          meta.description!,
                          style: TextStyle(fontSize: 13.5, height: 1.55, color: VelaColors.muted),
                        ),
                        const SizedBox(height: 18),
                      ],
                      // Wrap so the buttons flow onto a second line at large
                      // accessibility text sizes or with longer translations.
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          GhostButton(
                            label: l.commonPlay,
                            icon: Icons.play_arrow_rounded,
                            filled: true,
                            height: 50,
                            onTap: metaLoading ? null : () => _play(meta),
                          ),
                          GhostButton(
                            label: inLibrary ? l.commonInLibrary : l.commonLibrary,
                            icon: inLibrary ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
                            height: 50,
                            onTap: () => state.toggleLibrary(_asItem(meta)),
                          ),
                          GlassIconButton(
                            icon: Icons.tune_rounded,
                            tooltip: l.detailChooseSource,
                            onDark: false,
                            onTap: () => _chooseSource(meta),
                          ),
                        ],
                      ),
                      if (meta.genres.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final g in meta.genres.take(5))
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                decoration: BoxDecoration(
                                  color: VelaColors.tint(0.055),
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(color: VelaColors.tint(0.07)),
                                ),
                                child: Text(g, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: VelaColors.textDim)),
                              ),
                          ],
                        ),
                      ],
                      if (meta.cast.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          l.detailCast(meta.cast.take(6).join(', ')),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, height: 1.45, color: VelaColors.faint),
                        ),
                      ],
                    ],
                  ),
                ),
                if (meta.isSeries && videos.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  SectionHeader(title: l.detailEpisodes),
                  ..._buildEpisodeGroups(meta, videos, state, l),
                  if (snapshot.connectionState != ConnectionState.done)
                    const Padding(
                      padding: EdgeInsets.only(top: 14),
                      child: Center(
                        child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                    ),
                ] else if (meta.isSeries && snapshot.connectionState != ConnectionState.done) ...[
                  const SizedBox(height: 26),
                  const Center(
                    child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildEpisodeGroups(MediaMeta meta, List<MediaVideo> videos, AppState state, AppL10n l) {
    final widgets = <Widget>[];
    final bySeason = <int, List<MediaVideo>>{};
    for (final v in videos) {
      bySeason.putIfAbsent(v.season ?? 1, () => []).add(v);
    }
    final seasons = bySeason.keys.toList()..sort();
    final multiSeason = seasons.length > 1;
    for (final season in seasons) {
      if (multiSeason) {
        widgets.add(Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 8),
          child: Text(l.detailSeason(season), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: VelaColors.textDim)),
        ));
      }
      for (final v in bySeason[season]!) {
        final entry = state.progressFor('${meta.type}:${v.id}');
        final progress = entry != null && entry.durationMs > 0 ? (entry.positionMs / entry.durationMs).clamp(0.0, 1.0) : null;
        final finished = entry != null && entry.durationMs > 0 && entry.positionMs >= entry.durationMs * 0.92;
        widgets.add(Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
          child: _EpisodeTile(
            video: v,
            fallbackSeed: '${meta.key}:${v.id}',
            progress: finished ? 1.0 : progress,
            onTap: () => _play(meta, video: v),
            onChooseSource: () => _chooseSource(meta, video: v),
          ),
        ));
      }
    }
    return widgets;
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.meta});

  final MediaMeta meta;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    if (meta.releaseInfo != null && meta.releaseInfo!.isNotEmpty) {
      items.add(Text(meta.releaseInfo!, style: _style));
    }
    if (meta.imdbRating != null) {
      if (items.isNotEmpty) items.add(const _Dot());
      items.add(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 15, color: VelaColors.gold),
          const SizedBox(width: 2),
          Text(meta.imdbRating!.toStringAsFixed(1), style: _style.copyWith(color: VelaColors.gold, fontWeight: FontWeight.w700)),
        ],
      ));
    }
    if (meta.runtime != null && meta.runtime!.isNotEmpty) {
      if (items.isNotEmpty) items.add(const _Dot());
      items.add(Text(meta.runtime!, style: _style));
    }
    if (meta.genres.isNotEmpty) {
      if (items.isNotEmpty) items.add(const _Dot());
      items.add(Text(meta.genres.take(2).join(' · '), style: _style));
    }
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: items,
    );
  }

  static final _style = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.textDim);
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return Container(width: 3, height: 3, decoration: BoxDecoration(color: VelaColors.faint, shape: BoxShape.circle));
  }
}

class _DetailBackdrop extends StatelessWidget {
  const _DetailBackdrop({required this.meta});

  final MediaMeta meta;

  @override
  Widget build(BuildContext context) {
    final art = (meta.background != null && meta.background!.isNotEmpty) ? meta.background : meta.poster;
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: PosterArtPainter(seed: meta.key)),
        if (art != null && art.isNotEmpty)
          Image.network(
            art,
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
              colors: [
                VelaColors.bg.withValues(alpha: 0.28),
                Colors.transparent,
                VelaColors.bg.withValues(alpha: 0.55),
                VelaColors.bg,
              ],
              stops: const [0.0, 0.30, 0.76, 1.0],
            ),
          ),
        ),
      ],
    );
  }
}

class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({
    required this.video,
    required this.fallbackSeed,
    required this.progress,
    required this.onTap,
    required this.onChooseSource,
  });

  final MediaVideo video;
  final String fallbackSeed;
  final double? progress;
  final VoidCallback onTap;
  final VoidCallback onChooseSource;

  String _label(AppL10n l) {
    if (video.season != null && video.episode != null) {
      return 'S${video.season!.toString().padLeft(2, '0')}E${video.episode!.toString().padLeft(2, '0')}';
    }
    return l.commonEpisode;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final subtitle = [if (video.released != null && video.released!.isNotEmpty) video.released!, _label(l)].join(' · ');
    return Material(
      color: VelaColors.tint(0.035),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: 106,
                  height: 62,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: PosterArtPainter(seed: fallbackSeed)),
                      if (video.thumbnail != null && video.thumbnail!.isNotEmpty)
                        Image.network(
                          video.thumbnail!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      Container(color: Colors.black.withValues(alpha: 0.22)),
                      Center(
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.55),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                          ),
                          child: const Icon(Icons.play_arrow_rounded, size: 18, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.25, letterSpacing: -0.1),
                    ),
                    const SizedBox(height: 3),
                    Text(subtitle, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                    if (progress != null && progress! > 0) ...[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 3,
                          backgroundColor: VelaColors.tint(0.12),
                          valueColor: AlwaysStoppedAnimation(VelaColors.accent),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: onChooseSource,
                tooltip: l.detailChooseSourceEpisode,
                icon: Icon(Icons.format_list_bulleted_rounded, size: 19, color: VelaColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
