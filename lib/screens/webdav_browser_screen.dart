import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/webdav_client.dart';
import '../l10n/l10n.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'player_screen.dart';

/// Browses folders in a connected WebDAV server and plays its video files.
class WebDavBrowserScreen extends StatefulWidget {
  const WebDavBrowserScreen({super.key, required this.server});

  final MediaServerConfig server;

  @override
  State<WebDavBrowserScreen> createState() => _WebDavBrowserScreenState();
}

class _WebDavBrowserScreenState extends State<WebDavBrowserScreen> {
  final List<({String? url, String title})> _trail = [];
  List<WebDavEntry> _entries = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _trail.add((url: null, title: widget.server.displayName));
    _load(null);
  }

  Future<void> _load(String? url) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await context.read<AppState>().browseWebDav(widget.server, folderUrl: url);
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _loading = false;
      });
    } on WebDavException catch (e) {
      if (!mounted) return;
      setState(() {
        _entries = const [];
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _entries = const [];
        _loading = false;
        _error = AppL10n.of(context).wdBrowseError;
      });
    }
  }

  void _openFolder(WebDavEntry dir) {
    _trail.add((url: dir.url, title: dir.name));
    _load(dir.url);
  }

  void _goBack() {
    if (_trail.length > 1) {
      _trail.removeLast();
      _load(_trail.last.url);
    } else {
      Navigator.of(context).pop();
    }
  }

  void _play(WebDavEntry file) {
    final server = widget.server;
    final candidate = StreamCandidate(
      addonName: server.displayName,
      addonUrl: server.url,
      url: file.url,
      name: 'WebDAV',
      title: file.name,
      qualityTag: 'WebDAV',
      score: 1,
      playable: true,
      headers: {'Authorization': WebDavClient.basicAuth(server.username, server.password)},
    );
    final item = MediaItem(id: 'webdav:${server.id}:${file.url}', type: 'webdav', name: file.name);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        item: item,
        type: 'webdav',
        streamId: item.id,
        displayTitle: file.name,
        preCandidates: [candidate],
      ),
    ));
  }

  Future<void> _download(WebDavEntry file) async {
    final state = context.read<AppState>();
    final headers = {'Authorization': WebDavClient.basicAuth(widget.server.username, widget.server.password)};
    // Your own WebDAV server: the URL is trusted for downloads (still must be
    // http(s) and return an actual video file, never HTML/a playlist).
    final task = await state.startDownload(file.url, name: file.name, headers: headers, trustedSource: true);
    if (task != null && mounted) {
      showVelaSnack(context, AppL10n.of(context).downloadStarted(task.name));
    }
  }

  static String _formatSize(int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    if (bytes >= 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  @override
  Widget build(BuildContext context) {
    final current = _trail.last.title;
    final l = AppL10n.of(context);
    final visible = [
      for (final e in _entries)
        if (e.isDirectory || WebDavClient.isVideoFile(e.name)) e,
    ];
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
                    tooltip: _trail.length > 1 ? l.wdUp : l.commonBack,
                    onDark: false,
                    onTap: _goBack,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(current, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
                        Text(
                          _trail.length > 1 ? 'WebDAV · ${widget.server.displayName}' : 'WebDAV · ${widget.server.username}@${widget.server.host}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: VelaColors.faint),
                        ),
                      ],
                    ),
                  ),
                  GlassIconButton(
                    key: const Key('webdav-refresh'),
                    icon: Icons.refresh_rounded,
                    tooltip: l.wdRefreshFolder,
                    onDark: false,
                    onTap: _loading ? null : () => _load(_trail.last.url),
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
                                Icon(Icons.cloud_off_rounded, size: 34, color: VelaColors.faint),
                                const SizedBox(height: 12),
                                Text(_error!, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted)),
                                const SizedBox(height: 14),
                                GhostButton(label: l.homeTryAgain, icon: Icons.refresh_rounded, height: 44, onTap: () => _load(_trail.last.url)),
                              ],
                            ),
                          ),
                        )
                      : visible.isEmpty
                          ? Center(
                              child: Padding(
                                padding: EdgeInsets.all(28),
                                child: Text(
                                  l.wdEmpty,
                                  style: TextStyle(fontSize: 13, color: VelaColors.muted),
                                ),
                              ),
                            )
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(22, 10, 22, 36),
                              children: [
                                for (final e in visible) ...[
                                  Material(
                                    color: VelaColors.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      side: BorderSide(color: VelaColors.border),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      key: ValueKey(e.isDirectory ? 'webdav-folder-${e.name}' : 'webdav-file-${e.name}'),
                                      onTap: e.isDirectory ? () => _openFolder(e) : () => _play(e),
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(13, 11, 12, 11),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 40,
                                              height: 40,
                                              decoration: BoxDecoration(
                                                color: (e.isDirectory ? VelaColors.gold : VelaColors.accent).withValues(alpha: 0.12),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Icon(
                                                e.isDirectory ? Icons.folder_rounded : Icons.movie_outlined,
                                                size: 21,
                                                color: e.isDirectory ? VelaColors.gold : VelaColors.accent2,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(e.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                                  if (!e.isDirectory && _formatSize(e.sizeBytes).isNotEmpty)
                                                    Text(_formatSize(e.sizeBytes), style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                                                ],
                                              ),
                                            ),
                                            if (e.isDirectory)
                                              Icon(Icons.chevron_right_rounded, size: 22, color: VelaColors.faint)
                                            else ...[
                                              IconButton(
                                                key: ValueKey('webdav-download-${e.name}'),
                                                tooltip: l.downloadSubmit,
                                                onPressed: () => _download(e),
                                                icon: Icon(Icons.download_rounded, size: 21, color: VelaColors.muted),
                                              ),
                                              Icon(Icons.play_arrow_rounded, size: 26, color: VelaColors.accent),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                              ],
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
