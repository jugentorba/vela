import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:video_player/video_player.dart';

import 'playback_support.dart';

/// Video controller used by the player (M48).
///
/// * **Android / macOS:** drives the platform `video_player` implementation
///   (ExoPlayer / AVPlayer) exactly like before.
/// * **iOS:** tries AVPlayer first (fast start for HLS/MP4) and transparently
///   falls back to **libmpv** (`media_kit`) when AVPlayer cannot initialize
///   the stream, initializes it without any video size (the classic
///   "audio plays, picture stays black" case) or starts playing without video
///   dimensions. libmpv decodes containers/codecs AVPlayer rejects (MKV,
///   additional HEVC/10-bit profiles, …), matching what other players do with
///   the same sources. `preferMpv: true` skips AVPlayer entirely.
///
/// It extends `ValueNotifier<VideoPlayerValue>` and mirrors the
/// `VideoPlayerController` methods used by the player, so the player can keep
/// treating both engines the same way.
class VelaVideoController extends ValueNotifier<VideoPlayerValue> {
  VelaVideoController._(this._preferMpv, this._nativeViewType) : super(const VideoPlayerValue(duration: Duration.zero));

  factory VelaVideoController.networkUrl(
    Uri url, {
    Map<String, String>? httpHeaders,
    VideoFormat? formatHint,
    VideoViewType viewType = VideoViewType.textureView,
    bool preferMpv = false,
  }) {
    final c = VelaVideoController._(preferMpv, viewType);
    c._url = url;
    c._headers = httpHeaders;
    c._formatHint = formatHint;
    return c;
  }

  factory VelaVideoController.file(
    File file, {
    VideoViewType viewType = VideoViewType.textureView,
    bool preferMpv = false,
  }) {
    final c = VelaVideoController._(preferMpv, viewType);
    c._file = file;
    return c;
  }

  final bool _preferMpv;
  final VideoViewType _nativeViewType;
  Uri? _url;
  File? _file;
  Map<String, String>? _headers;
  VideoFormat? _formatHint;

  VideoPlayerController? _native;
  Player? _mpv;
  VideoController? _video;
  final List<StreamSubscription<dynamic>> _subs = [];
  bool _usingMpv = false;
  bool _mpvInitialized = false;
  bool _disposed = false;
  bool _notifierDisposed = false;
  bool _switchingToMpv = false;
  String? _mpvError;
  Duration _mpvPosition = Duration.zero;
  Duration _mpvDuration = Duration.zero;
  int _mpvWidth = 0;
  int _mpvHeight = 0;
  bool _mpvPlaying = false;
  bool _mpvBuffering = false;
  bool _mpvCompleted = false;
  double _volume = 1.0;
  double _speed = 1.0;

  /// Incremented whenever the underlying engine changes (native ↔ mpv) so the
  /// video surface can rebuild.
  final ValueNotifier<int> engineRevision = ValueNotifier<int>(0);

  /// True when playback is currently handled by libmpv.
  bool get isMpv => _usingMpv;

