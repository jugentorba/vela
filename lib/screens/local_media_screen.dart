import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/download_sheet.dart';
import 'player_screen.dart';


String _formatSize(int bytes) {
  if (bytes >= 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '$bytes B';
}

/// Stream candidate for a device-local video file (played from its private
/// copy inside Vela's app storage).
StreamCandidate localFileCandidate(LocalMediaFile file) => StreamCandidate(
      addonName: 'Local files',
      addonUrl: 'local',
      url: '',
      name: 'Local file',
      title: file.name,
      score: 1,
      playable: true,
      localPath: file.path,
    );

/// Playback target for a device-local video file, usable inside a playlist
/// queue so autoplay can move on to the next local file.
PlaybackTarget localFileTarget(LocalMediaFile file) {
  final candidate = localFileCandidate(file);
  final item = MediaItem(id: 'local:${file.id}', type: 'local', name: file.name);
  return PlaybackTarget(
    streamId: item.id,
    displayTitle: file.name,
    item: item,
    preCandidates: [candidate],
  );
}

/// Opens the player for [file]. When [queue] is given, every local file in it
/// is queued in order (starting at [file]) so autoplay continues to the next
/// local video when this one ends.
void playLocalFile(BuildContext context, LocalMediaFile file, {List<LocalMediaFile>? queue}) {
  var files = (queue == null || queue.isEmpty) ? <LocalMediaFile>[file] : List<LocalMediaFile>.of(queue);
  var index = files.indexWhere((f) => f.id == file.id);
  if (index < 0) {
    files = <LocalMediaFile>[file];
    index = 0;
  }
  final targets = files.map(localFileTarget).toList();
  final start = targets[index];
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => PlayerScreen(
      item: start.item,
      type: 'local',
      streamId: start.streamId,
      displayTitle: start.displayTitle,
      preCandidates: start.preCandidates,
      queue: targets,
      queueIndex: index,
    ),
  ));
}

/// Device-local video files: pick with the native picker, copy into app
/// private storage and play directly. Nothing is uploaded or synced.
class LocalMediaScreen extends StatefulWidget {
  const LocalMediaScreen({super.key});

  @override
  State<LocalMediaScreen> createState() => _LocalMediaScreenState();
}

class _LocalMediaScreenState extends State<LocalMediaScreen> {
  bool _importing = false;

