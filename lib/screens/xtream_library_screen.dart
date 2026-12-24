import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/xtream_client.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'player_screen.dart';

/// Browses an Xtream account's VOD movies and series (with an episode picker)
/// and plays them directly from the provider's stream URLs.
class XtreamLibraryScreen extends StatefulWidget {
  const XtreamLibraryScreen({super.key, required this.account});

  final XtreamAccount account;

  @override
  State<XtreamLibraryScreen> createState() => _XtreamLibraryScreenState();
}

class _XtreamLibraryScreenState extends State<XtreamLibraryScreen> {
  String _mode = 'movies';
  bool _vodLoaded = false;
  bool _seriesLoaded = false;
  List<XtreamCategory> _vodCategories = const [];
  List<XtreamVodItem> _vodItems = const [];
  List<XtreamCategory> _seriesCategories = const [];
  List<XtreamSeriesItem> _seriesItems = const [];
  String? _selectedCategoryId;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCurrent();
  }

  Future<void> _loadCurrent({bool force = false}) async {
    final movies = _mode == 'movies';
    if (!force && ((movies && _vodLoaded) || (!movies && _seriesLoaded))) {
      setState(() {
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final state = context.read<AppState>();
    try {
      if (movies) {
        final results = await Future.wait([
          state.xtreamVodCategories(widget.account),
          state.xtreamVodItems(widget.account),
        ]);
        if (!mounted) return;
        setState(() {
          _vodCategories = results[0] as List<XtreamCategory>;
          _vodItems = results[1] as List<XtreamVodItem>;
          _vodLoaded = true;
          _loading = false;
        });
      } else {
        final results = await Future.wait([
          state.xtreamSeriesCategories(widget.account),
          state.xtreamSeriesItems(widget.account),
        ]);
        if (!mounted) return;
        setState(() {
          _seriesCategories = results[0] as List<XtreamCategory>;
          _seriesItems = results[1] as List<XtreamSeriesItem>;
          _seriesLoaded = true;
          _loading = false;
        });
      }
    } on XtreamException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load the Xtream library.';
      });
    }
  }

  void _setMode(String mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _selectedCategoryId = null;
    });
    _loadCurrent();
  }

  void _playMovie(XtreamVodItem item) {
    final account = widget.account;
    final candidate = StreamCandidate(
      addonName: account.displayName,
      addonUrl: account.server,
      url: XtreamClient.vodStreamUrl(account, item.streamId, containerExtension: item.containerExtension),
      name: 'Xtream VOD',
      title: item.name,
      qualityTag: 'Xtream',
      score: 1,
      playable: true,
    );
    final media = MediaItem(id: 'xtream:vod:${item.streamId}', type: 'xtream', name: item.name, poster: item.icon);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        item: media,
        type: 'xtream',
        streamId: media.id,
        displayTitle: item.name,
        preCandidates: [candidate],
      ),
    ));
  }

  void _playEpisode(XtreamSeriesItem series, XtreamEpisode episode) {
    final account = widget.account;
    final title = '${series.name} · ${episode.code} · ${episode.title}';
    final candidate = StreamCandidate(
      addonName: account.displayName,
      addonUrl: account.server,
      url: XtreamClient.seriesEpisodeUrl(account, episode.id, containerExtension: episode.containerExtension),
      name: 'Xtream Series',
      title: title,
      qualityTag: 'Xtream',
      score: 1,
      playable: true,
    );
    final media = MediaItem(id: 'xtream:ep:${episode.id}', type: 'xtream', name: title, poster: series.cover);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        item: media,
        type: 'xtream',
        streamId: media.id,
        displayTitle: title,
        preCandidates: [candidate],
      ),
    ));
  }

  Future<void> _openSeries(XtreamSeriesItem series) async {
    final episode = await showModalBottomSheet<XtreamEpisode>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EpisodesSheet(account: widget.account, series: series),
    );
    if (episode != null && mounted) _playEpisode(series, episode);
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final categories = _mode == 'movies' ? _vodCategories : _seriesCategories;
    final visibleVod = _selectedCategoryId == null
        ? _vodItems
        : _vodItems.where((i) => i.categoryId == _selectedCategoryId).toList();
    final visibleSeries = _selectedCategoryId == null
        ? _seriesItems
        : _seriesItems.where((i) => i.categoryId == _selectedCategoryId).toList();
    final count = _mode == 'movies' ? visibleVod.length : visibleSeries.length;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  GlassIconButton(
                    key: const Key('xtream-library-back'),
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onDark: false,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(account.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
                        Text('Xtream movies & series · ${account.username}@${account.host}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                      ],
                    ),
                  ),
                  GlassIconButton(
                    key: const Key('xtream-library-refresh'),
                    icon: Icons.refresh_rounded,
                    tooltip: 'Refresh library',
                    onDark: false,
                    onTap: _loading ? null : () => _loadCurrent(force: true),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 6),
              child: Row(
                children: [
                  Expanded(
                    child: _ModeButton(
                      key: const Key('xtream-mode-movies'),
                      label: 'Movies',
                      icon: Icons.movie_outlined,
                      selected: _mode == 'movies',
                      onTap: () => _setMode('movies'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ModeButton(
                      key: const Key('xtream-mode-series'),
                      label: 'Series',
                      icon: Icons.live_tv_outlined,
                      selected: _mode == 'series',
                      onTap: () => _setMode('series'),
                    ),
                  ),
                ],
              ),
            ),
            if (categories.isNotEmpty)
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  children: [
                    _CategoryChip(
                      key: const ValueKey('xtream-category-all'),
                      label: 'All',
                      selected: _selectedCategoryId == null,
                      onTap: () => setState(() => _selectedCategoryId = null),
                    ),
                    for (final c in categories)
                      _CategoryChip(
                        key: ValueKey('xtream-category-${c.id}'),
                        label: c.name,
                        selected: _selectedCategoryId == c.id,
                        onTap: () => setState(() => _selectedCategoryId = c.id),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.cloud_off_rounded, size: 34, color: VelaColors.faint),
                                const SizedBox(height: 12),
                                Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted)),
                                const SizedBox(height: 14),
                                GhostButton(label: 'Try again', icon: Icons.refresh_rounded, height: 44, onTap: () => _loadCurrent(force: true)),
                              ],
                            ),
                          ),
                        )
                      : count == 0
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(28),
                                child: Text(
                                  _mode == 'movies' ? 'No movies in this category yet.' : 'No series in this category yet.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 13, color: VelaColors.muted),
                                ),
                              ),
                            )
                          : _mode == 'movies'
                              ? ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 36),
                                  itemCount: visibleVod.length,
                                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                                  itemBuilder: (context, index) => _LibraryTile(
                                    key: ValueKey('xtream-vod-${visibleVod[index].streamId}'),
                                    posterUrl: visibleVod[index].icon,
                                    title: visibleVod[index].name,
                                    subtitle: visibleVod[index].rating.isNotEmpty ? '★ ${visibleVod[index].rating} · Movie' : 'Movie',
                                    onTap: () => _playMovie(visibleVod[index]),
                                  ),
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 36),
                                  itemCount: visibleSeries.length,
                                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                                  itemBuilder: (context, index) => _LibraryTile(
                                    key: ValueKey('xtream-series-${visibleSeries[index].seriesId}'),
                                    posterUrl: visibleSeries[index].cover,
                                    title: visibleSeries[index].name,
                                    subtitle: visibleSeries[index].plot.isNotEmpty
                                        ? visibleSeries[index].plot
                                        : (visibleSeries[index].rating.isNotEmpty ? '★ ${visibleSeries[index].rating} · Series' : 'Series'),
                                    onTap: () => _openSeries(visibleSeries[index]),
                                  ),
                                ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({super.key, required this.label, required this.icon, required this.selected, required this.onTap});

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? VelaColors.accent.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? VelaColors.accent.withValues(alpha: 0.6) : VelaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: selected ? VelaColors.accent2 : VelaColors.muted),
              const SizedBox(width: 7),
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: selected ? VelaColors.text : VelaColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? VelaColors.accent : Colors.white.withValues(alpha: 0.05),
        shape: StadiumBorder(side: BorderSide(color: selected ? VelaColors.accent : Colors.white.withValues(alpha: 0.1))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Center(
              child: Text(
                label,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: selected ? const Color(0xFF1B0A04) : VelaColors.textDim),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({super.key, required this.posterUrl, required this.title, required this.subtitle, required this.onTap});

  final String? posterUrl;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: VelaColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: VelaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 56,
                  height: 84,
                  child: posterUrl != null
                      ? Image.network(posterUrl!, fit: BoxFit.cover, errorBuilder: (_, _, _) => _fallback())
                      : _fallback(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, height: 1.35, color: VelaColors.faint)),
                  ],
                ),
              ),
              Icon(Icons.play_arrow_rounded, size: 26, color: VelaColors.accent),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _fallback() {
    return Container(
      color: VelaColors.surface2,
      alignment: Alignment.center,
      child: const Icon(Icons.movie_outlined, color: VelaColors.faint, size: 24),
    );
  }
}

