import 'package:material_ui/material_ui.dart';

import '../core/download_policy.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import 'common.dart';

/// Validated download form result: a direct video file URL and optional name.
typedef DownloadRequest = ({String url, String name});

/// Bottom sheet that asks for a direct video file link (plus an optional file
/// name) and the user's confirmation that they own or may save that file.
/// Returns null when dismissed.
Future<DownloadRequest?> showDownloadSheet(BuildContext context) {
  return showModalBottomSheet<DownloadRequest>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _DownloadSheet(),
  );
}

class _DownloadSheet extends StatefulWidget {
  const _DownloadSheet();

  @override
  State<_DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends State<_DownloadSheet> {
  final TextEditingController _url = TextEditingController();
  final TextEditingController _name = TextEditingController();
  bool _rights = false;
  String? _error;

  @override
  void dispose() {
    _url.dispose();
    _name.dispose();
    super.dispose();
  }

  void _toggleRights() {
    setState(() {
      _rights = !_rights;
      if (_rights) _error = null;
    });
  }

  void _submit() {
    final l = AppL10n.of(context);
    final url = _url.text.trim();
    if (url.isEmpty) {
      setState(() => _error = l.downloadErrUrl);
      return;
    }
    if (!isDownloadableVideoUrl(url)) {
      setState(() => _error = l.downloadErrNotVideo);
      return;
    }
    if (!_rights) {
      setState(() => _error = l.downloadErrRights);
      return;
    }
    Navigator.of(context).pop((url: url, name: _name.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      key: const Key('download-sheet'),
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: VelaColors.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(Icons.download_rounded, color: VelaColors.accent2, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.downloadTitle, style: velaH2(context)),
                        const SizedBox(height: 2),
                        Text(l.downloadSubtitle, style: velaMutedStyle),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                key: const Key('download-url'),
                controller: _url,
                autofocus: true,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                enableSuggestions: false,
                style: TextStyle(fontSize: 14, color: VelaColors.text),
                decoration: InputDecoration(hintText: l.downloadUrlHint),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('download-name'),
                controller: _name,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                style: TextStyle(fontSize: 14, color: VelaColors.text),
                decoration: InputDecoration(hintText: l.downloadNameHint),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                key: const Key('download-rights'),
                onTap: _toggleRights,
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
                        color: _rights ? VelaColors.accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: _rights ? VelaColors.accent : VelaColors.faint,
                          width: 1.4,
                        ),
                      ),
                      child: _rights ? const Icon(Icons.check_rounded, size: 16, color: Color(0xFF1B0A04)) : null,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        l.downloadRights,
                        style: TextStyle(fontSize: 12.5, height: 1.45, color: VelaColors.muted),
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0x1FFF5A5A),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0x33FF5A5A)),
                  ),
                  child: Text(
                    _error!,
                    key: const Key('download-error'),
                    style: TextStyle(fontSize: 12.5, color: VelaColors.dangerText, height: 1.35),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              PrimaryButton(
                key: const Key('download-submit'),
                label: l.downloadSubmit,
                icon: Icons.download_rounded,
                onTap: _submit,
              ),
              const SizedBox(height: 12),
              Text(l.downloadFooter, style: TextStyle(fontSize: 11.5, height: 1.45, color: VelaColors.faint)),
              const SizedBox(height: 4),
              Text(l.downloadPrivacy, style: TextStyle(fontSize: 11.5, height: 1.45, color: VelaColors.faint)),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
