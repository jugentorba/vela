import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../core/audio_tracks.dart';
import '../l10n/app_localizations.dart';
import '../core/external_player.dart';
import '../core/language_hints.dart';
import '../core/pip.dart';
import '../core/playback_support.dart';
import '../core/sleep_timer.dart';
import '../core/stream_ranker.dart';
import '../core/subtitle_style.dart';
import '../core/video_fit.dart';
import '../core/xmltv.dart';
import '../core/subtitles.dart';
import '../core/vela_video_controller.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/source_picker_sheet.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.item,
    required this.type,
    required this.streamId,
    required this.displayTitle,
    this.preCandidates,
    this.isLive = false,
    this.queue,
    this.queueIndex = 0,
    this.seriesKey,
    this.pip,
    this.externalLauncher,
  });

  /// Optional Picture-in-Picture bridge (injectable for tests).
  final VelaPip? pip;

  /// Optional external-app launcher used by "Play in another app" (injectable for tests).
  final ExternalUrlLauncher? externalLauncher;

  /// Item used to store watch progress. For an episode its id is the episode stream id.
  final MediaItem item;
  final String type;
  final String streamId;
  final String displayTitle;

  /// When the user picked a source manually, start with that one (and only that one).
  final List<StreamCandidate>? preCandidates;

  /// Live TV channels never resume, never save watch progress, and show a LIVE strip.
  final bool isLive;

  /// Optional ordered episode queue (series) used for Up next / autoplay.
  final List<PlaybackTarget>? queue;
  final int queueIndex;

  /// Key of the parent series (e.g. `series:vela-show`) used to look up
  /// per-series intro markers; null for movies and live TV.
  final String? seriesKey;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final AppState _state;

  final Set<VelaVideoController> _controllers = {};
  VelaVideoController? _controller;

  /// When true (iOS), source initialization starts directly on libmpv instead
  /// of trying AVPlayer first.
  bool _forceMpv = false;

  /// Human-readable log of what the player tried (shown in Stream details).
  List<String> _diagnostics = [];
  late final VelaPip _pip;
  late final bool _ownsPip;
  bool _pipSupported = false;
  bool _pipInPip = false;
  bool? _pipLastActive;
  int? _pipLastHash;
  String? _audioTrackSummary;
  bool _muted = false;
  double _volume = 1.0;
  double _volumeBeforeMute = 1.0;
  double _brightness = 1.0;
  // How the video picture is sized: fit (default), fill/crop, stretch, forced
  // 16:9 / 4:3, or 100%. Persisted per profile in AppSettings.videoFit.
  late String _videoFit;
  StreamCandidate? _winner;

  // Source switching & preferred audio language
  final Set<String> _triedSources = {};
  int _autoLanguageSwitches = 0;
  bool _autoLanguageBusy = false;
  bool _manualSourcePick = false;

  // MX-style hidden edge gestures: brightness/volume HUD, double-tap seek, hold 2x
  String? _dragSide;
  String? _hudSide;
  Timer? _hudHideTimer;
  double _dragStartValue = 0;
  double _dragAccum = 0;
  String? _seekFeedback;
  Timer? _seekFeedbackTimer;
  Offset? _doubleTapPosition;
  bool _speedBoostActive = false;

  late MediaItem _item;
  late String _type;
  late String _streamId;
  late String _displayTitle;
  List<StreamCandidate>? _manualCandidates;
  int _queueIndex = 0;

  _Phase _phase = _Phase.loading;
  String? _error;
  List<StreamCandidate> _allCandidates = const [];

  bool _disposed = false;
  bool _switching = false;
  bool _endHandled = false;
  PlaybackTarget? _upNextTarget;
  int _upNextSeconds = 0;
  Timer? _upNextTimer;

  // Skip intro & next episode preview
  IntroMarker? _introMarker;
  int? _pendingIntroStartMs;
  bool _introAutoSkipped = false;
  bool _skipIntroVisible = false;

  // Playback speed & sleep timer
  double _playbackSpeed = 1.0;
  int _sleepPreset = 0; // 0 off, -1 end of episode, >0 minutes
  int _sleepRemainingSec = 0;
  bool _sleepEndOfEpisode = false;
  bool _sleepElapsedNotice = false;
  SleepTimerRunner? _sleepRunner;
  static const _speedOptions = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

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
    _videoFit = normalizeVideoFit(_state.settings.videoFit);
    _item = widget.item;
    _type = widget.type;
    _streamId = widget.streamId;
    _displayTitle = widget.displayTitle;
    _manualCandidates = widget.preCandidates;
    _queueIndex = widget.queueIndex;
    _introMarker = widget.seriesKey == null ? null : _state.introMarkerFor(widget.seriesKey!);
    _sleepRunner = SleepTimerRunner(onTick: _onSleepTick, onElapsed: _onSleepElapsed);
    _ownsPip = widget.pip == null;
    _pip = widget.pip ?? VelaPip();
    _pip.inPip.addListener(_onPipChanged);
    unawaited(_initPip());
    // Start in landscape (classic video-player orientation); the rotate button
    // switches to portrait and back at any time.
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _start(manualCandidates: _manualCandidates);
  }

  @override
  void dispose() {
    _disposed = true;
    _saveProgress();
    _hideTimer?.cancel();
    _resumeTimer?.cancel();
    _upNextTimer?.cancel();
    _hudHideTimer?.cancel();
    _seekFeedbackTimer?.cancel();
    _sleepRunner?.dispose();
    _pip.inPip.removeListener(_onPipChanged);
    unawaited(_pip.updatePlaybackState(active: false));
    if (_ownsPip) _pip.dispose();
    for (final c in _controllers.toList()) {
      _disposeQuietly(c);
    }
    _controllers.clear();
    _controller = null;
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _initPip() async {
    final supported = await _pip.init();
    if (!mounted || _disposed) return;
    if (_pip.inPip.value) _pipInPip = true;
    if (supported && !_pipSupported) setState(() => _pipSupported = true);
    _syncPipPlayback();
  }

  void _onPipChanged() {
    if (!mounted || _disposed) return;
    final inPip = _pip.inPip.value;
    if (inPip == _pipInPip) return;
    setState(() => _pipInPip = inPip);
  }

  /// Keeps Android's auto-PiP state in sync with actual playback (only sends
  /// when the playing flag or video aspect size changes).
  void _syncPipPlayback() {
    if (!_pipSupported) return;
    final value = _controller?.value;
    final active = value != null && value.isInitialized && value.isPlaying && !value.isCompleted;
    final w = (value?.size.width ?? 0).round();
    final h = (value?.size.height ?? 0).round();
    final hash = active ? (w * 100000 + h) : 0;
    if (_pipLastActive == active && _pipLastHash == hash) return;
    _pipLastActive = active;
    _pipLastHash = hash;
    unawaited(_pip.updatePlaybackState(active: active, width: w > 0 ? w : 16, height: h > 0 ? h : 9));
  }

  void _disposeQuietly(VelaVideoController controller) {
    unawaited(controller.close().catchError((_) {}));
  }

  Future<void> _start({List<StreamCandidate>? manualCandidates}) async {
    // Windows / Linux builds have no video_player plugin yet: say so clearly
    // instead of failing every source silently (account, sync, sources and
    // library work there as usual).
    if (!videoPlaybackAvailable()) {
      if (mounted) {
        setState(() {
          _phase = _Phase.error;
          _error = AppL10n.of(context).playerDesktopUnsupported;
        });
      }
      return;
    }
    _upNextTimer?.cancel();
    _upNextTimer = null;
    _endHandled = false;
    _introAutoSkipped = false;
    _pendingIntroStartMs = null;
    _skipIntroVisible = false;
    _triedSources.clear();
    _diagnostics = [];
    _autoLanguageSwitches = 0;
    _autoLanguageBusy = false;
    _manualSourcePick = false;
    if (widget.seriesKey != null) _introMarker = _state.introMarkerFor(widget.seriesKey!);
    if (mounted) {
      setState(() {
        _phase = _Phase.loading;
        _error = null;
        _upNextTarget = null;
        _upNextSeconds = 0;
      });
    }

    List<StreamCandidate> candidates;
    if (manualCandidates != null) {
      candidates = manualCandidates;
    } else {
      try {
        // Start as soon as the first addon answers (plus a short grace
        // window for the other fast addons) instead of waiting for all.
        candidates = await _state.fetchStreams(_type, _streamId, grace: const Duration(milliseconds: 350));
      } catch (_) {
        candidates = const [];
      }
    }
    if (!mounted || _disposed) return;
    _allCandidates = candidates;
    final playableRaw = candidates.where((c) => c.playable).toList();
    if (playableRaw.isEmpty) {
      setState(() => _phase = _Phase.noSources);
      return;
    }
    // Auto-pick tries the lightest playable link first (when enabled) and
    // prefers sources hinting the preferred audio language; ties keep the
    // quality-ranked order. A manual pick keeps the user's choice.
    final playable = manualCandidates != null
        ? playableRaw
        : StreamRanker.autoPickOrder(
            candidates,
            preferLighter: _state.settings.preferLighterStreams,
            preferredAudioLanguage: _state.settings.audioLanguage,
          );

    // Fast start races the top two candidates. When "Play lighter streams
    // first" is on, only the lightest candidate is tried first so the lighter
    // link actually plays (heavier ones are only used as fallbacks).
    final fastStart = manualCandidates == null && _state.settings.fastStart && !_state.settings.preferLighterStreams;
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
      _error = AppL10n.of(context).playerNoSourceStarted;
    });
  }

  VelaVideoController _makeController(StreamCandidate c, {bool platformView = false}) {
    final localPath = c.localPath;
    final viewType = platformView ? VideoViewType.platformView : VideoViewType.textureView;
    if (localPath != null && localPath.isNotEmpty) {
      return VelaVideoController.file(File(localPath), viewType: viewType, preferMpv: _forceMpv && !platformView);
    }
    return VelaVideoController.networkUrl(
      Uri.parse(c.url),
      httpHeaders: c.headers,
      // HLS URLs always get the explicit hint (some addon / Xtream links have
      // no .m3u8 path or carry query parameters).
      formatHint: isHlsUrl(c.url) ? VideoFormat.hls : null,
      viewType: viewType,
      preferMpv: _forceMpv && !platformView,
    );
  }

  String _candidateHost(StreamCandidate c) {
    final localPath = c.localPath;
    if (localPath != null && localPath.isNotEmpty) return 'local file';
    final uri = Uri.tryParse(c.url);
    if (uri == null) return 'unknown source';
    final path = uri.path;
    final ext = path.contains('.') ? path.substring(path.lastIndexOf('.')) : '';
    return '${uri.host}$ext';
  }

  String _diagnosticLine(StreamCandidate c) =>
      '${c.addonName} · ${c.qualityTag ?? c.sourceTier ?? 'source'} · ${_candidateHost(c)}';

  Future<_InitResult?> _raceBatch(List<StreamCandidate> batch) async {
    final completer = Completer<_InitResult?>();
    var failed = 0;
    for (final c in batch) {
      var controller = _makeController(c);
      _controllers.add(controller);
      () async {
        try {
          await controller.initialize().timeout(const Duration(seconds: 15));
          // iOS/macOS: if AVFoundation reports no video dimensions while the
          // stream initialized (audio would play, picture black), retry the
          // same source once with the native platform view (AVPlayerLayer).
          final v = controller.value;
          if (needsPlatformViewFallback(videoWidth: v.size.width, videoHeight: v.size.height)) {
            final fallback = _makeController(c, platformView: true);
            _controllers.add(fallback);
            try {
              await fallback.initialize().timeout(const Duration(seconds: 12));
              if (fallback.value.size.width > 0 && fallback.value.size.height > 0) {
                _controllers.remove(controller);
                _disposeQuietly(controller);
                controller = fallback;
              } else {
                _controllers.remove(fallback);
                _disposeQuietly(fallback);
              }
            } catch (_) {
              _controllers.remove(fallback);
              _disposeQuietly(fallback);
            }
          }
          final ok = controller.value;
          _diagnostics.add('${_diagnosticLine(c)} → ${controller.engineLabel}, ${ok.size.width.round()}×${ok.size.height.round()}');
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
        } catch (e) {
          _diagnostics.add('${_diagnosticLine(c)} → failed: $e');
          _controllers.remove(controller);
          _disposeQuietly(controller);
          failed++;
          if (!completer.isCompleted && failed == batch.length) completer.complete(null);
        }
      }();
    }
    return completer.future;
  }

  Future<void> _attach(_InitResult result, {int? resumeOverrideMs, bool autoSelectAudio = true}) async {
    final controller = result.controller;
    _controller = controller;
    _winner = result.candidate;
    _triedSources.add(_candidateKey(result.candidate));
    final saved = widget.isLive ? null : _state.progressFor(_item.key);
    int? resumeMs;
    if (resumeOverrideMs != null) {
      if (resumeOverrideMs > 1000) resumeMs = resumeOverrideMs;
    } else if (saved != null && saved.positionMs > 3000 && saved.durationMs > 0 && saved.positionMs < saved.durationMs * 0.96) {
      resumeMs = saved.positionMs;
    }
    final fromSaved = resumeOverrideMs == null && resumeMs != null;
    controller.addListener(_onTick);
    if (resumeMs != null) {
      try {
        await controller.seekTo(Duration(milliseconds: resumeMs));
      } catch (_) {}
    }
    if (_playbackSpeed != 1.0) {
      try {
        await controller.setPlaybackSpeed(_playbackSpeed);
      } catch (_) {}
    }
    if (_volume != 1.0) {
      try {
        await controller.setVolume(_volume);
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
      _showResumeHint = fromSaved;
      _resumeHintMs = fromSaved ? (resumeMs ?? 0) : 0;
      _showControls = true;
      _speedBoostActive = false;
    });
    _scheduleHide();
    _syncPipPlayback();
    if (fromSaved) {
      _resumeTimer?.cancel();
      _resumeTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _showResumeHint = false);
      });
    }
    if (autoSelectAudio) unawaited(_applyPreferredAudioLanguage());
  }

  void _onTick() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    _syncPipPlayback();
    final value = controller.value;
    _positionMs = value.position.inMilliseconds;
    _durationMs = value.duration.inMilliseconds;

    if (!_switching && _phase == _Phase.ready && _durationMs > 0) {
      final nearEnd = _positionMs >= _durationMs - 400 && (!value.isPlaying || value.isCompleted);
      if (!_endHandled && nearEnd) {
        _endHandled = true;
        _handlePlaybackEnded();
      } else if (_endHandled && value.isPlaying && _positionMs < _durationMs - 1200) {
        _endHandled = false;
        _dismissUpNext();
      }
    }

    var introChanged = false;
    final marker = _introMarker;
    if (!widget.isLive && widget.seriesKey != null && marker != null && marker.isValid && _phase == _Phase.ready && _durationMs > 0) {
      final inIntro = _positionMs >= marker.startMs && _positionMs < marker.endMs - 150;
      if (inIntro && _state.settings.autoSkipIntro && !_introAutoSkipped && !_switching) {
        _introAutoSkipped = true;
        unawaited(_seekToIntro(marker));
      }
      if (inIntro != _skipIntroVisible) {
        _skipIntroVisible = inIntro;
        introChanged = true;
      }
    } else if (_skipIntroVisible) {
      _skipIntroVisible = false;
      introChanged = true;
    }

    final cue = _cues.isEmpty ? null : activeCueAtWithDelay(_cues, _positionMs, _state.settings.subtitleDelayMs);
    final newCueText = cue?.text;
    var shouldRebuild = introChanged;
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

  void _handlePlaybackEnded() {
    _saveProgress();
    final sleepEndedHere = _sleepEndOfEpisode;
    if (sleepEndedHere) {
      // Sleep timer set to "End of episode": consume it, pause and don't
      // auto-start the next episode.
      _sleepEndOfEpisode = false;
      _sleepPreset = 0;
      _sleepElapsedNotice = true;
      final controller = _controller;
      if (controller != null) unawaited(controller.pause());
    }
    final queue = widget.queue;
    final next = (queue != null && _queueIndex + 1 < queue.length) ? queue[_queueIndex + 1] : null;
    if (next == null) {
      if (sleepEndedHere && mounted) setState(() {});
      return;
    }
    final auto = !sleepEndedHere && _state.settings.autoplayNext && _state.settings.autoPickBestSource;
    _upNextTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _upNextTarget = next;
      _upNextSeconds = auto ? 8 : 0;
    });
    if (auto) {
      _upNextTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted || _upNextTarget == null) {
          timer.cancel();
          return;
        }
        if (_upNextSeconds <= 1) {
          timer.cancel();
          _playNext();
        } else {
          setState(() => _upNextSeconds--);
        }
      });
    }
  }

  void _dismissUpNext() {
    _upNextTimer?.cancel();
    _upNextTimer = null;
    if (mounted && _upNextTarget != null) {
      setState(() {
        _upNextTarget = null;
        _upNextSeconds = 0;
      });
    }
  }

  Future<void> _playNext() async {
    if (_switching) return;
    final queue = widget.queue;
    final next = _upNextTarget ?? ((queue != null && _queueIndex + 1 < queue.length) ? queue[_queueIndex + 1] : null);
    if (next == null) return;
    if (!_state.settings.autoPickBestSource) {
      _upNextTimer?.cancel();
      final picked = await showSourcePickerSheet(
        context,
        item: next.item,
        streamId: next.streamId,
        title: next.displayTitle,
      );
      if (picked == null || !mounted) return;
      await _switchToNext(next, manualCandidates: [picked]);
    } else {
      await _switchToNext(next);
    }
  }

  Future<void> _switchToNext(PlaybackTarget next, {List<StreamCandidate>? manualCandidates}) {
    return _switchTo(next, newIndex: _queueIndex + 1, manualCandidates: manualCandidates);
  }

  Future<void> _openLiveGuide() async {
    final queue = widget.queue;
    if (!widget.isLive || queue == null || queue.length < 2) return;
    _wakeControls();
    final entries = <({int queueIndex, IptvChannel channel})>[];
    for (var i = 0; i < queue.length; i++) {
      final rawId = queue[i].streamId.startsWith('live:') ? queue[i].streamId.substring(5) : '';
      for (final c in _state.channels) {
        if (c.id == rawId) {
          entries.add((queueIndex: i, channel: c));
          break;
        }
      }
    }
    if (entries.isEmpty) return;
    final picked = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: _LiveGuideSheet(entries: entries, currentIndex: _queueIndex, epg: _state.epg),
      ),
    );
    if (picked == null || !mounted || picked == _queueIndex) return;
    await _switchTo(queue[picked], newIndex: picked);
  }

  /// Live TV zapping: wrap around the live channel queue in [_queueIndex].
  void _zapChannel(int delta) {
    final queue = widget.queue;
    if (!widget.isLive || queue == null || queue.length < 2 || _switching) return;
    final nextIndex = (_queueIndex + delta + queue.length) % queue.length;
    unawaited(_switchTo(queue[nextIndex], newIndex: nextIndex));
  }

  Future<void> _switchTo(PlaybackTarget next, {required int newIndex, List<StreamCandidate>? manualCandidates}) async {
    if (_switching) return;
    final startCandidates = manualCandidates ?? next.preCandidates;
    _switching = true;
    _upNextTimer?.cancel();
    _hideTimer?.cancel();
    _resumeTimer?.cancel();
    _saveProgress();
    final oldController = _controller;
    _controller = null;
    if (oldController != null) {
      oldController.removeListener(_onTick);
      try {
        await oldController.close();
      } catch (_) {}
    }
    for (final c in _controllers.toList()) {
      _disposeQuietly(c);
    }
    _controllers.clear();
    if (!mounted) {
      _switching = false;
      return;
    }
    setState(() {
      _queueIndex = newIndex;
      _item = next.item;
      _type = next.item.type;
      _streamId = next.streamId;
      _displayTitle = next.displayTitle;
      _manualCandidates = startCandidates;
      _winner = null;
      _error = null;
      _phase = _Phase.loading;
      _cues = const [];
      _subtitleLang = null;
      _subtitleAddon = null;
      _visibleCueText = null;
      _endHandled = false;
      _upNextTarget = null;
      _upNextSeconds = 0;
      _positionMs = 0;
      _durationMs = 0;
      _showResumeHint = false;
      _sleepElapsedNotice = false;
      _skipIntroVisible = false;
      _introAutoSkipped = false;
      _pendingIntroStartMs = null;
      _showControls = true;
    });
    _triedSources.clear();
    _autoLanguageSwitches = 0;
    _autoLanguageBusy = false;
    _manualSourcePick = false;
    await _start(manualCandidates: startCandidates);
    _switching = false;
  }

  void _saveProgress() {
    if (widget.isLive || _item.type == 'local' || _item.type == 'webdav' || _item.type == 'server' || _item.type == 'xtream') return;
    final controller = _controller;
    if (controller == null) return;
    final duration = controller.value.duration.inMilliseconds;
    if (duration <= 0) return;
    final position = controller.value.position.inMilliseconds;
    unawaited(_state.recordProgress(_item, position, duration));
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
      if (_sleepElapsedNotice) setState(() => _sleepElapsedNotice = false);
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

  PlaybackTarget? get _nextTarget {
    final queue = widget.queue;
    if (queue == null || _queueIndex + 1 >= queue.length) return null;
    return queue[_queueIndex + 1];
  }

  Future<void> _seekToIntro(IntroMarker marker) async {
    final controller = _controller;
    if (controller == null) return;
    await controller.seekTo(Duration(milliseconds: marker.endMs));
    _introAutoSkipped = true;
    if (mounted) {
      setState(() => _skipIntroVisible = false);
    }
    _wakeControls();
  }

  Future<void> _skipIntro() async {
    final marker = _introMarker;
    if (marker == null) return;
    await _seekToIntro(marker);
  }

  Future<void> _toggleMute() async {
    final controller = _controller;
    if (controller == null) return;
    final next = !_muted;
    if (next && _volume > 0.001) _volumeBeforeMute = _volume;
    final target = next ? 0.0 : (_volumeBeforeMute > 0.001 ? _volumeBeforeMute : 1.0);
    try {
      await controller.setVolume(target);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _volume = target;
      _muted = next;
    });
    final l = AppL10n.of(context);
    showVelaSnack(context, next ? l.playerMuted : l.playerSoundOn);
    _wakeControls();
  }

  /// Sets the player volume (0..1) from the right-side slider or mute key.
  Future<void> _setVolume(double value) async {
    final v = value.clamp(0.0, 1.0);
    final controller = _controller;
    try {
      await controller?.setVolume(v);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      if (v > 0.001) _volumeBeforeMute = v;
      _volume = v;
      _muted = v <= 0.001;
    });
    _wakeControls();
  }

  /// Sets the in-player video brightness (0.15..1.0) via a dim overlay.
  void _setBrightness(double value) {
    setState(() => _brightness = value.clamp(0.15, 1.0));
    _wakeControls();
  }

  /// Locks the player to landscape from portrait, or back to portrait.
  Future<void> _toggleOrientation() async {
    final landscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    if (landscape) {
      await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    } else {
      await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    }
    _wakeControls();
  }

  void _onTapLayer() {
    _toggleControls();
  }

  void _onDoubleTapLayer() {
    final pos = _doubleTapPosition;
    if (pos == null) {
      unawaited(_togglePlay());
      return;
    }
    if (widget.isLive || _durationMs <= 0) return;
    final width = MediaQuery.sizeOf(context).width;
    if (pos.dx < width * 0.35) {
      unawaited(_seekRelative(-10000));
      _showSeekFeedback('back');
    } else if (pos.dx > width * 0.65) {
      unawaited(_seekRelative(10000));
      _showSeekFeedback('forward');
    } else {
      unawaited(_togglePlay());
    }
  }

  void _showSeekFeedback(String kind) {
    _seekFeedbackTimer?.cancel();
    setState(() => _seekFeedback = kind);
    _seekFeedbackTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _seekFeedback = null);
    });
    _wakeControls();
  }

  /// Hold anywhere on the video to play at 2x while pressed.
  Future<void> _startSpeedBoost() async {
    if (_speedBoostActive) return;
    final controller = _controller;
    if (controller == null || _phase != _Phase.ready) return;
    try {
      await controller.setPlaybackSpeed(2.0);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    setState(() => _speedBoostActive = true);
  }

  Future<void> _endSpeedBoost() async {
    if (!_speedBoostActive) return;
    final controller = _controller;
    if (controller != null) {
      try {
        await controller.setPlaybackSpeed(_playbackSpeed);
      } catch (_) {}
    }
    if (mounted) setState(() => _speedBoostActive = false);
  }

  /// Vertical drag on the left edge adjusts brightness; on the right edge it
  /// adjusts volume. The HUD is hidden until you drag.
  void _onEdgeDragStart(DragStartDetails details) {
    final width = MediaQuery.sizeOf(context).width;
    final x = details.localPosition.dx;
    String? side;
    if (x <= width * 0.38) {
      side = 'brightness';
      _dragStartValue = ((_brightness - 0.15) / 0.85).clamp(0.0, 1.0);
    } else if (x >= width * 0.62) {
      side = 'volume';
      _dragStartValue = _volume.clamp(0.0, 1.0);
    }
    _dragSide = side;
    if (side == null) return;
    _dragAccum = 0;
    _hudHideTimer?.cancel();
    setState(() => _hudSide = side);
    _wakeControls();
  }

  void _onEdgeDragUpdate(DragUpdateDetails details) {
    final side = _dragSide;
    if (side == null) return;
    final height = MediaQuery.sizeOf(context).height;
    _dragAccum += -details.delta.dy / (height * 0.55);
    final next = (_dragStartValue + _dragAccum).clamp(0.0, 1.0);
    if (side == 'brightness') {
      _setBrightness(0.15 + next * 0.85);
    } else {
      unawaited(_setVolume(next));
    }
  }

  void _onEdgeDragEnd() {
    if (_dragSide == null) return;
    _dragSide = null;
    _hudHideTimer?.cancel();
    _hudHideTimer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) setState(() => _hudSide = null);
    });
  }

  String _candidateKey(StreamCandidate c) => '${c.addonName}|${c.localPath ?? c.url}';

  Future<void> _openSourcesSheet() async {
    _wakeControls();
    final picked = await showModalBottomSheet<StreamCandidate>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SourcesSheet(
        candidates: _allCandidates,
        current: _winner,
        preferredLanguage: _state.settings.audioLanguage,
      ),
    );
    if (picked == null || !mounted) return;
    await _switchSource(picked);
  }

  /// Switches to another source for the same stream, keeping the current
  /// position. The old source keeps playing until the new one is ready.
  Future<void> _switchSource(StreamCandidate candidate) async {
    if (_switching || _phase != _Phase.ready) return;
    final current = _winner;
    if (current != null && _candidateKey(current) == _candidateKey(candidate)) return;
    final l = AppL10n.of(context);
    final position = _positionMs;
    final wasPlaying = _controller?.value.isPlaying ?? true;
    _switching = true;
    _manualSourcePick = true;
    final result = await _raceBatch([candidate]);
    if (result == null) {
      if (mounted) {
        setState(() => _switching = false);
        showVelaSnack(context, l.playerSourceSwitchFailed);
      }
      return;
    }
    if (!mounted || _disposed) {
      _switching = false;
      _disposeQuietly(result.controller);
      return;
    }
    final old = _controller;
    if (old != null) {
      old.removeListener(_onTick);
      _controllers.remove(old);
      _disposeQuietly(old);
    }
    await _attach(result, resumeOverrideMs: position);
    if (!wasPlaying) {
      try {
        await _controller?.pause();
      } catch (_) {}
    }
    _switching = false;
    if (mounted) {
      showVelaSnack(context, AppL10n.of(context).playerSourceSwitched(candidate.addonName));
      _wakeControls();
    }
  }

  /// Auto-selects the preferred audio language track on the current source.
  /// When the source has no track in that language (and the user didn't pick
  /// this source manually), tries other sources — preferring ones that hint
  /// the language — up to 3 switches, keeping the playback position.
  Future<void> _applyPreferredAudioLanguage() async {
    final pref = _state.settings.audioLanguage;
    if (pref == 'any' || widget.isLive) return;
    final controller = _controller;
    if (controller == null || !controller.isAudioTrackSupportAvailable()) return;
    final langName = audioLanguageDisplayName(pref);
    List<VideoAudioTrack> tracks;
    try {
      tracks = await controller.getAudioTracks();
    } catch (_) {
      return;
    }
    if (!mounted || _disposed || _controller != controller) return;
    for (var i = 0; i < tracks.length; i++) {
      final t = tracks[i];
      if (languageMatchesPreference(pref, t.language) || languageMatchesPreference(pref, t.label)) {
        if (!t.isSelected) {
          try {
            await controller.selectAudioTrack(t.id);
          } catch (_) {}
        }
        if (!mounted || _controller != controller) return;
        final label = audioTrackLabel(language: t.language, label: t.label, index: i);
        setState(() => _audioTrackSummary = label);
        final provider = _winner?.addonName ?? '';
        final l = AppL10n.of(context);
        showVelaSnack(context, _autoLanguageSwitches > 0 ? l.playerAudioFoundOnSource(label, provider) : l.playerAudioAutoSelected(label));
        _autoLanguageSwitches = 0;
        return;
      }
    }
    if (_manualSourcePick || _autoLanguageBusy) return;
    final l = AppL10n.of(context);
    if (_autoLanguageSwitches >= 3) {
      if (mounted) showVelaSnack(context, l.playerAudioLanguageNotFound(langName));
      return;
    }
    _autoLanguageBusy = true;
    _autoLanguageSwitches++;
    showVelaSnack(context, l.playerSearchingAudioLanguage(langName));
    final found = await _findSourceWithLanguage(pref, manual: false);
    _autoLanguageBusy = false;
    if (found) {
      _autoLanguageSwitches = 0;
    } else if (mounted) {
      showVelaSnack(context, l.playerAudioLanguageNotFound(langName));
    }
  }

  /// Tries other sources until one exposes an audio track in [code]. The
  /// current source keeps playing while candidates are probed; only a source
  /// that actually has the language is attached (keeping the position).
  Future<bool> _findSourceWithLanguage(String code, {required bool manual}) async {
    if (_switching) return false;
    final currentKey = _winner == null ? null : _candidateKey(_winner!);
    final others = _allCandidates
        .where((c) => c.playable && _candidateKey(c) != currentKey && (manual || !_triedSources.contains(_candidateKey(c))))
        .toList();
    if (others.isEmpty) return false;
    final hinted = others.where((c) => candidateMatchesAudioLanguage(c, code)).toList();
    final rest = others.where((c) => !candidateMatchesAudioLanguage(c, code)).toList();
    final ordered = [...hinted, ...rest];
    final maxAttempts = manual ? 5 : 3;
    var attempts = 0;
    _switching = true;
    for (final candidate in ordered) {
      if (attempts >= maxAttempts || !mounted || _disposed) break;
      attempts++;
      _triedSources.add(_candidateKey(candidate));
      final result = await _raceBatch([candidate]);
      if (result == null) continue;
      if (!mounted || _disposed) {
        _disposeQuietly(result.controller);
        _switching = false;
        return false;
      }
      VideoAudioTrack? match;
      var trackIndex = 0;
      try {
        if (result.controller.isAudioTrackSupportAvailable()) {
          final tracks = await result.controller.getAudioTracks();
          for (var i = 0; i < tracks.length; i++) {
            final t = tracks[i];
            if (languageMatchesPreference(code, t.language) || languageMatchesPreference(code, t.label)) {
              match = t;
              trackIndex = i;
              break;
            }
          }
        }
      } catch (_) {}
      if (match == null) {
        _controllers.remove(result.controller);
        _disposeQuietly(result.controller);
        continue;
      }
      final old = _controller;
      final position = _positionMs;
      final wasPlaying = old?.value.isPlaying ?? true;
      if (old != null) {
        old.removeListener(_onTick);
        _controllers.remove(old);
        _disposeQuietly(old);
      }
      _manualSourcePick = manual;
      _switching = false;
      await _attach(result, resumeOverrideMs: position, autoSelectAudio: false);
      try {
        if (!match.isSelected) await result.controller.selectAudioTrack(match.id);
      } catch (_) {}
      if (!wasPlaying) {
        try {
          await _controller?.pause();
        } catch (_) {}
      }
      if (!mounted) return true;
      final label = audioTrackLabel(language: match.language, label: match.label, index: trackIndex);
      setState(() => _audioTrackSummary = label);
      final l = AppL10n.of(context);
      showVelaSnack(context, l.playerAudioFoundOnSource(label, candidate.addonName));
      _wakeControls();
      return true;
    }
    _switching = false;
    return false;
  }

  /// Manual audio-language pick from the audio sheet: selects a matching track
  /// on the current source when available, otherwise looks in other sources.
  Future<void> _changeAudioLanguage(String code) async {
    final langName = audioLanguageDisplayName(code);
    final l = AppL10n.of(context);
    final controller = _controller;
    if (controller != null && controller.isAudioTrackSupportAvailable()) {
      List<VideoAudioTrack> tracks = const [];
      try {
        tracks = await controller.getAudioTracks();
      } catch (_) {}
      for (var i = 0; i < tracks.length; i++) {
        final t = tracks[i];
        if (languageMatchesPreference(code, t.language) || languageMatchesPreference(code, t.label)) {
          final label = audioTrackLabel(language: t.language, label: t.label, index: i);
          if (!t.isSelected) {
            try {
              await controller.selectAudioTrack(t.id);
            } catch (_) {
              if (mounted) showVelaSnack(context, l.playerAudioSwitchFailed);
              return;
            }
          }
          if (!mounted) return;
          setState(() => _audioTrackSummary = label);
          showVelaSnack(context, l.playerAudioTrackPicked(label));
          _wakeControls();
          return;
        }
      }
    }
    if (widget.isLive) {
      if (mounted) showVelaSnack(context, l.playerAudioLanguageNotFound(langName));
      return;
    }
    if (!mounted) return;
    showVelaSnack(context, l.playerSearchingAudioLanguage(langName));
    final found = await _findSourceWithLanguage(code, manual: true);
    if (!found && mounted) showVelaSnack(context, l.playerAudioLanguageNotFound(langName));
  }

  /// Hardware-keyboard / TV remote shortcuts: Space (or media play/pause/K)
  /// toggles playback, Left/Right seek ±10 s, M mutes, Esc goes back.
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    if (_phase != _Phase.ready || _controller == null) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final firstPress = event is KeyDownEvent;
    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.mediaPlayPause || key == LogicalKeyboardKey.keyK) {
      if (firstPress) _togglePlay();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.mediaRewind) {
      _seekRelative(-10000);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.mediaFastForward) {
      _seekRelative(10000);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyM) {
      if (firstPress) _toggleMute();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack) {
      if (firstPress && !_pipInPip) Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String? get _externalStreamUrl {
    final winner = _winner;
    if (winner == null) return null;
    if (widget.type == 'local' || winner.localPath != null) return null;
    return canHandOffToExternalPlayer(winner.url) ? winner.url : null;
  }

  Future<void> _openMoreSheet() async {
    _wakeControls();
    final l = AppL10n.of(context);
    final sourceSummary = _winner == null
        ? null
        : [
            _winner!.addonName,
            if (_winner!.qualityTag != null && _winner!.qualityTag!.isNotEmpty) _winner!.qualityTag!,
          ].join(' · ');
    final action = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MorePlaybackSheet(
        sourceSummary: sourceSummary,
        audioSummary: _audioTrackSummary,
        sizeSummary: videoFitLabel(l, _videoFit),
        showPip: _pipSupported,
        externalEnabled: _externalStreamUrl != null,
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'sources':
        await _openSourcesSheet();
      case 'audio':
        await _openAudioTracksSheet();
      case 'size':
        await _openVideoSizeSheet();
      case 'pip':
        await _enterPip();
      case 'external':
        await _launchExternal();
    }
  }

  Future<void> _enterPip() async {
    final ok = await _pip.enter();
    if (!mounted) return;
    if (!ok) showVelaSnack(context, AppL10n.of(context).playerPipUnavailable);
  }

  Future<void> _launchExternal() async {
    final url = _externalStreamUrl;
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    // Pause in-app playback so two players don't play audio at once.
    try {
      await _controller?.pause();
    } catch (_) {}
    _syncPipPlayback();
    final launch = widget.externalLauncher ?? launchInExternalPlayer;
    final ok = await launch(uri);
    if (!mounted) return;
    if (!ok) showVelaSnack(context, AppL10n.of(context).playerNoExternalApp);
    _wakeControls();
  }

  Future<void> _openAudioTracksSheet() async {
    final controller = _controller;
    if (controller == null) return;
    _wakeControls();
    final currentKey = _winner == null ? null : _candidateKey(_winner!);
    final sources = _allCandidates.where((c) => c.playable).toList();
    final picked = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AudioTracksSheet(
        controller: controller,
        sources: sources,
        currentKey: currentKey,
        preferredLanguage: _state.settings.audioLanguage,
      ),
    );
    if (!mounted || picked == null) return;
    final l = AppL10n.of(context);
    if (picked.startsWith('track:')) {
      final label = picked.substring(6);
      setState(() => _audioTrackSummary = label);
      showVelaSnack(context, l.playerAudioTrackPicked(label));
      _wakeControls();
    } else if (picked.startsWith('lang:')) {
      await _changeAudioLanguage(picked.substring(5));
    } else if (picked.startsWith('source:')) {
      final index = int.tryParse(picked.substring(7));
      if (index != null && index >= 0 && index < sources.length) {
        await _switchSource(sources[index]);
      }
    }
  }

  Future<void> _openIntroSheet() async {
    final key = widget.seriesKey;
    if (key == null) return;
    final l = AppL10n.of(context);
    _wakeControls();
    final action = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _IntroSheet(
        marker: _introMarker,
        pendingStartMs: _pendingIntroStartMs,
        positionMs: _positionMs,
      ),
    );
    if (action == null || !mounted) return;
    final nowMs = _positionMs;
    if (action == 'start') {
      setState(() => _pendingIntroStartMs = nowMs);
      showVelaSnack(context, l.playerIntroStartSet(_formatTime(nowMs)));
    } else if (action == 'end') {
      final start = _pendingIntroStartMs;
      if (start == null || nowMs <= start + 250) {
        showVelaSnack(context, l.playerIntroSetStartFirst);
        return;
      }
      final marker = IntroMarker(startMs: start, endMs: nowMs);
      await _state.saveIntroMarker(key, marker);
      if (!mounted) return;
      setState(() {
        _introMarker = marker;
        _pendingIntroStartMs = null;
        _introAutoSkipped = false;
      });
      showVelaSnack(context, l.playerIntroSaved(_formatTime(marker.startMs), _formatTime(marker.endMs)));
    } else if (action == 'clear') {
      await _state.clearIntroMarker(key);
      if (!mounted) return;
      setState(() {
        _introMarker = null;
        _pendingIntroStartMs = null;
        _skipIntroVisible = false;
        _introAutoSkipped = false;
      });
      showVelaSnack(context, l.playerIntroCleared);
    }
  }

  void _onSleepTick(int remaining) {
    if (!mounted) return;
    setState(() => _sleepRemainingSec = remaining);
  }

  void _onSleepElapsed() {
    if (!mounted) return;
    final controller = _controller;
    if (controller != null && controller.value.isPlaying) {
      unawaited(controller.pause());
      _saveProgress();
    }
    setState(() {
      _sleepRemainingSec = 0;
      _sleepPreset = 0;
      _sleepEndOfEpisode = false;
      _sleepElapsedNotice = true;
    });
  }

  void _applySleepChoice(int choice) {
    // 0 = Off, -1 = End of episode, >0 = minutes
    _sleepRunner?.cancel();
    setState(() {
      _sleepPreset = choice;
      _sleepRemainingSec = 0;
      _sleepEndOfEpisode = choice == -1;
      _sleepElapsedNotice = false;
    });
    if (choice > 0) {
      _sleepRunner?.start(Duration(minutes: choice));
    }
  }

  Future<void> _openSleepTimerSheet() async {
    _wakeControls();
    final l = AppL10n.of(context);
    final selected = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PlayerOptionsSheet<int>(
        title: l.playerSleepTimer,
        subtitle: l.playerSleepSubtitle,
        options: [
          _PlayerSheetOption(value: 0, label: l.commonOff, selected: _sleepPreset == 0, key: const ValueKey('player-sleep-off')),
          for (final m in const [15, 30, 45, 60])
            _PlayerSheetOption(value: m, label: l.playerMinutes(m), selected: _sleepPreset == m, key: ValueKey('player-sleep-$m')),
          _PlayerSheetOption(value: -1, label: l.playerEndOfEpisode, selected: _sleepPreset == -1, key: const ValueKey('player-sleep-end')),
        ],
      ),
    );
    if (selected != null && mounted) _applySleepChoice(selected);
  }

  static String _speedLabel(double speed) =>
      speed == speed.roundToDouble() ? '${speed.round()}×' : '${speed.toString()}×';

  String _formatSleep(int totalSeconds) {
    final m = (totalSeconds ~/ 60).clamp(0, 999);
    final s = (totalSeconds % 60).clamp(0, 59);
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  /// Video size / aspect sheet: fit, fill (crop), stretch, forced 16:9 or 4:3,
  /// and 100% (one video pixel per physical screen pixel).
  Future<void> _openVideoSizeSheet() async {
    _wakeControls();
    final l = AppL10n.of(context);
    final picked = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PlayerOptionsSheet<String>(
        title: l.playerVideoSize,
        subtitle: l.playerVideoSizeSubtitle,
        options: [
          for (final id in kVideoFitIds)
            _PlayerSheetOption(
              value: id,
              label: videoFitLabel(l, id),
              subtitle: videoFitDescription(l, id),
              icon: _videoFitIcon(id),
              selected: _videoFit == id,
              key: ValueKey('video-fit-$id'),
            ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    _setVideoFit(picked);
  }

  void _setVideoFit(String id) {
    final next = normalizeVideoFit(id);
    if (next == _videoFit) return;
    setState(() => _videoFit = next);
    // Persist per profile (and sync it) so the choice carries over to the
    // next video and other devices.
    unawaited(_state.setVideoFit(next));
    final l = AppL10n.of(context);
    showVelaSnack(context, l.playerVideoSizePicked(videoFitLabel(l, next)));
    _wakeControls();
  }

  Future<void> _openSpeedSheet() async {
    _wakeControls();
    final l = AppL10n.of(context);
    final selected = await showModalBottomSheet<double>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PlayerOptionsSheet<double>(
        title: l.playerPlaybackSpeed,
        subtitle: l.playerSpeedSheetSubtitle,
        options: [
          for (final s in _speedOptions)
            _PlayerSheetOption(
              value: s,
              label: _speedLabel(s),
              subtitle: s == 1.0 ? l.playerNormal : null,
              selected: (_playbackSpeed - s).abs() < 0.001,
              key: ValueKey('player-speed-${s.toString()}'),
            ),
        ],
      ),
    );
    if (selected != null && mounted) await _setPlaybackSpeed(selected);
  }

  Future<void> _setPlaybackSpeed(double speed) async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.setPlaybackSpeed(speed);
    } catch (_) {
      if (mounted) showVelaSnack(context, AppL10n.of(context).playerSpeedCantChange);
      return;
    }
    if (!mounted) return;
    setState(() => _playbackSpeed = speed);
    _wakeControls();
  }

  Future<void> _openSubtitles() async {
    _wakeControls();
    final future = _state.fetchSubtitles(_type, _streamId);
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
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

  /// Retries the current title starting directly on the libmpv engine (iOS),
  /// skipping AVPlayer — the manual escape hatch when AVPlayer "plays" audio
  /// without picture for a stream libmpv can decode.
  void _retryWithMpv() {
    for (final c in _controllers.toList()) {
      _disposeQuietly(c);
    }
    _controllers.clear();
    _controller = null;
    _forceMpv = true;
    _start(manualCandidates: _manualCandidates);
  }

  String _diagnosticsText(AppL10n l) {
    final engine = _forceMpv
        ? l.playerMpvTried
        : (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS ? 'AVPlayer + mpv (libmpv) fallback' : 'video_player');
    final lines = <String>[
      '$_displayTitle (${_item.type}${_streamId.isNotEmpty ? ' · $_streamId' : ''})',
      l.playerStreamDetailsEngine(engine),
      if (_error != null && _error!.isNotEmpty) 'error: $_error',
      if (_allCandidates.isNotEmpty) 'candidates: ${_allCandidates.where((c) => c.playable).length} playable / ${_allCandidates.length} total',
      if (_diagnostics.isEmpty) l.playerStreamDetailsEmpty,
      ..._diagnostics,
    ];
    return lines.join('\n');
  }

  Future<void> _showStreamDetails() async {
    _wakeControls();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _StreamDetailsSheet(text: _diagnosticsText(AppL10n.of(sheetContext))),
    );
  }

  /// Opens the Sources sheet from a failed / no-sources state so the user can
  /// inspect the resources list and retry with any pick.
  Future<void> _checkSources() async {
    for (final c in _controllers.toList()) {
      _disposeQuietly(c);
    }
    _controllers.clear();
    _controller = null;
    final picked = await showSourcePickerSheet(
      context,
      item: _item,
      streamId: _streamId,
      title: _displayTitle,
    );
    if (picked == null || !mounted || _disposed) return;
    _manualCandidates = [picked];
    await _start(manualCandidates: [picked]);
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
      final cue = activeCueAtWithDelay(_cues, _positionMs, _state.settings.subtitleDelayMs);
      if (mounted) {
        setState(() => _visibleCueText = cue?.text);
        _wakeControls();
      }
      if (cues.isEmpty) showVelaSnack(context, AppL10n.of(context).playerSubtitleNoLines);
    } catch (_) {
      if (mounted) showVelaSnack(context, AppL10n.of(context).playerSubtitleLoadFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    // A rebuild can arrive while a source/episode switch has cleared the
    // controller but not yet flipped the phase; only treat as ready when the
    // controller is still there.
    final ready = _phase == _Phase.ready && _controller != null;
    return Focus(
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (ready) _buildVideo() else _buildStatus(),
          if (ready && !_pipInPip) _buildOverlay(),
          if (ready && !_pipInPip && _upNextTarget != null) _buildUpNextOverlay(),
        ],
      ),
      ),
    );
  }

  Widget _buildVideo() {
    final controller = _controller!;
    return Stack(
      fit: StackFit.expand,
      children: [
        // SafeArea keeps the video inside the notch / Dynamic Island / cutout
        // and away from the home indicator on any screen shape, in every mode.
        SafeArea(
          key: const Key('player-video-area'),
          child: ValueListenableBuilder<int>(
            // The engine can switch at runtime (AVPlayer → libmpv fallback), so
            // the picture layout is rebuilt whenever that happens.
            valueListenable: controller.engineRevision,
            builder: (context, _, _) => _buildVideoPicture(controller),
          ),
        ),
        // In-player brightness: a dim layer between the video and the
        // subtitles/controls so those stay readable.
        if (_brightness < 0.999)
          Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(
                key: const Key('player-brightness-overlay'),
                color: Colors.black.withValues(alpha: ((1 - _brightness) * 0.9).clamp(0.0, 0.9)),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildVideoPicture(VelaVideoController controller) {
    final value = controller.value;
    final ratio = value.aspectRatio > 0 ? value.aspectRatio : 16 / 9;
    final mpv = controller.isMpv;
    final pictureKey = const Key('player-video-picture');
    switch (_videoFit) {
      case kVideoFitFill:
        // Cover the player area, cropping whatever does not fit (center crop).
        // libmpv has its own cover fit, so it gets the full player box directly
        // instead of the tiny-box-then-scale trick used for the native texture.
        if (mpv) {
          return VelaVideoView(key: pictureKey, controller: controller, fit: BoxFit.cover);
        }
        return ClipRect(
          key: pictureKey,
          child: SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(width: ratio, height: 1, child: VelaVideoView(controller: controller)),
            ),
          ),
        );
      case kVideoFitStretch:
        // Fill the player area and distort the picture to its shape.
        return VelaVideoView(
          key: pictureKey,
          controller: controller,
          fit: mpv ? BoxFit.fill : BoxFit.contain,
        );
      case kVideoFit16x9:
      case kVideoFit4x3:
        return Center(
          child: AspectRatio(
            key: pictureKey,
            aspectRatio: videoFitForcedRatio(_videoFit) ?? ratio,
            child: VelaVideoView(controller: controller, fit: BoxFit.contain),
          ),
        );
      case kVideoFitOriginal:
        // 100%: one video pixel per physical screen pixel; clip when bigger
        // than the player area, centered when smaller.
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final rotated = value.rotationCorrection % 180 == 90;
        final videoW = rotated ? value.size.height : value.size.width;
        final videoH = rotated ? value.size.width : value.size.height;
        final fallback = MediaQuery.sizeOf(context);
        final native = videoW > 0 && videoH > 0
            ? videoFitOriginalLogicalSize(videoW.round(), videoH.round(), dpr)
            : fallback;
        return ClipRect(
          child: OverflowBox(
            minWidth: 0,
            minHeight: 0,
            maxWidth: double.infinity,
            maxHeight: double.infinity,
            alignment: Alignment.center,
            child: SizedBox(
              key: pictureKey,
              width: native.width,
              height: native.height,
              child: VelaVideoView(controller: controller, fit: BoxFit.contain),
            ),
          ),
        );
      default: // kVideoFitFit
        return Center(
          child: AspectRatio(
            key: pictureKey,
            aspectRatio: ratio,
            child: VelaVideoView(controller: controller, fit: BoxFit.contain),
          ),
        );
    }
  }

  Widget _buildStatus() {
    final l = AppL10n.of(context);
    if (_phase == _Phase.loading) {
      return Stack(
        children: [
          Center(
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
                    l.playerFindingSource,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: VelaColors.text),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _displayTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: VelaColors.muted),
                  ),
                ],
              ),
            ),
          ),
          // Always offer a way back while sources are being searched — iOS has
          // no system back button and the player top bar only exists once ready.
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Align(
                alignment: Alignment.topLeft,
                child: GlassIconButton(
                  key: const Key('player-loading-back'),
                  icon: Icons.arrow_back_rounded,
                  tooltip: l.commonBack,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ],
      );
    }

    final isNoSources = _phase == _Phase.noSources;
    final message = isNoSources ? l.playerNoPlayableMessage : (_error ?? l.playerStartFailed);
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EmptyState(
                icon: isNoSources ? Icons.search_off_rounded : Icons.error_outline_rounded,
                title: isNoSources ? l.playerNoSourcesTitle : l.playerCantPlayTitle,
                message: message,
                compact: true,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                // Wrap so the two buttons flow onto separate lines at large
                // accessibility text sizes or with longer translations.
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    GhostButton(label: l.commonBack, icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
                    GhostButton(
                      key: const Key('player-check-sources'),
                      label: l.playerCheckSources,
                      icon: Icons.playlist_play_rounded,
                      onTap: _checkSources,
                    ),
                    GhostButton(
                      label: l.homeTryAgain,
                      icon: Icons.refresh_rounded,
                      filled: true,
                      onTap: () {
                        for (final c in _controllers.toList()) {
                          _disposeQuietly(c);
                        }
                        _controllers.clear();
                        _controller = null;
                        _start(manualCandidates: _manualCandidates);
                      },
                    ),
                    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
                      GhostButton(
                        key: const Key('player-force-mpv'),
                        label: l.playerTryMpv,
                        icon: Icons.memory_rounded,
                        onTap: _retryWithMpv,
                      ),
                  ],
                ),
              ),
              if (_phase == _Phase.error && _allCandidates.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(
                    l.playerTriedSources(_allCandidates.where((c) => c.playable).length),
                    style: TextStyle(fontSize: 11.5, color: VelaColors.faint),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: TextButton.icon(
                  key: const Key('player-stream-details'),
                  onPressed: _showStreamDetails,
                  icon: Icon(Icons.info_outline_rounded, size: 17, color: VelaColors.muted),
                  label: Text(l.playerStreamDetails, style: TextStyle(fontSize: 12.5, color: VelaColors.muted)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpNextOverlay() {
    final l = AppL10n.of(context);
    final next = _upNextTarget!;
    final auto = _upNextSeconds > 0;
    final hint = auto
        ? l.playerAutoPlayingIn(_upNextSeconds)
        : (_sleepElapsedNotice
            ? l.playerSleepEndedTapNext
            : (!_state.settings.autoplayNext
                ? l.playerAutoplayOff
                : (_state.settings.autoPickBestSource ? l.playerReadyNext : l.playerPickSourceToContinue)));
    return Positioned(
      left: 16,
      right: 16,
      bottom: 96,
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 11, 10, 11),
              decoration: BoxDecoration(
                color: const Color(0xF21B1D27),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 24, offset: const Offset(0, 8))],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.playerUpNext,
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: VelaColors.accentText),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          next.displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: -0.2),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: VelaColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GhostButton(label: l.commonCancel, height: 38, onTap: _dismissUpNext),
                  const SizedBox(width: 8),
                  GhostButton(
                    label: auto ? l.playerPlayNow : l.playerPlayNext,
                    icon: Icons.play_arrow_rounded,
                    filled: true,
                    height: 38,
                    onTap: _playNext,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  ({EpgProgramme? now, EpgProgramme? next}) _liveNowNext() {
    if (!widget.isLive) return (now: null, next: null);
    final rawId = _item.id.startsWith('live:') ? _item.id.substring(5) : '';
    IptvChannel? channel;
    for (final c in _state.channels) {
      if (c.id == rawId) {
        channel = c;
        break;
      }
    }
    if (channel == null) return (now: null, next: null);
    final programmes = _state.epg.forChannel(tvgId: channel.tvgId, channelId: channel.id, name: channel.name);
    final now = DateTime.now().toUtc();
    EpgProgramme? current;
    EpgProgramme? upcoming;
    for (final p in programmes) {
      if (p.isNowAt(now)) current = p;
      if (p.start.isAfter(now) && (upcoming == null || p.start.isBefore(upcoming.start))) upcoming = p;
    }
    return (now: current, next: upcoming);
  }

  Widget _buildOverlay() {
    final l = AppL10n.of(context);
    final controller = _controller!;
    final value = controller.value;
    final isPlaying = value.isPlaying;
    final durationMs = _durationMs > 0 ? _durationMs : 1;
    final sliderValue = _positionMs.clamp(0, durationMs).toDouble();
    final liveGuide = widget.isLive ? _liveNowNext() : (now: null, next: null);
    final subtitleStyle = SubtitleStyle.fromSettings(_state.settings);
    final safePad = MediaQuery.paddingOf(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Subtitles
        if (_visibleCueText != null && _visibleCueText!.isNotEmpty)
          Positioned(
            left: 28 + safePad.left,
            right: 28 + safePad.right,
            bottom: _showControls ? 112 : 42,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  key: const Key('player-subtitle-box'),
                  padding: EdgeInsets.symmetric(horizontal: subtitleStyle.padH(), vertical: subtitleStyle.padV()),
                  decoration: subtitleStyle.backgroundOpacity > 0
                      ? BoxDecoration(
                          color: Colors.black.withValues(alpha: subtitleStyle.backgroundOpacity),
                          borderRadius: BorderRadius.circular(8),
                        )
                      : null,
                  child: Text(
                    _visibleCueText!,
                    key: const Key('player-subtitle-text'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: subtitleStyle.textColor,
                      fontSize: subtitleStyle.fontSize(),
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      shadows: subtitleStyle.needsShadow ? const [Shadow(color: Colors.black, blurRadius: 4)] : null,
                    ),
                  ),
                ),
              ),
            ),
          ),

        // Gesture layer: tap toggles controls, double-tap on the sides seeks
        // ±10 s (center toggles play/pause), hold plays at 2x, and vertical
        // drags on the left/right edges adjust brightness/volume.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onTapLayer,
          onDoubleTapDown: (d) => _doubleTapPosition = d.localPosition,
          onDoubleTap: _onDoubleTapLayer,
          onLongPressStart: (_) => unawaited(_startSpeedBoost()),
          onLongPressEnd: (_) => unawaited(_endSpeedBoost()),
          onLongPressCancel: () => unawaited(_endSpeedBoost()),
          onVerticalDragStart: _onEdgeDragStart,
          onVerticalDragUpdate: _onEdgeDragUpdate,
          onVerticalDragEnd: (_) => _onEdgeDragEnd(),
          onVerticalDragCancel: _onEdgeDragEnd,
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
                    l.playerResumedFrom(_formatTime(_resumeHintMs)),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: VelaColors.text),
                  ),
                ),
              ),
            ),
          ),

        if (_skipIntroVisible && _introMarker != null)
          Positioned(
            right: 22 + safePad.right,
            bottom: _showControls ? 152 : 58,
            child: _PlayerActionPill(
              key: const Key('player-skip-intro'),
              icon: Icons.skip_next_rounded,
              label: l.playerSkipIntro,
              onTap: _skipIntro,
            ),
          ),

        if (_nextTarget != null &&
            _phase == _Phase.ready &&
            _durationMs > 0 &&
            _positionMs >= _durationMs - 60000 &&
            _positionMs < _durationMs - 500 &&
            _upNextTarget == null)
          Positioned(
            left: 22 + safePad.left,
            bottom: _showControls ? 152 : 58,
            child: IgnorePointer(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Container(
                  key: const Key('player-next-preview'),
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.playlist_play_rounded, size: 15, color: VelaColors.accentText),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          l.playerNextTitle(_nextTarget!.displayTitle),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: VelaColors.text),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

        if (_sleepElapsedNotice)
          Positioned(
            top: 70,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  key: const Key('player-sleep-ended'),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bedtime_rounded, size: 14, color: VelaColors.accentText),
                      const SizedBox(width: 6),
                      Text(l.playerSleepEndedPaused, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: VelaColors.text)),
                    ],
                  ),
                ),
              ),
            ),
          ),

        // MX-style hidden edge HUDs: only shown while dragging an edge.
        if (!_pipInPip && _hudSide != null)
          Positioned(
            left: _hudSide == 'brightness' ? safePad.left + 14 : null,
            right: _hudSide == 'volume' ? safePad.right + 14 : null,
            top: 0,
            bottom: 0,
            child: Center(
              child: _EdgeHud(
                key: Key(_hudSide == 'brightness' ? 'player-brightness-hud' : 'player-volume-hud'),
                icon: _hudSide == 'brightness'
                    ? Icons.brightness_6_rounded
                    : (_muted || _volume <= 0.001
                        ? Icons.volume_off_rounded
                        : (_volume < 0.5 ? Icons.volume_down_rounded : Icons.volume_up_rounded)),
                value: _hudSide == 'brightness' ? ((_brightness - 0.15) / 0.85).clamp(0.0, 1.0) : _volume.clamp(0.0, 1.0),
              ),
            ),
          ),

        if (_seekFeedback != null)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Container(
                  key: const Key('player-seek-feedback'),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_seekFeedback == 'back' ? Icons.replay_10_rounded : Icons.forward_10_rounded, size: 20, color: Colors.white),
                      const SizedBox(width: 6),
                      Text(
                        _seekFeedback == 'back' ? l.playerSeekBackFeedback : l.playerSeekForwardFeedback,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

        if (_speedBoostActive)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Container(
                  key: const Key('player-speed-boost-indicator'),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.fast_forward_rounded, size: 18, color: Colors.white),
                      const SizedBox(width: 5),
                      Text(l.playerSpeedBoostLabel, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white)),
                    ],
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
                        child: LayoutBuilder(
                          builder: (context, bar) {
                            final narrow = bar.maxWidth < 640;
                            final titleBlock = Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _displayTitle,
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
                                  style: TextStyle(fontSize: 11.5, color: VelaColors.muted),
                                ),
                              ],
                            );
                            final backButton = GlassIconButton(
                              key: const Key('player-back'),
                              icon: Icons.arrow_back_rounded,
                              tooltip: l.commonBack,
                              onTap: () => Navigator.of(context).pop(),
                            );
                            final rotateButton = GlassIconButton(
                              key: const Key('player-rotate-button'),
                              icon: Icons.screen_rotation_rounded,
                              tooltip: MediaQuery.orientationOf(context) == Orientation.landscape ? l.playerRotatePortrait : l.playerRotateLandscape,
                              onTap: _toggleOrientation,
                            );
                            final actions = <Widget>[
                              if (widget.isLive && widget.queue != null && widget.queue!.length > 1) ...[
                                GlassIconButton(
                                  key: const Key('player-prev-channel'),
                                  icon: Icons.skip_previous_rounded,
                                  tooltip: l.playerPrevChannel,
                                  onTap: () => _zapChannel(-1),
                                ),
                                const SizedBox(width: 6),
                                GlassIconButton(
                                  key: const Key('player-next-channel'),
                                  icon: Icons.skip_next_rounded,
                                  tooltip: l.playerNextChannel,
                                  onTap: () => _zapChannel(1),
                                ),
                                const SizedBox(width: 6),
                                GlassIconButton(
                                  key: const Key('player-live-guide'),
                                  icon: Icons.list_alt_rounded,
                                  tooltip: l.playerChannelGuide,
                                  onTap: _openLiveGuide,
                                ),
                                const SizedBox(width: 6),
                              ],
                              GlassIconButton(
                                icon: Icons.subtitles_rounded,
                                tooltip: _subtitleLang == null ? l.playerSubtitles : l.playerSubtitlesWith(_subtitleLang!),
                                onTap: _openSubtitles,
                              ),
                              const SizedBox(width: 6),
                              GlassIconButton(
                                key: const Key('player-size-button'),
                                icon: _videoFitIcon(_videoFit),
                                tooltip: '${l.playerVideoSize}: ${videoFitLabel(l, _videoFit)}',
                                onTap: _openVideoSizeSheet,
                              ),
                              const SizedBox(width: 6),
                              GlassIconButton(
                                icon: Icons.speed_rounded,
                                tooltip: l.playerPlaybackSpeed,
                                onTap: _openSpeedSheet,
                              ),
                              if (widget.seriesKey != null && !widget.isLive) ...[
                                const SizedBox(width: 6),
                                GlassIconButton(
                                  icon: Icons.movie_filter_outlined,
                                  tooltip: l.playerIntroMarkers,
                                  onTap: _openIntroSheet,
                                ),
                              ],
                              const SizedBox(width: 6),
                              GlassIconButton(
                                key: const Key('player-sources-button'),
                                icon: Icons.swap_horiz_rounded,
                                tooltip: l.playerChangeSource,
                                onTap: _openSourcesSheet,
                              ),
                            ];
                            final chips = <Widget>[
                              if (_playbackSpeed != 1.0)
                                _PlayerPill(key: const Key('player-speed-chip'), label: _speedLabel(_playbackSpeed)),
                              if (_sleepPreset != 0)
                                _PlayerPill(
                                  key: const Key('player-sleep-chip'),
                                  icon: Icons.bedtime_rounded,
                                  label: _sleepEndOfEpisode ? l.playerSleepEndOfEpisodeChip : l.playerSleepChip(_formatSleep(_sleepRemainingSec)),
                                ),
                            ];
                            if (!narrow) {
                              return Row(
                                children: [
                                  backButton,
                                  const SizedBox(width: 8),
                                  ...actions,
                                  const SizedBox(width: 8),
                                  rotateButton,
                                  const SizedBox(width: 12),
                                  Expanded(child: titleBlock),
                                  for (final chip in chips) Padding(padding: const EdgeInsets.only(left: 8), child: chip),
                                ],
                              );
                            }
                            // Portrait / narrow: two compact rows so nothing overflows.
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    backButton,
                                    const SizedBox(width: 8),
                                    rotateButton,
                                    const SizedBox(width: 10),
                                    Expanded(child: titleBlock),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      ...actions,
                                      for (final chip in chips) Padding(padding: const EdgeInsets.only(left: 8), child: chip),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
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
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const SizedBox(width: 6, height: 6, child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFF6B5E)))),
                                          const SizedBox(width: 6),
                                          Text(l.playerLiveBadge, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: Color(0xFFFFC4BC))),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            widget.queue != null && widget.queue!.length > 1
                                                ? '#${_queueIndex + 1} · ${_winner?.addonName ?? l.navLiveTv}'
                                                : (_winner?.addonName ?? l.navLiveTv),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: VelaColors.textDim),
                                          ),
                                          if (liveGuide.now != null)
                                            Padding(
                                              padding: const EdgeInsets.only(top: 2),
                                              child: Text(
                                                liveGuide.next != null
                                                    ? l.playerNowNextBoth(liveGuide.now!.title, liveGuide.next!.title)
                                                    : l.liveNow(liveGuide.now!.title),
                                                key: const Key('live-player-now-next'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 11, color: VelaColors.muted),
                                              ),
                                            ),
                                        ],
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
                                  tooltip: l.playerBack10,
                                ),
                                const SizedBox(width: 18),
                                Semantics(
                                  button: true,
                                  label: isPlaying ? l.playerPause : l.playerPlay,
                                  child: GestureDetector(
                                    key: const Key('player-play-toggle'),
                                    onTap: _togglePlay,
                                    child: Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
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
                                ),
                                const SizedBox(width: 18),
                                IconButton(
                                  onPressed: () => _seekRelative(10000),
                                  icon: const Icon(Icons.forward_10_rounded, size: 30, color: Colors.white),
                                  tooltip: l.playerForward10,
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  key: const Key('player-sleep-button'),
                                  onPressed: _openSleepTimerSheet,
                                  icon: Icon(
                                    _sleepPreset != 0 ? Icons.bedtime_rounded : Icons.bedtime_outlined,
                                    size: 24,
                                    color: _sleepPreset != 0 ? VelaColors.accent2 : Colors.white,
                                  ),
                                  tooltip: l.playerSleepTimer,
                                ),
                                IconButton(
                                  key: const Key('player-more-button'),
                                  onPressed: _openMoreSheet,
                                  icon: const Icon(Icons.more_horiz_rounded, size: 28, color: Colors.white),
                                  tooltip: l.playerMoreOptions,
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

  static final _timeStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: VelaColors.textDim);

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

/// Diagnostics sheet: what Vela tried for the current title, with a copy
/// button so the details can be shared when reporting a playback problem.
class _StreamDetailsSheet extends StatefulWidget {
  const _StreamDetailsSheet({required this.text});

  final String text;

  @override
  State<_StreamDetailsSheet> createState() => _StreamDetailsSheetState();
}

class _StreamDetailsSheetState extends State<_StreamDetailsSheet> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    return Container(
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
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
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 21, color: VelaColors.accent),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l.playerStreamDetails, style: velaH2(context))),
                ],
              ),
              const SizedBox(height: 6),
              Text(l.playerStreamDetailsHint, style: velaMutedStyle),
              const SizedBox(height: 12),
              Flexible(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: VelaColors.tint(0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: VelaColors.border),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      widget.text,
                      key: const Key('stream-details-text'),
                      style: TextStyle(fontSize: 12, height: 1.45, color: VelaColors.text),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              PrimaryButton(
                key: const Key('stream-details-copy'),
                label: _copied ? l.playerStreamDetailsCopied : l.playerStreamDetailsCopy,
                icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
                height: 46,
                onTap: _copy,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InitResult {
  final StreamCandidate candidate;
  final VelaVideoController controller;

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
    final l = AppL10n.of(context);
    final state = context.watch<AppState>();
    final delayMs = state.settings.subtitleDelayMs;
    return Container(
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 18),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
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
                    Text(l.playerSubtitles, style: velaH2(context)),
                    const Spacer(),
                    Text(l.playerFromYourAddons, style: TextStyle(fontSize: 12, color: VelaColors.faint)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.playerSubtitleDelayValue(formatSubtitleDelay(delayMs)),
                            key: const Key('player-subtitle-delay-value'),
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: VelaColors.text),
                          ),
                          const SizedBox(height: 2),
                          Text(l.playerSubtitleDelayHint, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                        ],
                      ),
                    ),
                    GlassIconButton(
                      key: const Key('subtitle-delay-minus'),
                      icon: Icons.remove_rounded,
                      tooltip: l.playerSubtitleDelayLess,
                      size: 36,
                      iconSize: 18,
                      onDark: false,
                      onTap: delayMs <= -kSubtitleDelayMaxMs ? null : () => state.setSubtitleDelayMs(delayMs - kSubtitleDelayStepMs),
                    ),
                    const SizedBox(width: 6),
                    GlassIconButton(
                      key: const Key('subtitle-delay-plus'),
                      icon: Icons.add_rounded,
                      tooltip: l.playerSubtitleDelayMore,
                      size: 36,
                      iconSize: 18,
                      onDark: false,
                      onTap: delayMs >= kSubtitleDelayMaxMs ? null : () => state.setSubtitleDelayMs(delayMs + kSubtitleDelayStepMs),
                    ),
                    const SizedBox(width: 6),
                    GlassIconButton(
                      key: const Key('subtitle-delay-reset'),
                      icon: Icons.restart_alt_rounded,
                      tooltip: l.playerSubtitleDelayReset,
                      size: 36,
                      iconSize: 18,
                      onDark: false,
                      onTap: delayMs == 0 ? null : () => state.setSubtitleDelayMs(0),
                    ),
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
                          title: l.commonOff,
                          subtitle: null,
                          selected: activeLang == null,
                          onTap: () => onSelect(null),
                        ),
                        if (tracks.isEmpty)
                          Padding(
                            padding: EdgeInsets.fromLTRB(10, 16, 10, 10),
                            child: Text(
                              l.playerNoSubtitleTracks,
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
                      if (subtitle != null) Text(subtitle, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                    ],
                  ),
                ),
                if (selected) Icon(Icons.check_rounded, size: 18, color: VelaColors.accent2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


class _PlayerSheetOption<T> {
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final bool selected;
  final Key? key;

  const _PlayerSheetOption({required this.value, required this.label, this.subtitle, this.icon, this.selected = false, this.key});
}

class _MorePlaybackSheet extends StatelessWidget {
  const _MorePlaybackSheet({
    required this.sourceSummary,
    required this.audioSummary,
    required this.sizeSummary,
    required this.showPip,
    required this.externalEnabled,
  });

  final String? sourceSummary;
  final String? audioSummary;
  final String? sizeSummary;
  final bool showPip;
  final bool externalEnabled;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    return Container(
      key: const Key('more-playback-sheet'),
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 18),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFF3A3B46), borderRadius: BorderRadius.circular(4))),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.playerPlaybackOptions, style: velaH2(context)),
                    const SizedBox(height: 4),
                    Text(l.playerMoreWays, style: TextStyle(fontSize: 12, height: 1.4, color: VelaColors.muted)),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MoreRow(
                        key: const Key('more-sources-row'),
                        icon: Icons.swap_horiz_rounded,
                        title: l.playerChangeSource,
                        subtitle: sourceSummary ?? l.playerSourcesSheetTitle,
                        onTap: () => Navigator.of(context).pop('sources'),
                      ),
                      _MoreRow(
                        key: const Key('more-audio-row'),
                        icon: Icons.audiotrack_rounded,
                        title: l.playerAudioTrack,
                        subtitle: audioSummary ?? l.playerChooseAudioLanguage,
                        onTap: () => Navigator.of(context).pop('audio'),
                      ),
                      _MoreRow(
                        key: const Key('more-size-row'),
                        icon: _videoFitIcon(kVideoFitDefault),
                        title: l.playerVideoSize,
                        subtitle: sizeSummary ?? l.playerVideoSizeSubtitle,
                        onTap: () => Navigator.of(context).pop('size'),
                      ),
                      if (showPip)
                        _MoreRow(
                          key: const Key('more-pip-row'),
                          icon: Icons.picture_in_picture_alt_rounded,
                          title: l.playerPip,
                          subtitle: l.playerPipSubtitle,
                          onTap: () => Navigator.of(context).pop('pip'),
                        ),
                      _MoreRow(
                        key: const Key('more-external-row'),
                        icon: Icons.open_in_new_rounded,
                        title: l.playerPlayInAnotherApp,
                        subtitle: externalEnabled ? l.playerHandToExternal : l.playerOnlyNetworkStreams,
                        onTap: externalEnabled ? () => Navigator.of(context).pop('external') : null,
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                child: Text(
                  l.playerKeyboardHint,
                  key: const Key('more-keyboard-hint'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: VelaColors.faint),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({super.key, required this.icon, required this.title, required this.subtitle, this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: VelaColors.accent.withValues(alpha: 0.14)),
                    child: Icon(icon, size: 19, color: VelaColors.accent2),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 1),
                        Text(subtitle, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                      ],
                    ),
                  ),
                  if (enabled) Icon(Icons.chevron_right_rounded, size: 20, color: VelaColors.faint),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AudioTracksSheet extends StatefulWidget {
  const _AudioTracksSheet({
    required this.controller,
    required this.sources,
    required this.currentKey,
    required this.preferredLanguage,
  });

  final VelaVideoController controller;
  final List<StreamCandidate> sources;
  final String? currentKey;
  final String preferredLanguage;

  @override
  State<_AudioTracksSheet> createState() => _AudioTracksSheetState();
}