class _EpisodesSheet extends StatefulWidget {
  const _EpisodesSheet({required this.account, required this.series});

  final XtreamAccount account;
  final XtreamSeriesItem series;

  @override
  State<_EpisodesSheet> createState() => _EpisodesSheetState();
}

class _EpisodesSheetState extends State<_EpisodesSheet> {
  List<XtreamEpisode> _episodes = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final episodes = await context.read<AppState>().xtreamSeriesEpisodes(widget.account, widget.series.seriesId);
      if (!mounted) return;
      setState(() {
        _episodes = episodes;
        _loading = false;
      });
    } on XtreamException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load episodes for this series.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.72),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFF3A3B46), borderRadius: BorderRadius.circular(4))),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.series.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: velaH2(context)),
                          const SizedBox(height: 2),
                          const Text('Episodes · tap one to play', style: TextStyle(fontSize: 12, color: VelaColors.muted)),
                        ],
                      ),
                    ),
                    if (!_loading && _error == null)
                      Text('${_episodes.length} episode${_episodes.length == 1 ? '' : 's'}', style: const TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                  ],
                ),
              ),
              Flexible(
                child: _loading
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : _error != null
                        ? Padding(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: VelaColors.muted, height: 1.4)),
                                const SizedBox(height: 12),
                                GhostButton(label: 'Try again', icon: Icons.refresh_rounded, height: 42, onTap: _load),
                              ],
                            ),
                          )
                        : _episodes.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(24),
                                child: Text('No episodes were listed for this series.', style: TextStyle(fontSize: 13, color: VelaColors.muted)),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                                itemCount: _episodes.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 6),
                                itemBuilder: (context, index) {
                                  final ep = _episodes[index];
                                  return Material(
                                    color: Colors.white.withValues(alpha: 0.04),
                                    borderRadius: BorderRadius.circular(14),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      key: ValueKey('xtream-episode-${ep.id}'),
                                      onTap: () => Navigator.of(context).pop(ep),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                        child: Row(
                                          children: [
                                            Icon(Icons.play_circle_outline_rounded, size: 22, color: VelaColors.accent),
                                            const SizedBox(width: 11),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text('${ep.code} · ${ep.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                                  if (ep.rating.isNotEmpty)
                                                    Text('★ ${ep.rating}', style: const TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                                                ],
                                              ),
                                            ),
                                            const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF5E5B67)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
