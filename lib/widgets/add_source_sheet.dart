import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

Future<AddonManifest?> showAddSourceSheet(BuildContext context, {String? initialUrl}) {
  return showModalBottomSheet<AddonManifest>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddSourceSheet(initialUrl: initialUrl),
  );
}

class _AddSourceSheet extends StatefulWidget {
  const _AddSourceSheet({this.initialUrl});

  final String? initialUrl;

  @override
  State<_AddSourceSheet> createState() => _AddSourceSheetState();
}

class _AddSourceSheetState extends State<_AddSourceSheet> {
  late final TextEditingController _controller;
  bool _accepted = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialUrl ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_accepted) {
      setState(() => _error = 'Please confirm you are allowed to use the sources you add.');
      return;
    }
    final url = _controller.text.trim();
    if (url.isEmpty) {
      setState(() => _error = 'Paste an addon manifest link first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final manifest = await context.read<AppState>().addAddon(url);
      if (!mounted) return;
      Navigator.of(context).pop(manifest);
    } on AddonException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not add that addon. Check the link and try again.';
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
                const AddonLetterBadge(name: 'A', size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Add a source', style: velaH2(context)),
                      const SizedBox(height: 2),
                      const Text('Paste a Stremio-compatible addon manifest link.', style: velaMutedStyle),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              key: const Key('addon-url'),
              controller: _controller,
              enabled: !_busy,
              autofocus: widget.initialUrl == null,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              onSubmitted: (_) => _submit(),
              style: const TextStyle(fontSize: 14, color: VelaColors.text),
              decoration: const InputDecoration(
                hintText: 'https://example.com/manifest.json',
                prefixIcon: Icon(Icons.link_rounded, size: 20, color: VelaColors.faint),
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              key: const Key('addon-rights'),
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
                      border: Border.all(
                        color: _accepted ? VelaColors.accent : VelaColors.faint,
                        width: 1.4,
                      ),
                    ),
                    child: _accepted ? const Icon(Icons.check_rounded, size: 16, color: Color(0xFF1B0A04)) : null,
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Text(
                      'I own, or am authorized to access, the sources I add with this addon.',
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
              label: 'Add source',
              icon: Icons.add_link_rounded,
              loading: _busy,
              onTap: _busy ? null : _submit,
              height: 54,
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'Vela ships with no addons or content. Only add what you are allowed to use.',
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
