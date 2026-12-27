import 'package:flutter/foundation.dart';

/// True when the current platform has a `video_player` implementation.
///
/// The plugin ships native players for Android, iOS and macOS (plus web).
/// Windows and Linux builds of Vela can sign in, sync, browse sources and
/// manage the library, but the player shows a clear "not available yet"
/// message instead of trying a missing plugin.
bool videoPlaybackAvailable({TargetPlatform? platform, bool isWeb = kIsWeb}) {
  if (isWeb) return true;
  final p = platform ?? defaultTargetPlatform;
  return p == TargetPlatform.android || p == TargetPlatform.iOS || p == TargetPlatform.macOS;
}

/// True when [url] points at an HTTP Live Streaming playlist. Such URLs get an
/// explicit `VideoFormat.hls` hint so AVPlayer/ExoPlayer treat them as HLS even
/// when there is no `.m3u8` file extension or the URL has query parameters.
bool isHlsUrl(String url) {
  final raw = url.trim();
  if (raw.isEmpty) return false;
  final uri = Uri.tryParse(raw);
  final path = (uri?.path ?? raw).toLowerCase();
  return path.endsWith('.m3u8') || path.endsWith('.m3u8/');
}

/// On iOS/macOS (AVFoundation), a stream that initializes but reports no video
/// dimensions (0×0) can mean the texture-based frame pipeline is not delivering
/// video while audio still plays. In that case the player retries the same
/// source once with `VideoViewType.platformView` (a native AVPlayerLayer),
/// which renders video through a different path.
bool needsPlatformViewFallback({
  TargetPlatform? platform,
  required double videoWidth,
  required double videoHeight,
}) {
  final p = platform ?? defaultTargetPlatform;
  if (p != TargetPlatform.iOS && p != TargetPlatform.macOS) return false;
  return videoWidth <= 0 || videoHeight <= 0;
}
