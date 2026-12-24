import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/xmltv.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/add_playlist_sheet.dart';
import '../widgets/add_xtream_sheet.dart';
import '../widgets/common.dart';
import '../widgets/responsive.dart';
import 'player_screen.dart';

class LiveTvScreen extends StatefulWidget {
  const LiveTvScreen({super.key});

  @override
  State<LiveTvScreen> createState() => _LiveTvScreenState();
}

class _LiveTvScreenState extends State<LiveTvScreen> {
  static const _favoritesKey = '__favorites__';

  String? _group;
  bool _searchOpen = false;
  bool _guideMode = false;
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _addPlaylist() async {
    final cfg = await showAddPlaylistSheet(context);
    if (cfg != null && mounted) {
      final count = context.read<AppState>().countChannelsForPlaylist(cfg.url);
      showVelaSnack(context, AppL10n.of(context).settingsAddedChannels(cfg.name, count));
    }
  }

  Future<void> _addXtream() async {
    final account = await showAddXtreamSheet(context);
    if (account != null && mounted) {
      final count = context.read<AppState>().countChannelsForXtream(account);
      showVelaSnack(context, AppL10n.of(context).settingsAddedChannels(account.displayName, count));
    }
  }

  StreamCandidate _liveCandidate(IptvChannel channel) => StreamCandidate(
        addonName: channel.playlistName ?? 'Live TV',
        addonUrl: channel.playlistUrl ?? '',
        url: channel.url,
        name: 'LIVE',
        title: channel.name,
        qualityTag: 'LIVE',
        score: 1,
        playable: true,
        headers: channel.headers,
      );

  MediaItem _liveItem(IptvChannel channel) => MediaItem(
        id: 'live:${channel.id}',
        type: 'channel',
        name: channel.name,
        poster: channel.logo,
      );

  PlaybackTarget _liveTarget(IptvChannel channel) => PlaybackTarget(
        streamId: 'live:${channel.id}',
        displayTitle: channel.name,
        item: _liveItem(channel),
        preCandidates: [_liveCandidate(channel)],
        isLive: true,
      );

