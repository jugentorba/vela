import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

Future<StreamCandidate?> showSourcePickerSheet(
  BuildContext context, {
  required MediaItem item,
  required String streamId,
  required String title,
}) {
  return showModalBottomSheet<StreamCandidate>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SourcePickerSheet(item: item, streamId: streamId, title: title),
  );
}

class _SourcePickerSheet extends StatefulWidget {
  const _SourcePickerSheet({required this.item, required this.streamId, required this.title});

  final MediaItem item;
  final String streamId;
  final String title;

  @override
  State<_SourcePickerSheet> createState() => _SourcePickerSheetState();
}

class _SourcePickerSheetState extends State<_SourcePickerSheet> {
  List<StreamCandidate>? _candidates;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _candidates = null;
      _error = null;
    });
    try {
      final list = await context.read<AppState>().fetchStreams(widget.item.type, widget.streamId);
      if (!mounted) return;
      setState(() => _candidates = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not check your addons for sources. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.78;
    return Container(
      height: height,
      decoration: const BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(color: const Color(0xFF3A3B46), borderRadius: BorderRadius.circular(4)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sources', style: velaH2(context)),
                      const SizedBox(height: 4),
                      Text(
                        widget.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: VelaColors.muted, height: 1.35),
                      ),
                    ],
                  ),
                ),
                GlassIconButton(
                  icon: Icons.refresh_rounded,
                  tooltip: 'Refresh sources',
                  onDark: false,
                  onTap: _load,
                ),
                const SizedBox(width: 8),
                GlassIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Close',
                  onDark: false,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: VelaColors.divider),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return Center(
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not check sources',
          message: _error!,
          actionLabel: 'Try again',
          onAction: _load,
          compact: true,
        ),
      );
    }
    final list = _candidates;
    if (list == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4)),
            SizedBox(height: 16),
            Text('Checking your addons…', style: TextStyle(color: VelaColors.muted, fontSize: 13)),
          ],
        ),
      );
    }
    if (list.isEmpty) {
      return const Center(
        child: EmptyState(
          icon: Icons.search_off_rounded,
          title: 'No sources found',
          message: 'None of your addons returned a playable source for this title.',
          compact: true,
        ),
      );
    }
    final playable = list.where((c) => c.playable).toList();
    final unsupported = list.where((c) => !c.playable).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 26),
      children: [
        if (playable.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text('Nothing here can be played directly. Details below.', style: velaMutedStyle),
          ),
        for (final c in playable) ...[
          _StreamTile(candidate: c, onTap: () => Navigator.of(context).pop(c)),
          const SizedBox(height: 8),
        ],
        if (unsupported.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(top: 12, bottom: 8),
            child: Text('Not supported', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: VelaColors.faint, letterSpacing: 0.4)),
          ),
          for (final c in unsupported) ...[
            _StreamTile(candidate: c, onTap: null),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

class _StreamTile extends StatelessWidget {
  const _StreamTile({required this.candidate, required this.onTap});

  final StreamCandidate candidate;
  final VoidCallback? onTap;

  String? _sizeText(int? bytes) {
    if (bytes == null || bytes <= 0) return null;
    final gb = bytes / (1024 * 1024 * 1024);
    if (gb >= 1) return '${gb.toStringAsFixed(1)} GB';
    final mb = bytes / (1024 * 1024);
    return '${mb.round()} MB';
  }

  @override
  Widget build(BuildContext context) {
    final playable = candidate.playable && onTap != null;
    final tags = <Widget>[];
    if (candidate.qualityTag != null) {
      tags.add(_Tag(text: candidate.qualityTag!, highlight: true));
    }
    if (candidate.sourceTier != null && candidate.sourceTier != 'Unknown' && candidate.sourceTier != 'CAM') {
      tags.add(_Tag(text: candidate.sourceTier!));
    }
    final size = _sizeText(candidate.videoSize);
    if (size != null) tags.add(_Tag(text: size));
    if (!playable) tags.add(const _Tag(text: 'Unsupported'));

    return Opacity(
      opacity: playable ? 1 : 0.55,
      child: Material(
        color: playable ? const Color(0x0AFFFFFF) : const Color(0x05FFFFFF),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: playable ? 0.07 : 0.04)),
            ),
            child: Row(
              children: [
                AddonLetterBadge(name: candidate.addonName, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        candidate.displayTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.25, letterSpacing: -0.1),
                      ),
                      if (!playable && candidate.unsupportedReason != null) ...[
                        const SizedBox(height: 4),
                        Text(candidate.unsupportedReason!, style: const TextStyle(fontSize: 11.5, color: VelaColors.muted, height: 1.3)),
                      ] else ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ...tags,
                            Text(
                              candidate.addonName,
                              style: const TextStyle(fontSize: 11, color: VelaColors.faint, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (playable) const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Icon(Icons.chevron_right_rounded, color: Color(0xFF5E5B67), size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, this.highlight = false});

  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: highlight ? VelaColors.accent.withValues(alpha: 0.18) : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
          color: highlight ? const Color(0xFFFFB597) : VelaColors.textDim,
        ),
      ),
    );
  }
}
