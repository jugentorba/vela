import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/jellyfin_client.dart';
import '../l10n/l10n.dart';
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
      setState(() => _error = AppL10n.of(context).jfErrRights);
      return;
    }
    if (_url.text.trim().isEmpty || _username.text.trim().isEmpty || _password.text.trim().isEmpty) {
      setState(() => _error = AppL10n.of(context).jfErrFields);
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
        _error = AppL10n.of(context).jfErrFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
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
                decoration: BoxDecoration(color: VelaColors.tint(0.2), borderRadius: BorderRadius.circular(4)),
              ),
            ),
            SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: VelaColors.purple.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(13)),
                  child: Icon(Icons.subscriptions_outlined, color: VelaColors.purple, size: 22),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.jfTitle, style: velaH2(context)),
                      SizedBox(height: 2),
                      Text(l.jfSubtitle, style: velaMutedStyle),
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
              style: TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: InputDecoration(
                hintText: l.fldNameOptional,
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
              style: TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: InputDecoration(
                hintText: l.jfServerHint,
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
              style: TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: InputDecoration(
                hintText: l.fldUsername,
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
              style: TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: InputDecoration(
                hintText: l.fldPassword,
                prefixIcon: Icon(Icons.lock_outline_rounded, size: 20, color: VelaColors.faint),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  tooltip: _obscure ? l.fldShowPassword : l.fldHidePassword,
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
                  Expanded(
                    child: Text(
                      l.jfRights,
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
                child: Text(_error!, style: TextStyle(fontSize: 12.5, color: VelaColors.dangerText, height: 1.35)),
              ),
            ],
            const SizedBox(height: 18),
            PrimaryButton(
              key: const Key('jellyfin-submit'),
              label: l.jfConnect,
              icon: Icons.link_rounded,
              loading: _busy,
              onTap: _busy ? null : _submit,
              height: 54,
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                l.jfFooter,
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
      color: selected ? VelaColors.accent.withValues(alpha: 0.16) : VelaColors.tint(0.04),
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
