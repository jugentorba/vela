import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/add_playlist_sheet.dart';
import '../widgets/common.dart';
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
      showVelaSnack(context, 'Added ${cfg.name} · $count channels');
    }
  }

  Future<void> _playChannel(IptvChannel channel) async {
    final candidate = StreamCandidate(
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
    final item = MediaItem(
      id: 'live:${channel.id}',
      type: 'channel',
      name: channel.name,
      poster: channel.logo,
    );
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        item: item,
        type: 'channel',
        streamId: item.id,
        displayTitle: channel.name,
        preCandidates: [candidate],
        isLive: true,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final all = state.channels;
    final groups = state.channelGroups;
    var selected = _group;
    if (selected != null && selected != _favoritesKey && !groups.contains(selected)) {
      selected = null;
    }
    final enabledPlaylists = state.playlists.where((p) => p.enabled).length;

    return Stack(
      fit: StackFit.expand,
      children: [
        const GlowBackdrop(intensity: 0.55),
        SafeArea(
          bottom: false,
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
                          const Text('Live TV', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1.0)),
                          const SizedBox(height: 3),
                          Text(
                            state.hasPlaylists
                                ? '${all.length} channels · $enabledPlaylists playlist${enabledPlaylists == 1 ? '' : 's'}'
                                : 'Your own M3U channels',
                            style: const TextStyle(fontSize: 12, color: VelaColors.muted, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    GlassIconButton(
                      icon: _searchOpen ? Icons.close_rounded : Icons.search_rounded,
                      tooltip: _searchOpen ? 'Close search' : 'Search channels',
                      onDark: false,
                      onTap: () => setState(() {
                        _searchOpen = !_searchOpen;
                        if (!_searchOpen) _search.clear();
                      }),
                    ),
                    const SizedBox(width: 8),
                    GlassIconButton(
                      icon: Icons.playlist_add_rounded,
                      tooltip: 'Add M3U playlist',
                      onDark: false,
                      onTap: _addPlaylist,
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
                    style: const TextStyle(fontSize: 14, color: VelaColors.text),
                    decoration: InputDecoration(
                      hintText: 'Search channels or groups…',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20, color: VelaColors.faint),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18, color: VelaColors.muted),
                              onPressed: () => setState(_search.clear),
                              tooltip: 'Clear',
                            ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              Expanded(child: _buildBody(context, state, all, groups, selected)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, AppState state, List<IptvChannel> all, List<String> groups, String? selected) {
    if (!state.hasPlaylists) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 70),
          child: EmptyState(
            icon: Icons.live_tv_rounded,
            title: 'No playlists yet',
            message: 'Add your own M3U playlist link to bring channels and groups into Live TV. Vela ships with no channels.',
            actionLabel: 'Add M3U playlist',
            onAction: _addPlaylist,
          ),
        ),
      );
    }
    if (state.playlistsLoading && all.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4)),
            SizedBox(height: 16),
            Text('Loading playlists…', style: TextStyle(color: VelaColors.muted, fontSize: 13)),
          ],
        ),
      );
    }
    if (all.isEmpty) {
      final firstError = state.playlistErrors.values.isNotEmpty ? state.playlistErrors.values.first : null;
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 70),
          child: EmptyState(
            icon: Icons.playlist_remove_rounded,
            title: 'Couldn\'t load your playlists',
            message: firstError ?? 'Your playlists did not return any channels.',
            actionLabel: 'Try again',
            onAction: () => state.refreshPlaylists(),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            children: [
              _GroupChip(label: 'All', selected: selected == null, onTap: () => setState(() => _group = null)),
              const SizedBox(width: 8),
              _GroupChip(
                label: '★ Favourites',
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
          child: filtered.isEmpty
              ? Center(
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
                          ? 'No favourites yet'
                          : query.isNotEmpty
                              ? 'No channels match'
                              : 'No channels in this group',
                      message: selected == _favoritesKey
                          ? 'Tap the star on any channel to pin it here.'
                          : query.isNotEmpty
                              ? 'Try a different channel or group name.'
                              : 'Pick another group above.',
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 124),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final c = filtered[index];
                    return _ChannelTile(
                      channel: c,
                      favorite: state.isFavoriteChannel(c.id),
                      onTap: () => _playChannel(c),
                      onToggleFavorite: () => state.toggleFavoriteChannel(c.id),
                    );
                  },
                ),
        ),
      ],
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
      color: selected ? VelaColors.accent : Colors.white.withValues(alpha: 0.05),
      shape: StadiumBorder(side: BorderSide(color: selected ? VelaColors.accent : Colors.white.withValues(alpha: 0.08))),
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

class _ChannelTile extends StatelessWidget {
  const _ChannelTile({
    required this.channel,
    required this.favorite,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final IptvChannel channel;
  final bool favorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final logo = channel.logo;
    return Material(
      color: Colors.white.withValues(alpha: 0.035),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
          child: Row(
            children: [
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channel.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, letterSpacing: -0.1),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${channel.group} · ${channel.playlistName ?? 'Live TV'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: VelaColors.faint),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onToggleFavorite,
                tooltip: favorite ? 'Remove from favourites' : 'Add to favourites',
                icon: Icon(
                  favorite ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 22,
                  color: favorite ? VelaColors.gold : VelaColors.muted,
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(shape: BoxShape.circle, color: VelaColors.accent.withValues(alpha: 0.15)),
                child: const Icon(Icons.play_arrow_rounded, size: 20, color: VelaColors.accent2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