class _AudioTracksSheetState extends State<_AudioTracksSheet> {
  bool _loading = true;
  String? _error;
  List<VideoAudioTrack> _tracks = const [];
  String? _selectedId;
  String? _selectingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (!widget.controller.isAudioTrackSupportAvailable()) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _tracks = const [];
          _error = 'unsupported';
        });
        return;
      }
      final tracks = await widget.controller.getAudioTracks();
      if (!mounted) return;
      setState(() {
        _tracks = tracks;
        _loading = false;
        String? selected;
        for (final t in tracks) {
          if (t.isSelected) {
            selected = t.id;
            break;
          }
        }
        // Keep a local selection if the platform hasn't refreshed yet.
        if (_selectedId == null || !tracks.any((t) => t.id == _selectedId)) {
          _selectedId = selected ?? (tracks.isNotEmpty ? tracks.first.id : null);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'read';
      });
    }
  }

  Future<void> _select(VideoAudioTrack track, int index) async {
    if (_selectingId != null) return;
    final label = audioTrackLabel(language: track.language, label: track.label, index: index);
    setState(() => _selectingId = track.id);
    try {
      await widget.controller.selectAudioTrack(track.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _selectingId = null);
      showVelaSnack(context, AppL10n.of(context).playerAudioSwitchFailed);
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop('track:$label');
  }

  /// Languages available to pick: from the current source's tracks, the
  /// preferred language, and the language hints of the other sources.
  List<String> _languageOptions() {
    final out = <String>{};
    for (final t in _tracks) {
      final code = canonicalAudioLanguage(t.language);
      if (code.isNotEmpty) out.add(code);
      final labelCode = canonicalAudioLanguage(t.label);
      if (labelCode.isNotEmpty) out.add(labelCode);
    }
    if (widget.preferredLanguage != 'any') out.add(widget.preferredLanguage);
    for (final c in widget.sources) {
      out.addAll(candidateLanguageHints(c));
    }
    final ordered = kAudioLanguageIds.where(out.contains).toList();
    return ordered;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final languages = _languageOptions();
    final otherSources = <(int, StreamCandidate)>[
      for (var i = 0; i < widget.sources.length; i++)
        if ('${widget.sources[i].addonName}|${widget.sources[i].localPath ?? widget.sources[i].url}' != widget.currentKey) (i, widget.sources[i]),
    ];
    return Container(
      key: const Key('audio-tracks-sheet'),
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 18),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFF3A3B46), borderRadius: BorderRadius.circular(4))),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.playerAudioTrack, style: velaH2(context)),
                    const SizedBox(height: 4),
                    Text(l.playerAudioSheetSubtitle, style: TextStyle(fontSize: 12, height: 1.4, color: VelaColors.muted)),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else ...[
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _error == 'unsupported' ? l.playerAudioUnsupported : l.playerAudioReadFailed,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 13, color: VelaColors.muted, height: 1.4),
                                ),
                                const SizedBox(height: 10),
                                GhostButton(label: l.homeTryAgain, icon: Icons.refresh_rounded, height: 42, onTap: _load),
                              ],
                            ),
                          )
                        else if (_tracks.isEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                            child: Text(l.playerNoAudioTracks, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: VelaColors.muted)),
                          )
                        else
                          for (var i = 0; i < _tracks.length; i++) _buildTrack(i),
                        if (languages.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 2),
                            child: Text(l.playerAudioLanguagesTitle, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                            child: Text(l.playerAudioLanguagesHint, style: TextStyle(fontSize: 11.5, height: 1.4, color: VelaColors.muted)),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final code in languages)
                                  _languageChip(l, code),
                              ],
                            ),
                          ),
                        ],
                        if (otherSources.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                            child: Text(l.playerOtherSourcesTitle, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          ),
                          for (final (index, source) in otherSources) _buildOtherSource(l, index, source),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _languageChip(AppL10n l, String code) {
    final selected = widget.preferredLanguage == code;
    final label = kAudioLanguageNativeNames[code] ?? code.toUpperCase();
    return Material(
      color: selected ? VelaColors.accent.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(100),
        side: BorderSide(color: selected ? VelaColors.accent : Colors.white.withValues(alpha: 0.1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('audio-language-pick-$code'),
        onTap: () => Navigator.of(context).pop('lang:$code'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: selected ? VelaColors.accentText : VelaColors.textDim)),
        ),
      ),
    );
  }

  Widget _buildOtherSource(AppL10n l, int index, StreamCandidate source) {
    final langLabel = candidateLanguageLabel(source, multiLabel: l.playerLanguageMulti);
    final quality = source.qualityTag;
    final bits = <String>[
      if (quality != null && quality.isNotEmpty) quality,
      ?langLabel,
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.white.withValues(alpha: 0.035),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('audio-source-$index'),
          onTap: () => Navigator.of(context).pop('source:$index'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(Icons.swap_horiz_rounded, size: 19, color: VelaColors.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(source.addonName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      if (bits.isNotEmpty)
                        Text(bits.join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 20, color: VelaColors.faint),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrack(int index) {
    final track = _tracks[index];
    final selected = track.id == _selectedId;
    final label = audioTrackLabel(language: track.language, label: track.label, index: index);
    final details = audioTrackDetails(
      codec: track.codec,
      channelCount: track.channelCount,
      sampleRate: track.sampleRate,
      bitrate: track.bitrate,
    );
    final busy = _selectingId == track.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected ? VelaColors.accent.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.035),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? VelaColors.accent.withValues(alpha: 0.5) : Colors.white.withValues(alpha: 0.06)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('audio-track-$index'),
          onTap: _selectingId != null ? null : () => _select(track, index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(Icons.audiotrack_rounded, size: 19, color: selected ? VelaColors.accent2 : VelaColors.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: TextStyle(fontSize: 14.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w600)),
                      if (details != null) Text(details, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                    ],
                  ),
                ),
                if (busy)
                  const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                else if (selected)
                  Icon(Icons.check_circle_rounded, size: 22, color: VelaColors.accent)
                else
                  Icon(Icons.circle_outlined, size: 22, color: VelaColors.faint),
              ],
            ),
          ),
        ),
      ),
    );
  }

}

