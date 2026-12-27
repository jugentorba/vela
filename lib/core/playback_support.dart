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
