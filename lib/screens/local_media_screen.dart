import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'player_screen.dart';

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
        showVelaSnack(context, 'Added $added local file${added == 1 ? '' : 's'}');
      } else {
        showVelaSnack(context, 'Could not import that file. Check its format or size (max 4 GB).');
      }
    } catch (_) {
      if (mounted) showVelaSnack(context, 'Could not pick files on this device.');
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
        title: const Text('Remove local file?', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
        content: Text(
          'This deletes Vela’s copied version of “${file.name}” from this device. The original file where you picked it is not touched.',
          style: const TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel')),
          TextButton(
            key: const Key('confirm-delete-local'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove', style: TextStyle(color: Color(0xFFFF6B6B))),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.removeLocalMedia(file.id);
      if (mounted) showVelaSnack(context, 'Removed ${file.name}');
    }
  }

  void _play(LocalMediaFile file) {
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

  static String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final files = state.localMedia;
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
                    tooltip: 'Back',
                    onDark: false,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('Local files', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 40),
                children: [
                  const Text(
                    'Play videos stored on this device. Picked files are copied into Vela’s private storage on this device only — they are never uploaded or cloud-synced.',
                    style: TextStyle(fontSize: 13, height: 1.5, color: VelaColors.muted),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    key: const Key('local-pick-files'),
                    label: 'Add video files',
                    icon: Icons.video_call_outlined,
                    loading: _importing,
                    height: 52,
                    onTap: _importing ? null : _pick,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Uses the system picker. Max 4 GB per file. Playback uses the device video player (MP4/HLS and whatever the platform supports).',
                    style: TextStyle(fontSize: 11.5, height: 1.45, color: VelaColors.faint),
                  ),
                  const SizedBox(height: 18),
                  if (files.isEmpty)
                    Container(
                      key: const Key('local-empty'),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: VelaColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: VelaColors.border),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.folder_open_outlined, size: 22, color: VelaColors.faint),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No local files yet. Tap Add video files to pick videos from this device.',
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
                          side: const BorderSide(color: VelaColors.border),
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
                                        style: const TextStyle(fontSize: 11.5, color: VelaColors.faint),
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
                                  tooltip: 'Remove local file',
                                  onPressed: () => _delete(f),
                                  icon: const Icon(Icons.delete_outline_rounded, size: 20, color: VelaColors.muted),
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