class _PlayerOptionsSheet<T> extends StatelessWidget {
  const _PlayerOptionsSheet({required this.title, required this.subtitle, required this.options});

  final String title;
  final String subtitle;
  final List<_PlayerSheetOption<T>> options;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 18),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(color: const Color(0xFF3A3B46), borderRadius: BorderRadius.circular(4)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: velaH2(context)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: TextStyle(fontSize: 12, height: 1.4, color: VelaColors.muted)),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final o in options)
                        Padding(
                          key: o.key,
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Material(
                            color: o.selected ? VelaColors.accent.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.035),
                            borderRadius: BorderRadius.circular(14),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => Navigator.of(context).pop(o.value),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                child: Row(
                                  children: [
                                    if (o.icon != null) ...[
                                      Icon(o.icon, size: 20, color: o.selected ? VelaColors.accent2 : VelaColors.muted),
                                      const SizedBox(width: 12),
                                    ],
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(o.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                          if (o.subtitle != null)
                                            Text(o.subtitle!, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                                        ],
                                      ),
                                    ),
                                    if (o.selected) Icon(Icons.check_rounded, size: 18, color: VelaColors.accent2),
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
          ),
        ),
      ),
    );
  }
}

class _PlayerPill extends StatelessWidget {
  const _PlayerPill({super.key, required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: VelaColors.accentText),
            const SizedBox(width: 4),
          ],
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: VelaColors.text)),
        ],
      ),
    );
  }
}


