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

/// Container extensions that AVPlayer plays natively (plus audio-only files).
/// Everything else is started directly on libmpv on iOS, because AVPlayer
/// cannot open it (MKV, AVI, WebM, FLV, raw MPEG-TS, …) and trying AVPlayer
/// first would only waste several seconds before falling back.
const Set<String> kNativeFriendlyExtensions = {
  'mp4', 'm4v', 'mov', 'm3u8', 'mp3', 'm4a', 'aac', 'wav', 'aiff', 'aif',
};

/// True when [path] (a URL path, file path or bare file name) has an extension
/// that AVPlayer cannot play natively and should therefore open on libmpv
/// directly (iOS only — other platforms ignore this hint).
///
/// Paths without an extension (typical for addon proxy URLs, which usually
/// redirect to HLS/MP4) return false so AVPlayer is still tried first.
bool preferLibmpvForPath(String path) {
  final trimmed = path.trim();
  if (trimmed.isEmpty) return false;
  final clean = trimmed.split('?').first.split('#').first;
  final segments = clean.split('/').where((s) => s.trim().isNotEmpty).toList();
  if (segments.isEmpty) return false;
  final name = segments.last.toLowerCase();
  final dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return false;
  final ext = name.substring(dot + 1);
  if (!RegExp(r'^[a-z0-9]{1,6}$').hasMatch(ext)) return false;
  return !kNativeFriendlyExtensions.contains(ext);
}
