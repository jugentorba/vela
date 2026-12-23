import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

Future<PlaylistConfig?> showAddPlaylistSheet(BuildContext context) {
  return showModalBottomSheet<PlaylistConfig>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AddPlaylistSheet(),
  );
}

class _AddPlaylistSheet extends StatefulWidget {
  const _AddPlaylistSheet();

  @override
  State<_AddPlaylistSheet> createState() => _AddPlaylistSheetState();
}

class _AddPlaylistSheetState extends State<_AddPlaylistSheet> {
  final _name = TextEditingController();
  final _url = TextEditingController();
  final _epg = TextEditingController();
  final _content = TextEditingController();
  bool _localMode = false;
  bool _accepted = false;
  bool _busy = false;
  String? _error;

  static const int _maxContentBytes = 2 * 1024 * 1024;

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    _epg.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    if (_busy) return;
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['m3u', 'm3u8', 'txt'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      final length = await file.length();
      if (length != null && length > _maxContentBytes) {
        setState(() => _error = 'That playlist file is too large (max 2 MB).');
        return;
      }
      final bytes = await file.readAsBytes();
      final text = utf8.decode(bytes, allowMalformed: true);
      if (!mounted) return;
      setState(() {
        _content.text = text;
        _error = null;
        if (_name.text.trim().isEmpty && file.name.isNotEmpty) {
          _name.text = file.name.replaceAll(RegExp(r'\.(m3u8?|txt)$', caseSensitive: false), '');
        }
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not read that file.');
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_accepted) {
      setState(() => _error = 'Please confirm you are allowed to use this playlist.');
      return;
    }
    if (_localMode) {
      if (_content.text.trim().isEmpty) {
        setState(() => _error = 'Paste an M3U playlist or choose a local .m3u file first.');
        return;
      }
    } else if (_url.text.trim().isEmpty) {
      setState(() => _error = 'Paste an M3U playlist link first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      final cfg = _localMode
          ? await state.addLocalPlaylist(_content.text, name: _name.text, epgUrl: _epg.text)
          : await state.addPlaylist(_url.text, name: _name.text, epgUrl: _epg.text);
      if (!mounted) return;
      Navigator.of(context).pop(cfg);
    } on PlaylistException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not add that playlist. Check the link and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: EdgeInsets.fromLTRB(22, 12, 22, 22 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(color: const Color(0xFF3A3B46), borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: VelaColors.accent.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(Icons.live_tv_rounded, color: VelaColors.accent2, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Add M3U playlist', style: velaH2(context)),
                      const SizedBox(height: 2),
                      Text(
                        _localMode
                            ? 'Paste M3U text or choose a local .m3u/.m3u8 file — channels stay on this device.'
                            : 'Add a playlist link — channels stay on this device.',
                        style: velaMutedStyle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _PlaylistModeButton(
                    key: const Key('playlist-mode-link'),
                    icon: Icons.link_rounded,
                    label: 'Link',
                    selected: !_localMode,
                    onTap: _busy
                        ? null
                        : () => setState(() {
                              _localMode = false;
                              _error = null;
                            }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PlaylistModeButton(
                    key: const Key('playlist-mode-local'),
                    icon: Icons.upload_file_rounded,
                    label: 'Local file or text',
                    selected: _localMode,
                    onTap: _busy
                        ? null
                        : () => setState(() {
                            _localMode = true;
                            _error = null;
                          }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('playlist-name'),
              controller: _name,
              enabled: !_busy,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: const InputDecoration(
                hintText: 'Name (optional)',
                prefixIcon: Icon(Icons.label_outline_rounded, size: 20, color: VelaColors.faint),
              ),
            ),
            const SizedBox(height: 10),
            if (_localMode) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('playlist-pick-file'),
                  onPressed: _busy ? null : _pickFile,
                  icon: const Icon(Icons.folder_open_rounded, size: 18),
                  label: const Text('Choose .m3u / .m3u8 file'),
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                key: const Key('playlist-local-content'),
                controller: _content,
                enabled: !_busy,
                keyboardType: TextInputType.multiline,
                minLines: 4,
                maxLines: 7,
                autocorrect: false,
                enableSuggestions: false,
                style: const TextStyle(fontSize: 12.5, color: VelaColors.text, height: 1.35),
                decoration: const InputDecoration(
                  hintText: '#EXTM3U\n#EXTINF:-1 tvg-id="news" group-title="News",News\nhttps://example.com/live.m3u8',
                  hintMaxLines: 3,
                ),
              ),
            ] else
              TextField(
                key: const Key('playlist-url'),
                controller: _url,
                enabled: !_busy,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enableSuggestions: false,
                onSubmitted: (_) => _submit(),
                style: const TextStyle(fontSize: 14, color: VelaColors.text),
                decoration: const InputDecoration(
                  hintText: 'https://example.com/playlist.m3u',
                  prefixIcon: Icon(Icons.link_rounded, size: 20, color: VelaColors.faint),
                ),
              ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('playlist-epg-url'),
              controller: _epg,
              enabled: !_busy,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              onSubmitted: (_) => _submit(),
              style: const TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: const InputDecoration(
                hintText: 'EPG / XMLTV link (optional)',
                helperText: 'Adds Now & Next and the TV guide. Taken from the playlist header if left empty.',
                helperStyle: TextStyle(fontSize: 11, color: VelaColors.faint, height: 1.3),
                helperMaxLines: 2,
                prefixIcon: Icon(Icons.calendar_month_outlined, size: 20, color: VelaColors.faint),
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              key: const Key('playlist-rights'),
              onTap: _busy ? null : () => setState(() => _accepted = !_accepted),
              behavior: HitTestBehavior.opaque,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 22,
                    height: 22,
                    margin: const EdgeInsets.only(top: 1),
                    decoration: BoxDecoration(
                      color: _accepted ? VelaColors.accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: _accepted ? VelaColors.accent : VelaColors.faint, width: 1.4),
                    ),
                    child: _accepted ? const Icon(Icons.check_rounded, size: 16, color: Color(0xFF1B0A04)) : null,
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Text(
                      'I own, or am authorized to access, the channels in this playlist.',
                      style: TextStyle(fontSize: 12.5, height: 1.45, color: VelaColors.muted),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0x1FFF5A5A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x33FF5A5A)),
                ),
                child: Text(_error!, style: const TextStyle(fontSize: 12.5, color: Color(0xFFFF9B9B), height: 1.35)),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Add playlist',
              icon: Icons.playlist_add_rounded,
              loading: _busy,
              onTap: _busy ? null : _submit,
              height: 54,
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'Vela ships with no channels or playlists. Only add playlists you are allowed to use.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: VelaColors.faint, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _PlaylistModeButton extends StatelessWidget {
  const _PlaylistModeButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: selected ? VelaColors.accent2 : VelaColors.muted),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: selected ? VelaColors.text : VelaColors.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
