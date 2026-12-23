import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/sync_client.dart';
import '../core/sync_crypto.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

Future<bool?> showEnableSyncSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _EnableSyncSheet(),
  );
}

class _EnableSyncSheet extends StatefulWidget {
  const _EnableSyncSheet();

  @override
  State<_EnableSyncSheet> createState() => _EnableSyncSheetState();
}

class _EnableSyncSheetState extends State<_EnableSyncSheet> {
  final _server = TextEditingController();
  final _passphrase = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = context.read<AppState>().syncConfig;
    if (existing != null) _server.text = existing.serverUrl;
  }

  @override
  void dispose() {
    _server.dispose();
    _passphrase.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().enableSync(
            serverUrl: _server.text,
            passphrase: _passphrase.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on SyncException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } on SyncCryptoException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not turn on sync. Check the server URL and try again.';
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
                    color: const Color(0x222FBF8F),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.cloud_sync_rounded, color: Color(0xFF8FE3C0), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Turn on encrypted sync', style: velaH2(context)),
                      const SizedBox(height: 2),
                      const Text('One passphrase locks your data on every device.', style: velaMutedStyle),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              key: const Key('sync-server'),
              controller: _server,
              enabled: !_busy,
              keyboardType: TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: const InputDecoration(
                hintText: 'Sync server URL — https://…',
                prefixIcon: Icon(Icons.dns_outlined, size: 20, color: VelaColors.faint),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('sync-passphrase'),
              controller: _passphrase,
              enabled: !_busy,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              style: const TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: InputDecoration(
                hintText: 'Sync passphrase (at least 8 characters)',
                helperText: 'Use the same passphrase on your other devices. It is never sent to the server and cannot be recovered.',
                helperStyle: const TextStyle(fontSize: 11, color: VelaColors.faint, height: 1.3),
                helperMaxLines: 2,
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: VelaColors.faint),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  tooltip: _obscure ? 'Show passphrase' : 'Hide passphrase',
                  icon: Icon(
                    _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    size: 19,
                    color: VelaColors.faint,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.035),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.enhanced_encryption_rounded, size: 18, color: VelaColors.accent2),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your sources, library, progress and settings are encrypted on this device (AES-256-GCM) before upload. If this account already has cloud data, it replaces the local data here; otherwise your current data becomes the first backup.',
                      style: TextStyle(fontSize: 12, height: 1.45, color: VelaColors.muted),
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
              key: const Key('sync-submit'),
              label: 'Turn on encrypted sync',
              icon: Icons.cloud_upload_outlined,
              loading: _busy,
              onTap: _busy ? null : _submit,
              height: 54,
            ),
          ],
        ),
      ),
    );
  }
}