  Future<void> _pick() async {
    if (_importing) return;
    setState(() => _importing = true);
    try {
      final files = await FilePicker.pickFiles(type: FileType.video);
      if (files.isEmpty) return;
      var added = 0;
      for (final file in files) {
        if (!mounted) return;
        final saved = await context.read<AppState>().importLocalMediaStream(
              file.readAsByteStream(),
              name: file.name,
            );
        if (saved != null) added++;
      }
      if (!mounted) return;
      if (added > 0) {
        showVelaSnack(context, AppL10n.of(context).localAddedCount(added));
      } else {
        showVelaSnack(context, AppL10n.of(context).localImportFailed);
      }
    } catch (_) {
      if (mounted) showVelaSnack(context, AppL10n.of(context).localPickFailed);
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _delete(LocalMediaFile file) async {
    final state = context.read<AppState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VelaColors.surface,
        title: Text(AppL10n.of(dialogContext).localRemoveTitle, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
        content: Text(
          AppL10n.of(dialogContext).localRemoveBody(file.name),
          style: TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(AppL10n.of(dialogContext).commonCancel)),
          TextButton(
            key: const Key('confirm-delete-local'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(AppL10n.of(dialogContext).localRemove, style: TextStyle(color: VelaColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.removeLocalMedia(file.id);
      if (mounted) showVelaSnack(context, AppL10n.of(context).localRemovedName(file.name));
    }
  }

  void _play(LocalMediaFile file) {
    playLocalFile(context, file, queue: context.read<AppState>().localMedia);
  }

  Future<void> _downloadFromLink() async {
    final request = await showDownloadSheet(context);
    if (request == null || !mounted) return;
    final state = context.read<AppState>();
    final task = await state.startDownload(request.url, name: request.name.isEmpty ? null : request.name);
    if (task != null && mounted) {
      showVelaSnack(context, AppL10n.of(context).downloadStarted(task.name));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final files = state.localMedia;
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
                    child: Text(l.localTitle, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 40),
                children: [
                  Text(
                    l.localSubtitle,
                    style: TextStyle(fontSize: 13, height: 1.5, color: VelaColors.muted),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    key: const Key('local-pick-files'),
                    label: l.localAddButton,
                    icon: Icons.video_call_outlined,
                    loading: _importing,
                    height: 52,
                    onTap: _importing ? null : _pick,
                  ),
                  const SizedBox(height: 8),
                  GhostButton(
                    key: const Key('local-download-link'),
                    label: l.downloadButton,
                    icon: Icons.download_rounded,
                    height: 46,
                    onTap: _importing ? null : _downloadFromLink,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.localNote,
                    style: TextStyle(fontSize: 11.5, height: 1.45, color: VelaColors.faint),
                  ),
                  const SizedBox(height: 18),
                  if (state.downloads.isNotEmpty) ...[
                    Text(
                      l.downloadSectionTitle,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: VelaColors.muted, letterSpacing: 0.6),
                    ),
                    const SizedBox(height: 8),
                    for (final task in state.downloads) _DownloadTile(task: task),
                    const SizedBox(height: 12),
                  ],
                  if (files.isEmpty)
                    Container(
                      key: const Key('local-empty'),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: VelaColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: VelaColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.folder_open_outlined, size: 22, color: VelaColors.faint),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l.localEmpty,
                              style: TextStyle(fontSize: 12.5, height: 1.45, color: VelaColors.muted),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final f in files) ...[
                      Material(
                        color: VelaColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(color: VelaColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: ValueKey('local-file-${f.id}'),
                          onTap: () => _play(f),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(13, 11, 4, 11),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: VelaColors.accent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Icon(Icons.movie_outlined, size: 21, color: VelaColors.accent2),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        f.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_formatSize(f.sizeBytes)} · on this device',
                                        style: TextStyle(fontSize: 11.5, color: VelaColors.faint),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Play',
                                  onPressed: () => _play(f),
                                  icon: Icon(Icons.play_arrow_rounded, size: 24, color: VelaColors.accent),
                                ),
                                IconButton(
                                  key: ValueKey('local-delete-${f.id}'),
                                  tooltip: l.localRemoveTooltip,
                                  onPressed: () => _delete(f),
                                  icon: Icon(Icons.delete_outline_rounded, size: 20, color: VelaColors.muted),
                                ),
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


/// One row of the Downloads section: live progress with cancel while active,
/// or a status line with dismiss once done/failed/canceled.
class _DownloadTile extends StatelessWidget {
  const _DownloadTile({required this.task});

  final DownloadTask task;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final state = context.read<AppState>();
    final progress = task.progress;
    final active = task.isActive;
    final failed = task.status == DownloadStatus.failed;
    final done = task.status == DownloadStatus.done;
    final statusText = active
        ? (progress != null
            ? l.downloadOfTotal(_formatSize(task.receivedBytes), _formatSize(task.totalBytes))
            : _formatSize(task.receivedBytes))
        : done
            ? l.downloadStatusSaved
            : failed
                ? (task.error == null ? l.downloadStatusFailed : localizedDownloadError(l, task.error!))
                : l.downloadStatusCanceled;
    return Container(
      key: ValueKey('download-task-${task.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(13, 10, 6, 10),
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: failed ? VelaColors.dangerText.withValues(alpha: 0.45) : VelaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                done ? Icons.download_done_rounded : failed ? Icons.error_outline_rounded : Icons.downloading_rounded,
                size: 20,
                color: done ? VelaColors.positive : failed ? VelaColors.dangerText : VelaColors.accent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusText,
                      key: ValueKey('download-status-${task.id}'),
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: failed ? VelaColors.dangerText : done ? VelaColors.positive : VelaColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (active)
                IconButton(
                  key: ValueKey('download-cancel-${task.id}'),
                  tooltip: l.downloadCancel,
                  onPressed: () => state.cancelDownload(task.id),
                  icon: Icon(Icons.close_rounded, size: 20, color: VelaColors.muted),
                )
              else
                IconButton(
                  key: ValueKey('download-dismiss-${task.id}'),
                  tooltip: l.downloadDismiss,
                  onPressed: () => state.dismissDownload(task.id),
                  icon: Icon(Icons.close_rounded, size: 20, color: VelaColors.muted),
                ),
            ],
          ),
          if (active) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: VelaColors.tint(0.08),
                  color: VelaColors.accent,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