  /// Human-readable engine name for diagnostics.
  String get engineLabel {
    if (_usingMpv) return 'mpv (libmpv)';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'ExoPlayer';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return 'AVPlayer';
      default:
        return 'video_player';
    }
  }

  bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// How long AVPlayer may take to initialize before libmpv takes over on iOS.
  /// Streams AVPlayer cannot open would otherwise waste the player's full 15 s
  /// candidate timeout before falling back; 8 s leaves room for cold starts
  /// (first AVPlayer use after a fresh install / on a busy device).
  static const Duration _nativeInitTimeout = Duration(seconds: 8);

  /// True when the path extension tells us AVPlayer cannot open this file
  /// (MKV, AVI, WebM, FLV, raw MPEG-TS, …), so libmpv is used straight away.
  bool get _isMpvOnlyPath {
    if (_file != null) return preferLibmpvForPath(_file!.path);
    final url = _url;
    if (url == null) return false;
    return preferLibmpvForPath(url.path);
  }

  /// libmpv native libraries are bundled for iOS only. A `platformView`
  /// controller (AVPlayerLayer retry) also stays on the native engine.
  bool get _mpvAllowed => _isIOS && _nativeViewType != VideoViewType.platformView;

  Future<void> initialize() async {
    if (_disposed) throw StateError('VelaVideoController disposed');
    if (_mpvAllowed && (_preferMpv || _isMpvOnlyPath)) {
      await _startMpv();
      return;
    }
    try {
      await _initNative().timeout(_nativeInitTimeout);
      if (_disposed) return;
      final v = _native?.value;
      if (!_mpvAllowed || (v != null && v.size.width > 0 && v.size.height > 0)) return;
      // AVPlayer initialized but reports no video track size (audio-only /
      // black picture). Fall back to libmpv before giving up.
    } on TimeoutException {
      // AVPlayer is taking too long (or hanging on a container it cannot
      // open): hand the stream straight to libmpv instead of waiting 15 s.
      if (!_mpvAllowed) rethrow;
      await _teardownNative();
    } catch (_) {
      if (!_mpvAllowed) rethrow;
    }
    if (_disposed) return;
    await _startMpv();
  }

  Future<void> _initNative() async {
    final VideoPlayerController c;
    if (_file != null) {
      c = VideoPlayerController.file(_file!, viewType: _nativeViewType);
    } else {
      c = VideoPlayerController.networkUrl(
        _url!,
        httpHeaders: _headers ?? const {},
        formatHint: _formatHint,
        viewType: _nativeViewType,
      );
    }
    _native = c;
    c.addListener(_onNativeValue);
    await c.initialize();
    if (_disposed || !identical(_native, c)) {
      // The controller was disposed or handed over to libmpv while AVPlayer
      // was still initializing (native init timeout).
      c.removeListener(_onNativeValue);
      try {
        await c.dispose();
      } catch (_) {}
      return;
    }
    _usingMpv = false;
    value = c.value;
    engineRevision.value++;
  }

  void _onNativeValue() {
    if (_disposed || _usingMpv) return;
    final c = _native;
    if (c == null) return;
    final v = c.value;
    // AVPlayer failed after initialize: hand the stream over to libmpv.
    if (v.hasError && !_switchingToMpv) {
      unawaited(_fallbackToMpvFromNative(position: v.position, autoplay: false));
      return;
    }
    value = v;
    // iOS watchdog: AVPlayer is "playing" (audio) but never reports video size.
    if (_mpvAllowed && !_switchingToMpv && v.isPlaying && v.position > const Duration(milliseconds: 1500) && v.size.width <= 0) {
      unawaited(_fallbackToMpvFromNative(position: v.position, autoplay: true));
    }
  }

  VideoPlayerValue _mpvValue() => VideoPlayerValue(
        duration: _mpvDuration,
        size: Size(_mpvWidth.toDouble(), _mpvHeight.toDouble()),
        position: _mpvPosition,
        isInitialized: _mpvInitialized,
        isPlaying: _mpvPlaying,
        isBuffering: _mpvBuffering,
        isCompleted: _mpvCompleted,
        volume: _volume,
        playbackSpeed: _speed,
        errorDescription: _mpvError,
      );

  void _pushMpvValue() {
    if (_disposed || !_usingMpv) return;
    value = _mpvValue();
  }

  Future<void> _teardownNative() async {
    final old = _native;
    _native = null;
    if (old != null) {
      old.removeListener(_onNativeValue);
      try {
        await old.dispose();
      } catch (_) {}
    }
  }

  Future<void> _teardownMpv() async {
    for (final s in _subs) {
      try {
        await s.cancel();
      } catch (_) {}
    }
    _subs.clear();
    final p = _mpv;
    _mpv = null;
    _video = null;
    _usingMpv = false;
    _mpvInitialized = false;
    try {
      await p?.dispose();
    } catch (_) {}
  }

  Future<void> _fallbackToMpvFromNative({required Duration position, required bool autoplay}) async {
    if (_switchingToMpv || _disposed || !_mpvAllowed) return;
    _switchingToMpv = true;
    try {
      await _startMpv(startAt: position, autoplay: autoplay);
    } catch (_) {
      // If libmpv fails too, the native controller keeps its last state/error.
      await _teardownNative();
    } finally {
      _switchingToMpv = false;
    }
  }

  Future<void> _startMpv({Duration startAt = Duration.zero, bool autoplay = false}) async {
    await _teardownNative();
    await _teardownMpv();
    MediaKit.ensureInitialized();
    final player = Player(configuration: const PlayerConfiguration(title: 'Vela', logLevel: MPVLogLevel.error));
    final video = VideoController(player);
    _mpv = player;
    _video = video;
    _mpvError = null;
    _mpvWidth = 0;
    _mpvHeight = 0;
    _mpvDuration = Duration.zero;
    _mpvPosition = Duration.zero;
    _mpvPlaying = false;
    _mpvBuffering = true;
    _mpvCompleted = false;
    _subs.addAll([
      player.stream.position.listen((p) {
        _mpvPosition = p;
        _pushMpvValue();
      }),
      player.stream.duration.listen((d) {
        _mpvDuration = d;
        _pushMpvValue();
      }),
      player.stream.playing.listen((p) {
        _mpvPlaying = p;
        _pushMpvValue();
      }),
      player.stream.buffering.listen((b) {
        _mpvBuffering = b;
        _pushMpvValue();
      }),
      player.stream.completed.listen((c) {
        _mpvCompleted = c;
        _pushMpvValue();
      }),
      player.stream.width.listen((w) {
        _mpvWidth = w ?? 0;
        _pushMpvValue();
      }),
      player.stream.height.listen((h) {
        _mpvHeight = h ?? 0;
        _pushMpvValue();
      }),
      player.stream.error.listen((e) {
        // Missing audio hardware (e.g. the iOS Simulator or a disconnected
        // Bluetooth output) must not fail video playback.
        final lower = e.toLowerCase();
        if (lower.contains('audio device') || lower.contains('no sound')) return;
        _mpvError = e;
        _pushMpvValue();
      }),
    ]);
    try {
      final media = _file != null
          ? Media(_file!.path)
          : Media(
              _url.toString(),
              httpHeaders: _headers == null || _headers!.isEmpty ? null : _headers,
            );
      // `open(play: false)` can stay pending until playback is requested on
      // some platforms/streams, so don't block on it: wait for the first video
      // dimensions (or an error) from the player streams instead.
      unawaited(player.open(media, play: false).catchError((Object e) {
        _mpvError ??= '$e';
      }));
      final deadline = DateTime.now().add(const Duration(seconds: 9));
      while (!_disposed && DateTime.now().isBefore(deadline)) {
        if (_mpvWidth > 0 && _mpvHeight > 0) break;
        if (_mpvError != null) break;
        await Future<void>.delayed(const Duration(milliseconds: 60));
      }
      if (_disposed) throw StateError('VelaVideoController disposed');
      if (_mpvWidth <= 0 || _mpvHeight <= 0) {
        final reason = _mpvError ?? 'No video track found in this stream.';
        throw Exception('mpv: $reason');
      }
      // Vela draws its own subtitles; never let libmpv render embedded ones.
      unawaited(player.setSubtitleTrack(SubtitleTrack.no()).catchError((_) {}));
      if (_mpvDuration == Duration.zero) _mpvDuration = player.state.duration;
      _mpvInitialized = true;
      _usingMpv = true;
      if (_speed != 1.0) {
        try {
          await player.setRate(_speed);
        } catch (_) {}
      }
      if (_volume != 1.0) {
        try {
          await player.setVolume(_volume * 100.0);
        } catch (_) {}
      }
      if (startAt > Duration.zero) {
        _mpvPosition = startAt;
        try {
          await player.seek(startAt);
        } catch (_) {}
      }
      _mpvCompleted = false;
      engineRevision.value++;
      _pushMpvValue();
      if (autoplay) {
        try {
          await player.play();
        } catch (_) {}
      }
    } catch (e) {
      await _teardownMpv();
      rethrow;
    }
  }

  Future<void> play() async {
    if (_usingMpv) {
      await _mpv?.play();
      return;
    }
    await _native?.play();
  }

  Future<void> pause() async {
    if (_usingMpv) {
      await _mpv?.pause();
      return;
    }
    await _native?.pause();
  }

  Future<void> seekTo(Duration position) async {
    if (_usingMpv) {
      _mpvPosition = position;
      _mpvCompleted = false;
      _pushMpvValue();
      await _mpv?.seek(position);
      return;
    }
    await _native?.seekTo(position);
  }

  Future<void> setVolume(double volume) async {
    _volume = volume;
    if (_usingMpv) {
      await _mpv?.setVolume(volume * 100.0);
      return;
    }
    await _native?.setVolume(volume);
  }

  Future<void> setPlaybackSpeed(double speed) async {
    _speed = speed;
    if (_usingMpv) {
      await _mpv?.setRate(speed);
      return;
    }
    await _native?.setPlaybackSpeed(speed);
  }

  Future<void> setLooping(bool looping) async {
    if (_usingMpv) return;
    await _native?.setLooping(looping);
  }

  /// Audio-track switching is only wired for the native engine; libmpv keeps
  /// its default track, so the player reports it as unsupported.
  bool isAudioTrackSupportAvailable() => !_usingMpv && (_native?.isAudioTrackSupportAvailable() ?? false);

  Future<List<VideoAudioTrack>> getAudioTracks() async {
    if (_usingMpv) return const [];
    return _native?.getAudioTracks() ?? const [];
  }

  Future<void> selectAudioTrack(String trackId) async {
    if (_usingMpv) return;
    await _native?.selectAudioTrack(trackId);
  }

  /// Releases both engines and the notifier. Safe to call more than once.
  Future<void> close() async {
    if (_disposed) return;
    _disposed = true;
    await _teardownNative();
    await _teardownMpv();
    if (!_notifierDisposed) {
      _notifierDisposed = true;
      engineRevision.dispose();
      super.dispose();
    }
  }

  @override
  void dispose() {
    if (_disposed) {
      if (!_notifierDisposed) {
        _notifierDisposed = true;
        engineRevision.dispose();
        super.dispose();
      }
      return;
    }
    _disposed = true;
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
    final native = _native;
    _native = null;
    if (native != null) {
      native.removeListener(_onNativeValue);
      unawaited(native.dispose().catchError((_) {}));
    }
    final p = _mpv;
    _mpv = null;
    _video = null;
    _usingMpv = false;
    if (p != null) unawaited(p.dispose().catchError((_) {}));
    if (!_notifierDisposed) {
      _notifierDisposed = true;
      engineRevision.dispose();
      super.dispose();
    }
  }
}

/// Renders the active engine's video surface: the standard `VideoPlayer`
/// widget for the native engine (so existing widget-tree tests keep finding
/// `VideoPlayer`), or media_kit's `Video` texture when libmpv took over.
class VelaVideoView extends StatelessWidget {
  const VelaVideoView({super.key, required this.controller, this.fit = BoxFit.contain});

  final VelaVideoController controller;

  /// How the mpv surface fits the box the player gives it: `contain` for
  /// Fit/16:9/4:3/100%, `cover` for Fill screen (crop) and `fill` for Stretch.
  /// The native `VideoPlayer` simply fills its box, so this is ignored there.
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: controller.engineRevision,
      builder: (context, _, _) {
        final video = controller._video;
        if (controller._usingMpv && video != null) {
          return Video(
            controller: video,
            controls: NoVideoControls,
            fit: fit,
            fill: const Color(0xFF000000),
            wakelock: false,
          );
        }
        final native = controller._native;
        if (native != null) return VideoPlayer(native);
        return const SizedBox.expand();
      },
    );
  }
}
