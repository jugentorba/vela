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

/// Fallback sheet for turning sync on manually (e.g. an existing install that
/// was already signed in before automatic sync existed, or after turning sync
/// off). Sync normally turns on by itself right after sign-in; the server
/// address is built in and never shown — only the account password is asked
/// for, because the encryption key is derived from it on this device.
class _EnableSyncSheet extends StatefulWidget {
  const _EnableSyncSheet();

  @override
  State<_EnableSyncSheet> createState() => _EnableSyncSheetState();
}

class _EnableSyncSheetState extends State<_EnableSyncSheet> {
  final _password = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().enableSync(passphrase: _password.text);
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
        _error = 'Could not turn on sync. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                decoration: BoxDecoration(color: VelaColors.tint(0.2), borderRadius: BorderRadius.circular(4)),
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
                  child: Icon(Icons.cloud_sync_rounded, color: VelaColors.positive, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Turn on encrypted sync', style: velaH2(context)),
                      const SizedBox(height: 2),
                      Text('Uses your Vela account password — nothing else to set up.', style: velaMutedStyle),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              key: const Key('sync-account-password'),
              controller: _password,
              enabled: !_busy,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              style: TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: InputDecoration(
                hintText: 'Your Vela account password',
                helperText: 'Stays on this device and becomes the AES-256 encryption key on your other devices too when you sign in with the same email and password. It is never sent to the server.',
                helperStyle: TextStyle(fontSize: 11, color: VelaColors.faint, height: 1.3),
                helperMaxLines: 4,
                prefixIcon: Icon(Icons.lock_outline_rounded, size: 20, color: VelaColors.faint),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  tooltip: _obscure ? 'Show password' : 'Hide password',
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
                color: VelaColors.tint(0.035),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: VelaColors.tint(0.07)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.enhanced_encryption_rounded, size: 18, color: VelaColors.accent2),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your sources, library, progress and settings are encrypted on this device (AES-256-GCM) before upload and sync with Vela’s built-in server automatically. If this account already has cloud data it replaces the local data here; otherwise your current data becomes the first backup.',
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
                child: Text(_error!, style: TextStyle(fontSize: 12.5, color: VelaColors.dangerText, height: 1.35)),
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