class _PlayerActionPill extends StatelessWidget {
  const _PlayerActionPill({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xF21B1D27),
      shape: StadiumBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.16))),
      clipBehavior: Clip.antiAlias,
      elevation: 4,
      shadowColor: Colors.black,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: VelaColors.accent2),
              const SizedBox(width: 7),
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: VelaColors.text)),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroSheet extends StatelessWidget {
  const _IntroSheet({required this.marker, required this.pendingStartMs, required this.positionMs});

  final IntroMarker? marker;
  final int? pendingStartMs;
  final int positionMs;

  static String _fmt(int ms) {
    final totalSeconds = (ms / 1000).floor().clamp(0, 359999);
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final saved = marker;
    final pending = pendingStartMs;
    final canSetEnd = pending != null && positionMs > pending + 250;
    return Container(
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 18),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.72),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(color: const Color(0xFF3A3B46), borderRadius: BorderRadius.circular(4)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                  child: Text(AppL10n.of(context).playerIntroMarkers, style: velaH2(context)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                  child: Text(
                    AppL10n.of(context).playerIntroSheetBody,
                    style: TextStyle(fontSize: 12, height: 1.4, color: VelaColors.muted),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: VelaColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        saved == null || !saved.isValid
                            ? AppL10n.of(context).playerIntroNoSaved
                            : AppL10n.of(context).playerIntroSavedRange(_fmt(saved.startMs), _fmt(saved.endMs)),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      if (pending != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(AppL10n.of(context).playerIntroPending(_fmt(pending)), style: TextStyle(fontSize: 11.5, color: VelaColors.muted)),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(AppL10n.of(context).playerCurrentPosition(_fmt(positionMs)), style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _IntroAction(
                  key: const Key('intro-set-start'),
                  icon: Icons.flag_outlined,
                  title: AppL10n.of(context).playerSetIntroStart,
                  subtitle: AppL10n.of(context).playerMarksStart(_fmt(positionMs)),
                  onTap: () => Navigator.of(context).pop('start'),
                ),
                _IntroAction(
                  key: const Key('intro-set-end'),
                  icon: Icons.flag_rounded,
                  title: AppL10n.of(context).playerSetIntroEnd,
                  subtitle: pending == null
                      ? AppL10n.of(context).playerSetStartFirst
                      : (canSetEnd
                          ? AppL10n.of(context).playerSavesRange(_fmt(pending), _fmt(positionMs))
                          : AppL10n.of(context).playerMovePastStart),
                  enabled: canSetEnd,
                  onTap: () => Navigator.of(context).pop('end'),
                ),
                if (saved != null || pending != null)
                  _IntroAction(
                    key: const Key('intro-clear'),
                    icon: Icons.delete_outline_rounded,
                    title: AppL10n.of(context).playerClearIntro,
                    subtitle: AppL10n.of(context).playerClearIntroSubtitle,
                    destructive: true,
                    onTap: () => Navigator.of(context).pop('clear'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IntroAction extends StatelessWidget {
  const _IntroAction({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool enabled;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = !enabled ? VelaColors.faint : (destructive ? const Color(0xFFFF8A8A) : VelaColors.text);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color)),
                      const SizedBox(height: 1),
                      Text(subtitle, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


class _LiveGuideSheet extends StatefulWidget {
  const _LiveGuideSheet({required this.entries, required this.currentIndex, required this.epg});

  final List<({int queueIndex, IptvChannel channel})> entries;
  final int currentIndex;
  final EpgData epg;

  @override
  State<_LiveGuideSheet> createState() => _LiveGuideSheetState();
}

class _LiveGuideSheetState extends State<_LiveGuideSheet> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<({int queueIndex, IptvChannel channel})> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.entries;
    final number = int.tryParse(q);
    return [
      for (final e in widget.entries)
        if ((number != null && '${e.queueIndex + 1}'.startsWith(q)) || e.channel.name.toLowerCase().contains(q)) e,
    ];
  }

  void _submitQuery() {
    final q = _query.trim();
    if (q.isEmpty) return;
    final number = int.tryParse(q);
    if (number != null) {
      for (final e in widget.entries) {
        if (e.queueIndex + 1 == number) {
          Navigator.of(context).pop(e.queueIndex);
          return;
        }
      }
    }
    final list = _filtered;
    if (list.length == 1) Navigator.of(context).pop(list.single.queueIndex);
  }

  String _nowNext(IptvChannel c) {
    final programmes = widget.epg.forChannel(tvgId: c.tvgId, channelId: c.id, name: c.name);
    final now = DateTime.now().toUtc();
    EpgProgramme? current;
    EpgProgramme? upcoming;
    for (final p in programmes) {
      if (p.isNowAt(now)) current = p;
      if (p.start.isAfter(now) && (upcoming == null || p.start.isBefore(upcoming.start))) upcoming = p;
    }
    final l = AppL10n.of(context);
    if (current == null) return upcoming == null ? l.liveNoGuideData : l.liveNext(upcoming.title);
    return upcoming != null ? l.playerNowNextBoth(current.title, upcoming.title) : l.liveNow(current.title);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final filtered = _filtered;
    return Container(
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFF3A3B46), borderRadius: BorderRadius.circular(4))),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(l.playerChannelGuide, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
                    ),
                    Text(l.playerGuideChannels(widget.entries.length), style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  key: const Key('live-guide-search'),
                  controller: _search,
                  textInputAction: TextInputAction.go,
                  onChanged: (v) => setState(() => _query = v),
                  onSubmitted: (_) => _submitQuery(),
                  style: TextStyle(fontSize: 14, color: VelaColors.text),
                  decoration: InputDecoration(
                    hintText: l.playerGuideSearchHint,
                    prefixIcon: Icon(Icons.dialpad_rounded, size: 19, color: VelaColors.faint),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l.commonClear,
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: Icon(Icons.close_rounded, size: 18, color: VelaColors.muted),
                          ),
                  ),
                ),
              ),
              Flexible(
                child: filtered.isEmpty
                    ? Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(l.playerGuideNoMatch, style: TextStyle(fontSize: 13, color: VelaColors.muted)),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final e = filtered[index];
                          final active = e.queueIndex == widget.currentIndex;
                          return Material(
                            color: active ? VelaColors.accent.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.04),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(color: active ? VelaColors.accent.withValues(alpha: 0.55) : Colors.white.withValues(alpha: 0.06)),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              key: ValueKey('live-guide-entry-${e.queueIndex}'),
                              onTap: () => Navigator.of(context).pop(e.queueIndex),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: active ? VelaColors.accent : Colors.white.withValues(alpha: 0.07),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        '${e.queueIndex + 1}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: active ? const Color(0xFF1B0A04) : VelaColors.textDim,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(e.channel.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 2),
                                          Text(_nowNext(e.channel), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: VelaColors.faint)),
                                        ],
                                      ),
                                    ),
                                    if (active)
                                      Icon(Icons.volume_up_rounded, size: 18, color: VelaColors.accent2)
                                    else
                                      const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF5E5B67)),
                                  ],
                                ),
                              ),
                            ),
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
}

