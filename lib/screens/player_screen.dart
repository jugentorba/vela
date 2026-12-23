import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../core/subtitles.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.item,
    required this.type,
    required this.streamId,
    required this.displayTitle,
    this.preCandidates,
    this.isLive = false,
  });

  /// Item used to store watch progress. For an episode its id is the episode stream id.
  final MediaItem item;
  final String type;
  final String streamId;
  final String displayTitle;

  /// When the user picked a source manually, start with that one (and only that one).
  final List<StreamCandidate>? preCandidates;

  /// Live TV channels never resume, never save watch progress, and show a LIVE strip.
  final bool isLive;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final AppState _state;

  final Set<VideoPlayerController> _controllers = {};
  VideoPlayerController? _controller;
  StreamCandidate? _winner;

  _Phase _phase = _Phase.loading;
  String? _error;
  List<StreamCandidate> _allCandidates = const [];

  bool _disposed = false;

  // Controls
  bool _showControls = true;
  Timer? _hideTimer;
  DateTime _lastUiTick = DateTime.fromMillisecondsSinceEpoch(0);

  // Progress
  DateTime _lastProgressSave = DateTime.now();
  int _positionMs = 0;
  int _durationMs = 0;
  bool _showResumeHint = false;
  int _resumeHintMs = 0;
  Timer? _resumeTimer;

  // Subtitles
  List<SubtitleCue> _cues = const [];
  String? _subtitleLang;
  String? _subtitleAddon;
  String? _visibleCueText;

  @override
  void initState() {
    super.initState();
    _state = context.read<AppState>();
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _start();
  }

  @override
  void dispose() {
    _disposed = true;
    _saveProgress();
    _hideTimer?.cancel();
    _resumeTimer?.cancel();
    for (final c in _controllers.toList()) {
      _disposeQuietly(c);
    }
    _controllers.clear();
    _controller = null;
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _disposeQuietly(VideoPlayerController controller) {
    unawaited(controller.dispose().catchError((_) {}));
  }

  Future<void> _start() async {
    setState(() {
      _phase = _Phase.loading;
      _error = null;
    });

    List<StreamCandidate> candidates;
    if (widget.preCandidates != null) {
      candidates = widget.preCandidates!;
    } else {
      try {
        candidates = await _state.fetchStreams(widget.type, widget.streamId);
      } catch (_) {
        candidates = const [];
      }
    }
    if (!mounted || _disposed) return;
    _allCandidates = candidates;
    final playable = candidates.where((c) => c.playable).toList();
    if (playable.isEmpty) {
      setState(() => _phase = _Phase.noSources);
      return;
    }

    final fastStart = widget.preCandidates == null && _state.settings.fastStart;
    final batchSize = fastStart ? 2 : 1;
    var index = 0;
    while (index < playable.length && mounted && !_disposed) {
      final end = (index + batchSize).clamp(0, playable.length);
      final batch = playable.sublist(index, end);
      index = end;
      final result = await _raceBatch(batch);
      if (result == null) continue;
      if (!mounted || _disposed) {
        _disposeQuietly(result.controller);
        return;
      }
      await _attach(result);
      return;
    }

    if (!mounted || _disposed) return;
    setState(() {
      _phase = _Phase.error;
      _error = 'None of the sources could start playing. They may be offline or in an unsupported format.';
    });
  }

  Future<_InitResult?> _raceBatch(List<StreamCandidate> batch) async {
    final completer = Completer<_InitResult?>();
    var failed = 0;
    for (final c in batch) {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(c.url),
        httpHeaders: c.headers,
      );
      _controllers.add(controller);
      () async {
        try {
          await controller.initialize().timeout(const Duration(seconds: 15));
          if (completer.isCompleted || _disposed || !mounted) {
            _controllers.remove(controller);
            _disposeQuietly(controller);
            if (!completer.isCompleted && !_disposed) {
              failed++;
              if (failed == batch.length) completer.complete(null);
            }
            return;
          }
          completer.complete(_InitResult(c, controller));
        } catch (_) {
          _controllers.remove(controller);
          _disposeQuietly(controller);
          failed++;
          if (failed == batch.length && !completer.isCompleted) completer.complete(null);
        }
      }();
    }
    return completer.future;
  }

  Future<void> _attach(_InitResult result) async {
    final controller = result.controller;
    _controller = controller;
    _winner = result.candidate;
    final saved = widget.isLive ? null : _state.progressFor(widget.item.key);
    int? resumeMs;
    if (saved != null && saved.positionMs > 3000 && saved.durationMs > 0 && saved.positionMs < saved.durationMs * 0.96) {
      resumeMs = saved.positionMs;
    }
    controller.addListener(_onTick);
    if (resumeMs != null) {
      try {
        await controller.seekTo(Duration(milliseconds: resumeMs));
      } catch (_) {}
    }
    try {
      await controller.play();
    } catch (_) {}
    if (!mounted || _disposed) return;
    final pos = controller.value.position.inMilliseconds;
    final dur = controller.value.duration.inMilliseconds;
    setState(() {
      _phase = _Phase.ready;
      _positionMs = pos;
      _durationMs = dur;
      _showResumeHint = resumeMs != null;
      _resumeHintMs = resumeMs ?? 0;
      _showControls = true;
    });
    _scheduleHide();
    if (resumeMs != null) {
      _resumeTimer?.cancel();
      _resumeTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _showResumeHint = false);
      });
    }
  }

  void _onTick() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    final value = controller.value;
    _positionMs = value.position.inMilliseconds;
    _durationMs = value.duration.inMilliseconds;

    final cue = _cues.isEmpty ? null : activeCueAt(_cues, _positionMs);
    final newCueText = cue?.text;
    var shouldRebuild = false;
    if (newCueText != _visibleCueText) {
      _visibleCueText = newCueText;
      shouldRebuild = true;
    }

    if (!widget.isLive && value.isPlaying && _durationMs > 0 && DateTime.now().difference(_lastProgressSave).inSeconds >= 5) {
      _lastProgressSave = DateTime.now();
      _saveProgress();
    }

    final now = DateTime.now();
    if (now.difference(_lastUiTick).inMilliseconds > 120) {
      _lastUiTick = now;
      shouldRebuild = true;
    }
    if (shouldRebuild) setState(() {});
  }

  void _saveProgress() {
    if (widget.isLive) return;
    final controller = _controller;
    if (controller == null) return;
    final duration = controller.value.duration.inMilliseconds;
    if (duration <= 0) return;
    final position = controller.value.position.inMilliseconds;
    unawaited(_state.recordProgress(widget.item, position, duration));
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 4200), () {
      if (!mounted || _phase != _Phase.ready) return;
      // Keep the controls on screen while paused or still loading.
      final playing = _controller?.value.isPlaying ?? false;
      if (!playing || _controller?.value.isBuffering == true) return;
      setState(() => _showControls = false);
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _scheduleHide();
  }

  void _wakeControls() {
    if (!_showControls) setState(() => _showControls = true);
    _scheduleHide();
  }

  Future<void> _togglePlay() async {
    final controller = _controller;
    if (controller == null) return;
    final value = controller.value;
    if (value.isPlaying) {
      await controller.pause();
      _saveProgress();
    } else {
      // Pressing play at the very end restarts from the beginning.
      final dur = value.duration;
      if (!widget.isLive && dur > Duration.zero && value.position >= dur - const Duration(milliseconds: 500)) {
        await controller.seekTo(Duration.zero);
      }
      await controller.play();
    }
    _wakeControls();
  }

  Future<void> _seekRelative(int deltaMs) async {
    final controller = _controller;
    if (controller == null) return;
    final target = (_positionMs + deltaMs).clamp(0, _durationMs);
    await controller.seekTo(Duration(milliseconds: target));
    _wakeControls();
  }

  Future<void> _openSubtitles() async {
    _wakeControls();
    final future = _state.fetchSubtitles(widget.type, widget.streamId);
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _SubtitleSheet(
        future: future,
        activeLang: _subtitleLang,
        activeAddon: _subtitleAddon,
        onSelect: (track) {
          Navigator.of(sheetContext).pop();
          _applySubtitle(track);
        },
      ),
    );
  }

  Future<void> _applySubtitle(SubtitleTrack? track) async {
    if (track == null) {
      setState(() {
        _cues = const [];
        _subtitleLang = null;
        _subtitleAddon = null;
        _visibleCueText = null;
      });
      return;
    }
    try {
      final content = await _state.loadSubtitle(track);
      final cues = parseSubtitleCues(content);
      if (!mounted) return;
      setState(() {
        _cues = cues;
        _subtitleLang = track.lang;
        _subtitleAddon = track.addonName;
        _visibleCueText = null;
      });
      final cue = activeCueAt(_cues, _positionMs);
      if (mounted) {
        setState(() => _visibleCueText = cue?.text);
        _wakeControls();
      }
      if (cues.isEmpty) showVelaSnack(context, 'That subtitle file had no readable lines.');
    } catch (_) {
      if (mounted) showVelaSnack(context, 'Could not load that subtitle file.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_phase == _Phase.ready && _controller != null) _buildVideo() else _buildStatus(),
          if (_phase == _Phase.ready) _buildOverlay(),
        ],
      ),
    );
  }

  Widget _buildVideo() {
    final controller = _controller!;
    final ratio = controller.value.aspectRatio > 0 ? controller.value.aspectRatio : 16 / 9;
    return Center(
      child: AspectRatio(
        aspectRatio: ratio,
        child: VideoPlayer(controller),
      ),
    );
  }

  Widget _buildStatus() {
    if (_phase == _Phase.loading) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const VelaLogo(size: 42),
              const SizedBox(height: 18),
              const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4)),
              const SizedBox(height: 16),
              Text(
                'Finding the best source…',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: VelaColors.text),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                widget.displayTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: VelaColors.muted),
              ),
            ],
          ),
        ),
      );
    }

    final isNoSources = _phase == _Phase.noSources;
    final message = isNoSources
        ? 'None of your addons returned a playable source for this title. Torrent-only sources are not supported.'
        : (_error ?? 'Something went wrong while starting playback.');
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EmptyState(
                icon: isNoSources ? Icons.search_off_rounded : Icons.error_outline_rounded,
                title: isNoSources ? 'No playable sources' : 'Couldn\'t play that',
                message: message,
                compact: true,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GhostButton(label: 'Back', icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
                    const SizedBox(width: 10),
                    GhostButton(
                      label: 'Try again',
                      icon: Icons.refresh_rounded,
                      filled: true,
                      onTap: () {
                        for (final c in _controllers.toList()) {
                          _disposeQuietly(c);
                        }
                        _controllers.clear();
                        _controller = null;
                        _start();
                      },
                    ),
                  ],
                ),
              ),
              if (_phase == _Phase.error && _allCandidates.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(
                    'Tried ${_allCandidates.where((c) => c.playable).length} source(s).',
                    style: const TextStyle(fontSize: 11.5, color: VelaColors.faint),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverlay() {
    final controller = _controller!;
    final value = controller.value;
    final isPlaying = value.isPlaying;
    final durationMs = _durationMs > 0 ? _durationMs : 1;
    final sliderValue = _positionMs.clamp(0, durationMs).toDouble();

    return Stack(
      fit: StackFit.expand,
      children: [
        // Subtitles
        if (_visibleCueText != null && _visibleCueText!.isNotEmpty)
          Positioned(
            left: 28,
            right: 28,
            bottom: _showControls ? 112 : 42,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _visibleCueText!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                    ),
                  ),
                ),
              ),
            ),
          ),

        // Tap layer
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggleControls,
          onDoubleTap: _togglePlay,
          child: const SizedBox.expand(),
        ),

        if (_showResumeHint)
          Positioned(
            top: 70,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  child: Text(
                    'Resumed from ${_formatTime(_resumeHintMs)}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: VelaColors.text),
                  ),
                ),
              ),
            ),
          ),

        // Controls
        IgnorePointer(
          ignoring: !_showControls,
          child: AnimatedOpacity(
            opacity: _showControls ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Top gradient + bar
                Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.black.withValues(alpha: 0.78), Colors.transparent],
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: Row(
                          children: [
                            GlassIconButton(
                              icon: Icons.arrow_back_rounded,
                              tooltip: 'Back',
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            const SizedBox(width: 10),
                            GlassIconButton(
                              icon: Icons.subtitles_rounded,
                              tooltip: _subtitleLang == null ? 'Subtitles' : 'Subtitles · $_subtitleLang',
                              onTap: _openSubtitles,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.displayTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.2),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      _winner?.addonName ?? '',
                                      if (_winner?.qualityTag != null) _winner!.qualityTag!,
                                      if (_winner?.sourceTier != null && _winner!.sourceTier != 'Unknown') _winner!.sourceTier!,
                                    ].where((e) => e.isNotEmpty).join(' · '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11.5, color: VelaColors.muted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Bottom gradient + controls
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black.withValues(alpha: 0.88), Colors.transparent],
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.isLive)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: const Color(0x33FF4A3D),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: const Color(0x55FF7A6B)),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(width: 6, height: 6, child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFF6B5E)))),
                                          SizedBox(width: 6),
                                          Text('LIVE', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: Color(0xFFFFC4BC))),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _winner?.addonName ?? 'Live TV',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: VelaColors.textDim),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                            Row(
                              children: [
                                Text(_formatTime(_positionMs), style: _timeStyle),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SliderTheme(
                                    data: SliderTheme.of(context).copyWith(
                                      trackHeight: 3,
                                      activeTrackColor: VelaColors.accent,
                                      inactiveTrackColor: Colors.white.withValues(alpha: 0.22),
                                      thumbColor: VelaColors.accent,
                                      overlayColor: VelaColors.accent.withValues(alpha: 0.18),
                                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                                    ),
                                    child: Slider(
                                      min: 0,
                                      max: durationMs.toDouble(),
                                      value: sliderValue,
                                      onChanged: (v) {
                                        setState(() => _positionMs = v.round());
                                        _wakeControls();
                                      },
                                      onChangeEnd: (v) {
                                        controller.seekTo(Duration(milliseconds: v.round()));
                                        _wakeControls();
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(_formatTime(durationMs), style: _timeStyle),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(
                                  onPressed: () => _seekRelative(-10000),
                                  icon: const Icon(Icons.replay_10_rounded, size: 30, color: Colors.white),
                                  tooltip: 'Back 10 seconds',
                                ),
                                const SizedBox(width: 18),
                                GestureDetector(
                                  onTap: _togglePlay,
                                  child: Container(
                                    width: 56,
                                    height: 56,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: VelaColors.text,
                                    ),
                                    child: Icon(
                                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                      color: const Color(0xFF14121A),
                                      size: 34,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 18),
                                IconButton(
                                  onPressed: () => _seekRelative(10000),
                                  icon: const Icon(Icons.forward_10_rounded, size: 30, color: Colors.white),
                                  tooltip: 'Forward 10 seconds',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static const _timeStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: VelaColors.textDim);

  String _formatTime(int ms) {
    final totalSeconds = (ms / 1000).floor().clamp(0, 359999);
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }
}

class _InitResult {
  final StreamCandidate candidate;
  final VideoPlayerController controller;

  _InitResult(this.candidate, this.controller);
}

enum _Phase { loading, ready, noSources, error }

class _SubtitleSheet extends StatelessWidget {
  const _SubtitleSheet({
    required this.future,
    required this.activeLang,
    required this.activeAddon,
    required this.onSelect,
  });

  final Future<List<SubtitleTrack>> future;
  final String? activeLang;
  final String? activeAddon;
  final ValueChanged<SubtitleTrack?> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 18),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(color: const Color(0xFF3A3B46), borderRadius: BorderRadius.circular(4)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 10),
                child: Row(
                  children: [
                    Text('Subtitles', style: velaH2(context)),
                    const Spacer(),
                    Text('from your addons', style: const TextStyle(fontSize: 12, color: VelaColors.faint)),
                  ],
                ),
              ),
              Flexible(
                child: FutureBuilder<List<SubtitleTrack>>(
                  future: future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4))),
                      );
                    }
                    final tracks = snapshot.data ?? const <SubtitleTrack>[];
                    return ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
                      children: [
                        _row(
                          context,
                          leading: Icons.subtitles_off_rounded,
                          title: 'Off',
                          subtitle: null,
                          selected: activeLang == null,
                          onTap: () => onSelect(null),
                        ),
                        if (tracks.isEmpty)
                          const Padding(
                            padding: EdgeInsets.fromLTRB(10, 16, 10, 10),
                            child: Text(
                              'No subtitle addons returned tracks for this title. Add a subtitle addon to see languages here.',
                              style: velaMutedStyle,
                            ),
                          ),
                        for (final t in tracks)
                          _row(
                            context,
                            leading: Icons.closed_caption_rounded,
                            title: t.lang,
                            subtitle: t.addonName,
                            selected: activeLang == t.lang && activeAddon == t.addonName,
                            onTap: () => onSelect(t),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required IconData leading,
    required String title,
    required String? subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected ? VelaColors.accent.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(leading, size: 20, color: selected ? VelaColors.accent2 : VelaColors.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      if (subtitle != null) Text(subtitle, style: const TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                    ],
                  ),
                ),
                if (selected) const Icon(Icons.check_rounded, size: 18, color: VelaColors.accent2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
