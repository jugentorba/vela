import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/jellyfin_client.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'player_screen.dart';

/// Lists movies and episodes from a Jellyfin/Emby server and plays them.
class JellyfinBrowserScreen extends StatefulWidget {
  const JellyfinBrowserScreen({super.key, required this.server});

  final MediaServerConfig server;

  @override
  State<JellyfinBrowserScreen> createState() => _JellyfinBrowserScreenState();
}

class _JellyfinBrowserScreenState extends State<JellyfinBrowserScreen> {
  List<JellyfinItem> _items = const [];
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
      final items = await context.read<AppState>().browseJellyfin(widget.server);
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } on JellyfinException catch (e) {
      if (!mounted) return;
      setState(() {
        _items = const [];
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _items = const [];
        _loading = false;
        _error = 'Could not load this library.';
      });
    }
  }

  void _play(JellyfinItem item) {
    final server = widget.server;
    final label = JellyfinClient.kindLabel(server.kind);
    final candidate = StreamCandidate(
      addonName: server.displayName,
      addonUrl: server.url,
      url: item.streamUrl,
      name: label,
      title: item.displayName,
      qualityTag: label,
      score: 1,
      playable: true,
    );
    final media = MediaItem(id: '${server.kind}:${item.id}', type: 'server', name: item.displayName, poster: item.posterUrl);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        item: media,
        type: 'server',
        streamId: media.id,
        displayTitle: item.displayName,
        preCandidates: [candidate],
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final server = widget.server;
    final label = JellyfinClient.kindLabel(server.kind);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  GlassIconButton(key: const Key('jellyfin-back'), icon: Icons.arrow_back_rounded, tooltip: 'Back', onDark: false, onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(server.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
                        Text('$label · ${server.username}@${server.host}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                      ],
                    ),
                  ),
                  GlassIconButton(
                    key: const Key('jellyfin-refresh'),
                    icon: Icons.refresh_rounded,
                    tooltip: 'Refresh library',
                    onDark: false,
                    onTap: _loading ? null : _load,
                  ),
                ],
              ),
            ),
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
                                GhostButton(label: 'Try again', icon: Icons.refresh_rounded, height: 44, onTap: _load),
                              ],
                            ),
                          ),
                        )
                      : _items.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(28),
                                child: Text(
                                  'No movies or episodes in this library yet.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 13, color: VelaColors.muted),
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(22, 12, 22, 36),
                              itemCount: _items.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final item = _items[index];
                                return Material(
                                  color: VelaColors.surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    side: const BorderSide(color: VelaColors.border),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    key: ValueKey('jellyfin-item-${item.id}'),
                                    onTap: () => _play(item),
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                                      child: Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(10),
                                            child: SizedBox(
                                              width: 64,
                                              height: 92,
                                              child: item.posterUrl != null
                                                  ? Image.network(
                                                      item.posterUrl!,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, _, _) => _posterFallback(),
                                                    )
                                                  : _posterFallback(),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(item.displayName, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                                                const SizedBox(height: 4),
                                                Text(item.subtitle, style: const TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                                              ],
                                            ),
                                          ),
                                          Icon(Icons.play_arrow_rounded, size: 28, color: VelaColors.accent),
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
    );
  }

  static Widget _posterFallback() {
    return Container(
      color: VelaColors.surface2,
      alignment: Alignment.center,
      child: const Icon(Icons.movie_outlined, color: VelaColors.faint, size: 26),
    );
  }
}
