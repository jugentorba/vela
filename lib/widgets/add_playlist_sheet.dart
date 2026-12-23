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
  bool _accepted = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    _epg.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_accepted) {
      setState(() => _error = 'Please confirm you are allowed to use this playlist.');
      return;
    }
    if (_url.text.trim().isEmpty) {
      setState(() => _error = 'Paste an M3U playlist link first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final cfg = await context.read<AppState>().addPlaylist(_url.text, name: _name.text, epgUrl: _epg.text);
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
                  child: const Icon(Icons.live_tv_rounded, color: VelaColors.accent2, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Add M3U playlist', style: velaH2(context)),
                      const SizedBox(height: 2),
                      const Text('Link only — channels stay on this device.', style: velaMutedStyle),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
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