/// Bottom sheet listing every source for the current stream, ordered by
/// quality, with provider info, language hints and a provider filter.
class _SourcesSheet extends StatefulWidget {
  const _SourcesSheet({required this.candidates, required this.current, required this.preferredLanguage});

  final List<StreamCandidate> candidates;
  final StreamCandidate? current;
  final String preferredLanguage;

  @override
  State<_SourcesSheet> createState() => _SourcesSheetState();
}

class _SourcesSheetState extends State<_SourcesSheet> {
  String? _provider; // null = all providers

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final providers = <String>[];
    for (final c in widget.candidates) {
      if (!providers.contains(c.addonName)) providers.add(c.addonName);
    }
    final visible = widget.candidates.where((c) => _provider == null || c.addonName == _provider).toList();
    final currentKey = widget.current == null ? null : '${widget.current!.addonName}|${widget.current!.localPath ?? widget.current!.url}';
    return Container(
      key: const Key('player-sources-sheet'),
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 18),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFF3A3B46), borderRadius: BorderRadius.circular(4))),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.playerSourcesSheetTitle, style: velaH2(context)),
                    const SizedBox(height: 4),
                    Text(l.playerSourcesSheetSubtitle, style: TextStyle(fontSize: 12, height: 1.4, color: VelaColors.muted)),
                  ],
                ),
              ),
              if (providers.length > 1)
                SizedBox(
                  height: 46,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                    children: [
                      _providerChip(l, null, l.playerAllProviders),
                      for (final p in providers) Padding(padding: const EdgeInsets.only(left: 8), child: _providerChip(l, p, p)),
                    ],
                  ),
                ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < visible.length; i++) _row(context, l, visible[i], i, currentKey),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _providerChip(AppL10n l, String? provider, String label) {
    final selected = _provider == provider;
    return Material(
      color: selected ? VelaColors.accent.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(100),
        side: BorderSide(color: selected ? VelaColors.accent : Colors.white.withValues(alpha: 0.1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('source-provider-${provider ?? 'all'}'),
        onTap: () => setState(() => _provider = provider),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: selected ? VelaColors.accentText : VelaColors.textDim)),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, AppL10n l, StreamCandidate c, int index, String? currentKey) {
    final key = '${c.addonName}|${c.localPath ?? c.url}';
    final isCurrent = key == currentKey;
    final playable = c.playable;
    final langLabel = candidateLanguageLabel(c, multiLabel: l.playerLanguageMulti);
    final size = formatStreamSize(c.videoSize);
    final quality = c.qualityTag;
    final tier = c.sourceTier;
    final bits = <String>[
      if (quality != null && quality.isNotEmpty) quality,
      if (tier != null && tier.isNotEmpty && tier != 'Unknown') tier,
      ?size,
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Opacity(
        opacity: playable ? 1 : 0.5,
        child: Material(
          color: isCurrent ? VelaColors.accent.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.04),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: isCurrent ? VelaColors.accent.withValues(alpha: 0.55) : Colors.white.withValues(alpha: 0.06)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('source-row-$index'),
            onTap: playable ? () => Navigator.of(context).pop(c) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              child: Row(
                children: [
                  Icon(playable ? Icons.play_circle_outline_rounded : Icons.block_rounded, size: 22, color: isCurrent ? VelaColors.accent2 : VelaColors.muted),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.addonName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13.5, fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          playable ? (bits.isEmpty ? c.title : bits.join(' · ')) : (c.unsupportedReason ?? bits.join(' · ')),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: VelaColors.faint),
                        ),
                      ],
                    ),
                  ),
                  if (langLabel != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(100)),
                      child: Text(langLabel, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: VelaColors.textDim)),
                    ),
                  ],
                  if (isCurrent) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.check_circle_rounded, size: 20, color: VelaColors.accent),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// MX-style HUD shown briefly at the screen edge while dragging to change
