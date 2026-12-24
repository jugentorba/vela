import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android Picture-in-Picture bridge (`MainActivity.kt`).
///
/// While a video is playing, the player reports its state through
/// [updatePlaybackState]; pressing Home / switching apps then lets Android
/// shrink the video into a floating PiP window automatically, and the player's
/// "More" sheet can request PiP directly through [enter]. Native code calls
/// back `pipChanged` so the Flutter UI can hide its controls while in PiP.
///
/// iOS stays with the platform player (no PiP controller is exposed by the
/// `video_player` plugin), so [platformEligible] is Android-only.
class VelaPip {
  VelaPip({MethodChannel? channel}) : _channel = channel ?? const MethodChannel('app.vela.vela/pip');

  static const String channelName = 'app.vela.vela/pip';

  final MethodChannel _channel;

  /// True while the activity is in Picture-in-Picture mode.
  final ValueNotifier<bool> inPip = ValueNotifier<bool>(false);

  bool _supported = false;
  bool _handlerSet = false;
  bool _disposed = false;

  static bool get platformEligible => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get isSupported => _supported;

  /// Asks the native side whether PiP is available on this device (Android 8+
  /// with PiP feature) and starts listening for PiP mode changes.
  Future<bool> init() async {
    if (!platformEligible) {
      _supported = false;
      return false;
    }
    if (!_handlerSet) {
      _channel.setMethodCallHandler(_handleNativeCall);
      _handlerSet = true;
    }
    try {
      _supported = await _channel.invokeMethod<bool>('isSupported') ?? false;
    } catch (_) {
      _supported = false;
    }
    return _supported;
  }

  Future<Object?> _handleNativeCall(MethodCall call) async {
    if (call.method == 'pipChanged') {
      final value = call.arguments == true;
      if (!_disposed) inPip.value = value;
    }
    return null;
  }

  /// Tells native whether a video is actively playing (and its aspect ratio)
  /// so leaving the app can enter PiP automatically.
  Future<void> updatePlaybackState({
    required bool active,
    bool autoPip = true,
    int width = 16,
    int height = 9,
  }) async {
    if (!platformEligible || !_supported || _disposed) return;
    try {
      await _channel.invokeMethod<void>('setPlaybackState', {
        'active': active,
        'autoPip': autoPip,
        'width': width > 0 ? width : 16,
        'height': height > 0 ? height : 9,
      });
    } catch (_) {
      // Bridge failures must never interrupt playback.
    }
  }

  /// Requests Picture-in-Picture mode now. Returns false when unsupported or
  /// when the system refuses the request.
  Future<bool> enter() async {
    if (!platformEligible || !_supported || _disposed) return false;
    try {
      return await _channel.invokeMethod<bool>('enter') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isInPip() async {
    if (!platformEligible || !_supported || _disposed) return false;
    try {
      return await _channel.invokeMethod<bool>('isInPip') ?? false;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_handlerSet && platformEligible) {
      try {
        _channel.setMethodCallHandler(null);
      } catch (_) {}
      _handlerSet = false;
    }
    inPip.dispose();
  }
}
