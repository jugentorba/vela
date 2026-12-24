import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/jellyfin_client.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

Future<MediaServerConfig?> showAddJellyfinSheet(BuildContext context) {
  return showModalBottomSheet<MediaServerConfig>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AddJellyfinSheet(),
  );
}

class _AddJellyfinSheet extends StatefulWidget {
  const _AddJellyfinSheet();

  @override
  State<_AddJellyfinSheet> createState() => _AddJellyfinSheetState();
}

class _AddJellyfinSheetState extends State<_AddJellyfinSheet> {
  final _name = TextEditingController();
  final _url = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  String _kind = 'jellyfin';
  bool _obscure = true;
  bool _accepted = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_accepted) {
      setState(() => _error = 'Please confirm you are allowed to use this server.');
      return;
    }
    if (_url.text.trim().isEmpty || _username.text.trim().isEmpty || _password.text.trim().isEmpty) {
      setState(() => _error = 'Enter the server URL, username and password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final server = await context.read<AppState>().addJellyfinServer(
            kind: _kind,
            url: _url.text,
            username: _username.text,
            password: _password.text,
            name: _name.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(server);
    } on JellyfinException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not connect to that server. Check the details and try again.';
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
                  decoration: BoxDecoration(color: VelaColors.purple.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(13)),
                  child: const Icon(Icons.subscriptions_outlined, color: VelaColors.purple, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Add Jellyfin / Emby server', style: velaH2(context)),
                      const SizedBox(height: 2),
                      const Text('Signs in to your own server and lists its movies and episodes.', style: velaMutedStyle),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _KindButton(
                    key: const Key('jellyfin-kind-jellyfin'),
                    label: 'Jellyfin',
                    selected: _kind == 'jellyfin',
                    onTap: _busy
                        ? null
                        : () => setState(() {
                              _kind = 'jellyfin';
                              _error = null;
                            }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _KindButton(
                    key: const Key('jellyfin-kind-emby'),
                    label: 'Emby',
                    selected: _kind == 'emby',
                    onTap: _busy
                        ? null
                        : () => setState(() {
                              _kind = 'emby';
                              _error = null;
                            }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('jellyfin-name'),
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
              key: const Key('jellyfin-url'),
              controller: _url,
              enabled: !_busy,
              keyboardType: TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: const InputDecoration(
                hintText: 'Server URL — e.g. http://home-server:8096',
                prefixIcon: Icon(Icons.link_rounded, size: 20, color: VelaColors.faint),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('jellyfin-username'),
              controller: _username,
              enabled: !_busy,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: const InputDecoration(
                hintText: 'Username',
                prefixIcon: Icon(Icons.person_outline_rounded, size: 20, color: VelaColors.faint),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('jellyfin-password'),
              controller: _password,
              enabled: !_busy,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              style: const TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: InputDecoration(
                hintText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: VelaColors.faint),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19, color: VelaColors.faint),
                ),
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              key: const Key('jellyfin-rights'),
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
                      'I own, or am authorized to access, the library on this server.',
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
            const SizedBox(height: 18),
            PrimaryButton(
              key: const Key('jellyfin-submit'),
              label: 'Connect server',
              icon: Icons.link_rounded,
              loading: _busy,
              onTap: _busy ? null : _submit,
              height: 54,
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'Vela ships with no servers. Credentials are kept in secure storage on this device and are sent only to your server.',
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

class _KindButton extends StatelessWidget {
  const _KindButton({super.key, required this.label, required this.selected, required this.onTap});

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
          child: Center(
            child: Text(
              label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: selected ? VelaColors.text : VelaColors.muted),
            ),
          ),
        ),
      ),
    );
  }
}