/// brightness (left) or volume (right).
class _EdgeHud extends StatelessWidget {
  const _EdgeHud({super.key, required this.icon, required this.value});

  final IconData icon;
  final double value;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: Colors.white),
            const SizedBox(height: 8),
            SizedBox(
              width: 6,
              height: 110,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Container(
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.24), borderRadius: BorderRadius.circular(6)),
                  ),
                  Container(
                    height: 110 * v,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text('${(v * 100).round()}%', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

/// Human label for a video size mode (see `kVideoFitIds`).
String videoFitLabel(AppL10n l, String id) => switch (id) {
      kVideoFitFill => l.playerSizeFill,
      kVideoFitStretch => l.playerSizeStretch,
      kVideoFit16x9 => l.playerSize16x9,
      kVideoFit4x3 => l.playerSize4x3,
      kVideoFitOriginal => l.playerSizeOriginal,
      _ => l.playerSizeFit,
    };

/// One-line explanation shown under a video size option.
String videoFitDescription(AppL10n l, String id) => switch (id) {
      kVideoFitFill => l.playerSizeFillDesc,
      kVideoFitStretch => l.playerSizeStretchDesc,
      kVideoFit16x9 => l.playerSize16x9Desc,
      kVideoFit4x3 => l.playerSize4x3Desc,
      kVideoFitOriginal => l.playerSizeOriginalDesc,
      _ => l.playerSizeFitDesc,
    };

IconData _videoFitIcon(String id) => switch (id) {
      kVideoFitFill => Icons.crop_free_rounded,
      kVideoFitStretch => Icons.open_in_full_rounded,
      kVideoFit16x9 => Icons.crop_16_9_rounded,
      kVideoFit4x3 => Icons.crop_landscape_rounded,
      kVideoFitOriginal => Icons.photo_size_select_actual_rounded,
      _ => Icons.fit_screen_rounded,
    };
