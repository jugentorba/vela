import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/xtream_client.dart';
import '../l10n/l10n.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

Future<XtreamAccount?> showAddXtreamSheet(BuildContext context, {XtreamAccount? existing}) {
  return showModalBottomSheet<XtreamAccount>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddXtreamSheet(existing: existing),
  );
}

class _AddXtreamSheet extends StatefulWidget {
  const _AddXtreamSheet({this.existing});

  final XtreamAccount? existing;

  @override
  State<_AddXtreamSheet> createState() => _AddXtreamSheetState();
}

class _AddXtreamSheetState extends State<_AddXtreamSheet> {
  final _name = TextEditingController();
  final _server = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _accepted = false;
  bool _busy = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _name.text = existing.name;
      _server.text = existing.server;
      _username.text = existing.username;
      _password.text = existing.password;
      _accepted = true;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _server.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_accepted) {
      setState(() => _error = AppL10n.of(context).xtErrRights);
      return;
    }
    if (_server.text.trim().isEmpty || _username.text.trim().isEmpty || _password.text.trim().isEmpty) {
      setState(() => _error = AppL10n.of(context).xtErrFields);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      final existing = widget.existing;
      final account = existing != null
          ? await state.updateXtreamAccount(
              existing.key,
              server: _server.text,
              username: _username.text,
              password: _password.text,
              name: _name.text,
            )
          : await state.addXtreamAccount(
              server: _server.text,
              username: _username.text,
              password: _password.text,
              name: _name.text,
            );
      if (!mounted) return;
      Navigator.of(context).pop(account);
    } on XtreamException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = AppL10n.of(context).xtErrFailed;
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
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0x226AA9FF),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(Icons.cast_connected_rounded, color: VelaColors.info, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_isEdit ? l.xtTitleEdit : l.xtTitleAdd, style: velaH2(context)),
                      const SizedBox(height: 2),
                      Text(
                        _isEdit ? l.xtSubEdit : l.xtSubAdd,
                        style: velaMutedStyle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              key: const Key('xtream-name'),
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
              key: const Key('xtream-server'),
              controller: _server,
              enabled: !_busy,
              keyboardType: TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              style: TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: InputDecoration(
                hintText: l.xtServerHint,
                prefixIcon: Icon(Icons.dns_outlined, size: 20, color: VelaColors.faint),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('xtream-username'),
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
              key: const Key('xtream-password'),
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
                  icon: Icon(
                    _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    size: 19,
                    color: VelaColors.faint,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              key: const Key('xtream-rights'),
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
                      l.xtRights,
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
              key: const Key('xtream-submit'),
              label: _isEdit ? l.xtSave : l.xtConnect,
              icon: _isEdit ? Icons.save_outlined : Icons.link_rounded,
              loading: _busy,
              onTap: _busy ? null : _submit,
              height: 54,
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                l.xtFooter,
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