  Future<void> _playChannel(IptvChannel channel) async {
    // Build a zapping queue from all currently enabled live channels so the
    // live player can switch to the previous / next channel.
    final all = context.read<AppState>().channels;
    final index = all.indexWhere((c) => c.id == channel.id);
    final queue = [for (final c in all) _liveTarget(c)];
    final target = _liveTarget(channel);
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        item: target.item,
        type: 'channel',
        streamId: target.streamId,
        displayTitle: target.displayTitle,
        preCandidates: target.preCandidates,
        isLive: true,
        queue: queue.length > 1 ? queue : null,
        queueIndex: index < 0 ? 0 : index,
      ),
    ));
  }

  Future<void> _showProgrammeSheet(IptvChannel channel, EpgProgramme programme) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: BoxDecoration(
          color: VelaColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: VelaColors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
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
            Text(programme.title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
            const SizedBox(height: 6),
            Text(
              '${channel.name} · ${_formatRange(programme)}',
              style: TextStyle(fontSize: 12.5, color: VelaColors.muted, fontWeight: FontWeight.w500),
            ),
            if (programme.category != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: VelaColors.tint(0.06),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(programme.category!, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: VelaColors.textDim)),
              ),
            ],
            if (programme.description != null) ...[
              const SizedBox(height: 14),
              Text(programme.description!, style: TextStyle(fontSize: 13.5, height: 1.55, color: VelaColors.muted)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: AppL10n.of(sheetContext).liveWatchChannel,
              icon: Icons.play_arrow_rounded,
              height: 52,
              onTap: () {
                Navigator.of(sheetContext).pop();
                _playChannel(channel);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final l = AppL10n.of(context);
    final all = state.channels;
    final groups = state.channelGroups;
    var selected = _group;
    if (selected != null && selected != _favoritesKey && !groups.contains(selected)) {
      selected = null;
    }
    final enabledPlaylists = state.playlists.where((p) => p.enabled).length;
    final enabledXtream = state.xtreamAccounts.where((a) => a.enabled).length;
    final sourceParts = <String>[
      if (enabledPlaylists > 0) enabledPlaylists == 1 ? l.liveSourcePlaylistOne : l.liveSourcePlaylistMany(enabledPlaylists),
      if (enabledXtream > 0) enabledXtream == 1 ? l.liveSourceAccountOne : l.liveSourceAccountMany(enabledXtream),
    ];

    return Stack(
      fit: StackFit.expand,
      children: [
        const GlowBackdrop(intensity: 0.55),
        SafeArea(
          bottom: false,
          child: ReadableWidth(
            maxWidth: VelaLayout.maxLiveWidth,
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.navLiveTv, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1.0)),
                          const SizedBox(height: 3),
                          Text(
                            state.hasLiveSources
                                ? (sourceParts.isEmpty
                                    ? l.liveChannelsNoSources(all.length)
                                    : l.liveChannelsWith(all.length, sourceParts.join(' · ')))
                                : l.liveOwnChannelsSubtitle,
                            style: TextStyle(fontSize: 12, color: VelaColors.muted, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    if (all.isNotEmpty)
                      GlassIconButton(
                        icon: _guideMode ? Icons.view_list_rounded : Icons.calendar_view_day_rounded,
                        tooltip: _guideMode ? l.liveChannelList : l.liveTvGuide,
                        onDark: false,
                        onTap: () => setState(() => _guideMode = !_guideMode),
                      ),
                    const SizedBox(width: 8),
                    GlassIconButton(
                      icon: _searchOpen ? Icons.close_rounded : Icons.search_rounded,
                      tooltip: _searchOpen ? l.liveCloseSearch : l.liveSearchChannels,
                      onDark: false,
                      onTap: () => setState(() {
                        _searchOpen = !_searchOpen;
                        if (!_searchOpen) _search.clear();
                      }),
                    ),
                    SizedBox(width: 8),
                    PopupMenuButton<String>(
                      tooltip: l.liveAddSource,
                      color: VelaColors.surface2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: VelaColors.tint(0.08)),
                      ),
                      onSelected: (value) {
                        if (value == 'm3u') _addPlaylist();
                        if (value == 'xtream') _addXtream();
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'm3u',
                          child: Row(
                            children: [
                              Icon(Icons.playlist_add_rounded, size: 20, color: VelaColors.accent2),
                              SizedBox(width: 10),
                              Text(l.settingsAddM3u, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'xtream',
                          child: Row(
                            children: [
                              Icon(Icons.cast_connected_rounded, size: 20, color: VelaColors.info),
                              SizedBox(width: 10),
                              Text(l.settingsAddXtream, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: VelaColors.surface2,
                          border: Border.all(color: VelaColors.tint(0.14)),
                        ),
                        child: Icon(Icons.add_rounded, size: 22, color: VelaColors.text),
                      ),
                    ),
                  ],
                ),
              ),
              if (_searchOpen)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
                  child: TextField(
                    key: const Key('live-search'),
                    controller: _search,
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(fontSize: 14, color: VelaColors.text),
                    decoration: InputDecoration(
                      hintText: l.liveSearchHint,
                      prefixIcon: Icon(Icons.search_rounded, size: 20, color: VelaColors.faint),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              icon: Icon(Icons.close_rounded, size: 18, color: VelaColors.muted),
                              onPressed: () => setState(_search.clear),
                              tooltip: l.commonClear,
                            ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              Expanded(child: _buildBody(context, state, all, groups, selected)),
            ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, AppState state, List<IptvChannel> all, List<String> groups, String? selected) {
    final l = AppL10n.of(context);
    if (!state.hasLiveSources) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 70),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EmptyState(
                icon: Icons.live_tv_rounded,
                title: l.liveNoSourcesTitle,
                message: l.liveNoSourcesBody,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: Column(
                  children: [
                    PrimaryButton(
                      label: l.settingsAddM3u,
                      icon: Icons.playlist_add_rounded,
                      height: 50,
                      onTap: _addPlaylist,
                    ),
                    const SizedBox(height: 10),
                    GhostButton(
                      label: l.settingsAddXtream,
                      icon: Icons.cast_connected_rounded,
                      onTap: _addXtream,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    if ((state.playlistsLoading || state.xtreamLoading) && all.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4)),
            SizedBox(height: 16),
            Text(l.liveLoading, style: TextStyle(color: VelaColors.muted, fontSize: 13)),
          ],
        ),
      );
    }
    if (all.isEmpty) {
      final allErrors = [...state.playlistErrors.values, ...state.xtreamErrors.values];
      final firstError = allErrors.isNotEmpty ? allErrors.first : null;
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 70),
          child: EmptyState(
            icon: Icons.playlist_remove_rounded,
            title: l.liveLoadFailedTitle,
            message: firstError ?? l.liveLoadFailedBody,
            actionLabel: l.homeTryAgain,
            onAction: () => state.refreshLiveSources(),
          ),
        ),
      );
    }

    final query = _search.text.trim().toLowerCase();
    final filtered = all.where((c) {
      if (selected == _favoritesKey) {
        if (!state.isFavoriteChannel(c.id)) return false;
      } else if (selected != null && c.group != selected) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack = '${c.name} ${c.group} ${c.playlistName ?? ''}'.toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    final now = DateTime.now();
    final emptyState = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 70),
        child: EmptyState(
          compact: true,
          icon: selected == _favoritesKey
              ? Icons.star_border_rounded
              : query.isNotEmpty
                  ? Icons.search_off_rounded
                  : Icons.tv_off_rounded,
          title: selected == _favoritesKey
              ? l.liveNoFavourites
              : query.isNotEmpty
                  ? l.liveNoMatches
                  : l.liveNoGroupChannels,
          message: selected == _favoritesKey
              ? l.liveNoFavouritesBody
              : query.isNotEmpty
                  ? l.liveNoMatchesBody
                  : l.liveNoGroupBody,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            children: [
              _GroupChip(label: l.liveAll, selected: selected == null, onTap: () => setState(() => _group = null)),
              const SizedBox(width: 8),
              _GroupChip(
                label: l.liveFavourites,
                selected: selected == _favoritesKey,
                onTap: () => setState(() => _group = _favoritesKey),
              ),
              for (final g in groups) ...[
                const SizedBox(width: 8),
                _GroupChip(label: g, selected: selected == g, onTap: () => setState(() => _group = g)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _guideMode
              ? _GuideView(
                  channels: filtered.take(200).toList(),
                  epg: state.epg,
                  epgLoading: state.epgLoading,
                  epgError: state.epgError,
                  onPlay: _playChannel,
                  onProgrammeTap: _showProgrammeSheet,
                )
              : filtered.isEmpty
                  ? emptyState
                  : ListView.separated(
                      key: const PageStorageKey('live-channel-list'),
                      padding: const EdgeInsets.fromLTRB(22, 6, 22, 124),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final c = filtered[index];
                        final programmes = state.epg.forChannel(tvgId: c.tvgId, channelId: c.id, name: c.name);
                        final current = currentProgramme(programmes, now);
                        final next = nextProgramme(programmes, now);
                        return _ChannelTile(
                          channel: c,
                          number: state.channels.indexWhere((x) => x.id == c.id) + 1,
                          favorite: state.isFavoriteChannel(c.id),
                          now: current,
                          next: next,
                          nowTime: now,
                          onTap: () => _playChannel(c),
                          onToggleFavorite: () => state.toggleFavoriteChannel(c.id),
                          onNowTap: current == null ? null : () => _showProgrammeSheet(c, current),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

String _two(int v) => v.toString().padLeft(2, '0');

String _clock(DateTime local) => '${_two(local.hour)}:${_two(local.minute)}';

String _formatRange(EpgProgramme p) {
  final a = p.start.toLocal();
  final b = p.stop.toLocal();
  return '${_clock(a)} – ${_clock(b)}';
}

// ------------------------------------------------------------------ channel list tile

class _ChannelTile extends StatelessWidget {
  const _ChannelTile({
    required this.channel,
    required this.number,
    required this.favorite,
    required this.now,
    required this.next,
    required this.nowTime,
    required this.onTap,
    required this.onToggleFavorite,
    this.onNowTap,
  });

  final IptvChannel channel;
  final int number;
  final bool favorite;
  final EpgProgramme? now;
  final EpgProgramme? next;
  final DateTime nowTime;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final VoidCallback? onNowTap;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final logo = channel.logo;
    double? progress;
    if (now != null) {
      final total = now!.stop.difference(now!.start).inMilliseconds;
      if (total > 0) {
        progress = (nowTime.difference(now!.start).inMilliseconds / total).clamp(0.0, 1.0);
      }
    }
    return Material(
      color: VelaColors.tint(0.035),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: VelaColors.tint(0.06)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
          // Mid-rotation / split-screen layouts can briefly be very narrow:
          // drop the play bubble first, then the logo, so the row never
          // overflows.
          child: LayoutBuilder(builder: (context, tile) {
            final hidePlay = tile.maxWidth < 190;
            final hideLogo = tile.maxWidth < 130;
            return Row(
            children: [
              if (!hideLogo) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AddonLetterBadge(name: channel.name, size: 46),
                      if (logo != null && logo.isNotEmpty)
                        Image.network(
                          logo,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          frameBuilder: (context, child, frame, wasSync) => AnimatedOpacity(
                            opacity: wasSync || frame != null ? 1 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: child,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '#$number',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: VelaColors.faint),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            channel.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, letterSpacing: -0.1),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${channel.group} · ${channel.playlistName ?? l.navLiveTv}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: VelaColors.faint),
                    ),
                    if (now != null) ...[
                      const SizedBox(height: 5),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onNowTap,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.liveNow(now!.title),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: VelaColors.accentText),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l.liveNext(next?.title ?? l.liveNoMoreListings),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: VelaColors.muted),
                            ),
                            if (progress != null) ...[
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 2.5,
                                  backgroundColor: VelaColors.tint(0.08),
                                  valueColor: AlwaysStoppedAnimation(VelaColors.accent),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: onToggleFavorite,
                tooltip: favorite ? l.liveRemoveFav : l.liveAddFav,
                icon: Icon(
                  favorite ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 22,
                  color: favorite ? VelaColors.gold : VelaColors.muted,
                ),
              ),
              if (!hidePlay)
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: VelaColors.accent.withValues(alpha: 0.15)),
                  child: Icon(Icons.play_arrow_rounded, size: 20, color: VelaColors.accent2),
                ),
            ],
          );
          }),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ TV guide

class _GuideView extends StatelessWidget {
  const _GuideView({
    required this.channels,
    required this.epg,
    required this.epgLoading,
    required this.epgError,
    required this.onPlay,
    required this.onProgrammeTap,
  });

  final List<IptvChannel> channels;
  final EpgData epg;
  final bool epgLoading;
  final String? epgError;
  final ValueChanged<IptvChannel> onPlay;
  final void Function(IptvChannel channel, EpgProgramme programme) onProgrammeTap;

  static const _hours = 24;
  static const _pxPerHour = 150.0;
  static const _rowHeight = 64.0;
  static const _headerHeight = 34.0;
  static const _channelColWidth = 104.0;

  static const _blockColors = [
    Color(0x33FF8A5C),
    Color(0x337BE0D0),
    Color(0x336AA9FF),
    Color(0x33FFD27A),
    Color(0x339F8CFF),
    Color(0x33FF7DA8),
  ];

  static const _blockBorders = [
    Color(0x55FF8A5C),
    Color(0x557BE0D0),
    Color(0x556AA9FF),
    Color(0x55FFD27A),
    Color(0x559F8CFF),
    Color(0x55FF7DA8),
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final now = DateTime.now();
    // Start 30 minutes before the current half-hour so "now" sits near the
    // left of the guide and the next couple of hours are visible on a phone.
    final halfHour = DateTime(now.year, now.month, now.day, now.hour, now.minute < 30 ? 0 : 30);
    final windowStart = halfHour.subtract(const Duration(minutes: 30));
    final totalWidth = _hours * _pxPerHour;
    final pxPerMinute = _pxPerHour / 60.0;
    final rows = [
      for (final c in channels)
        (channel: c, programmes: epg.forChannel(tvgId: c.tvgId, channelId: c.id, name: c.name)),
    ];

    if (rows.every((r) => r.programmes.isEmpty)) {
      if (epgLoading) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4)),
              SizedBox(height: 16),
              Text(l.liveLoadingGuide, style: TextStyle(color: VelaColors.muted, fontSize: 13)),
            ],
          ),
        );
      }
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 80),
          child: EmptyState(
            compact: true,
            icon: Icons.calendar_month_outlined,
            title: l.liveNoGuideData,
            message: epgError ?? l.liveNoGuideBody,
          ),
        ),
      );
    }

    final nowX = (now.difference(windowStart).inMinutes * pxPerMinute).clamp(0.0, totalWidth);
    return SingleChildScrollView(
      key: const Key('tv-guide'),
      scrollDirection: Axis.vertical,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 124),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Fixed channel column
            SizedBox(
              width: _channelColWidth,
              child: Column(
                children: [
                  Container(
                    height: _headerHeight,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 16),
                    child: Text(
                      l.liveGuide,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: VelaColors.faint),
                    ),
                  ),
                  for (final row in rows) _GuideChannelCell(channel: row.channel, onTap: () => onPlay(row.channel)),
                ],
              ),
            ),
            // Horizontally scrollable timeline
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: totalWidth,
                  child: Stack(
                    children: [
                      Column(
                        children: [
                          SizedBox(
                            height: _headerHeight,
                            child: Stack(
                              children: [
                                for (var h = 0; h < _hours; h++)
                                  Positioned(
                                    left: h * _pxPerHour + 8,
                                    top: 9,
                                    child: Text(
                                      _clock(windowStart.add(Duration(hours: h))),
                                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: VelaColors.faint),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          for (var r = 0; r < rows.length; r++)
                            _GuideProgrammeRow(
                              channel: rows[r].channel,
                              rowIndex: r,
                              programmes: rows[r].programmes,
                              windowStart: windowStart,
                              pxPerMinute: pxPerMinute,
                              totalWidth: totalWidth,
                              now: now,
                              rowHeight: _rowHeight,
                              colors: _blockColors,
                              borders: _blockBorders,
                              onProgrammeTap: onProgrammeTap,
                            ),
                        ],
                      ),
                      Positioned(
                        left: nowX,
                        top: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          child: Container(width: 1.5, color: const Color(0xCCFF6B3D)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideChannelCell extends StatelessWidget {
  const _GuideChannelCell({required this.channel, required this.onTap});

  final IptvChannel channel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _GuideView._rowHeight,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: VelaColors.tint(0.05))),
            ),
            padding: const EdgeInsets.only(left: 10, right: 6),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 26,
                    height: 26,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AddonLetterBadge(name: channel.name, size: 26),
                        if (channel.logo != null && channel.logo!.isNotEmpty)
                          Image.network(
                            channel.logo!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    channel.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuideProgrammeRow extends StatelessWidget {
  const _GuideProgrammeRow({
    required this.channel,
    required this.rowIndex,
    required this.programmes,
    required this.windowStart,
    required this.pxPerMinute,
    required this.totalWidth,
    required this.now,
    required this.rowHeight,
    required this.colors,
    required this.borders,
    required this.onProgrammeTap,
  });

  final IptvChannel channel;
  final int rowIndex;
  final List<EpgProgramme> programmes;
  final DateTime windowStart;
  final double pxPerMinute;
  final double totalWidth;
  final DateTime now;
  final double rowHeight;
  final List<Color> colors;
  final List<Color> borders;
  final void Function(IptvChannel channel, EpgProgramme programme) onProgrammeTap;

  @override
  Widget build(BuildContext context) {
    final windowEnd = windowStart.add(const Duration(hours: _GuideView._hours));
    final visible = <({EpgProgramme programme, int index})>[];
    for (var i = 0; i < programmes.length; i++) {
      final p = programmes[i];
      if (!p.stop.isAfter(windowStart) || !p.start.isBefore(windowEnd)) continue;
      visible.add((programme: p, index: i));
    }

    return SizedBox(
      height: rowHeight,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: VelaColors.tint(0.05))),
              ),
            ),
          ),
          if (visible.isEmpty)
            Positioned(
              left: 12,
              top: 24,
              child: Text(AppL10n.of(context).liveNoListings, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
            ),
          for (final item in visible) _block(item.programme, item.index),
        ],
      ),
    );
  }

  Widget _block(EpgProgramme p, int programmeIndex) {
    final startMin = p.start.difference(windowStart).inMinutes.toDouble() * pxPerMinute;
    final endMin = p.stop.difference(windowStart).inMinutes.toDouble() * pxPerMinute;
    final left = math.max(0.0, startMin);
    final right = math.min(totalWidth, endMin);
    if (right <= left) return const SizedBox.shrink();
    final width = math.max(18.0, right - left - 3);
    final isNow = p.isNowAt(now);
    final isPast = !p.stop.isAfter(now);
    final colorIdx = (rowIndex + programmeIndex) % colors.length;

    return Positioned(
      left: left,
      top: 6,
      width: width,
      height: _GuideView._rowHeight - 12,
      child: Opacity(
        opacity: isPast ? 0.45 : 1,
        child: Material(
          color: isNow ? VelaColors.accent.withValues(alpha: 0.22) : colors[colorIdx],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: isNow ? VelaColors.accent : borders[colorIdx], width: isNow ? 1.4 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onProgrammeTap(channel, p),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.18,
                      color: isNow ? VelaColors.accentText : VelaColors.text,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatRange(p),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    softWrap: false,
                    style: TextStyle(fontSize: 9, color: VelaColors.muted, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupChip extends StatelessWidget {
  const _GroupChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? VelaColors.accent : VelaColors.tint(0.05),
      shape: StadiumBorder(side: BorderSide(color: selected ? VelaColors.accent : VelaColors.tint(0.08))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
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
    );
  }
}
