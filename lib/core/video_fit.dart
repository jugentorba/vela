/// How the player sizes the video picture inside the available screen area.
///
/// The ids are persisted in `AppSettings.videoFit` (per profile, synced) and
/// selected from the player's Video size sheet.
library;

import 'dart:ui' show Size;

/// Show the whole picture with the stream's own shape (letterbox / pillarbox).
const String kVideoFitFit = 'fit';

/// Fill the screen with the picture and crop the overflow (center crop).
const String kVideoFitFill = 'fill';

/// Fill the screen and stretch the picture, ignoring its original shape.
const String kVideoFitStretch = 'stretch';

/// Force a 16:9 widescreen picture, fitted inside the screen.
const String kVideoFit16x9 = 'ratio16x9';

/// Force a 4:3 classic-TV picture, fitted inside the screen.
const String kVideoFit4x3 = 'ratio4x3';

/// 100%: one video pixel per physical screen pixel, centered and clipped.
const String kVideoFitOriginal = 'original';

const String kVideoFitDefault = kVideoFitFit;

/// All supported modes, in the order shown in the size picker.
const List<String> kVideoFitIds = [
  kVideoFitFit,
  kVideoFitFill,
  kVideoFitStretch,
  kVideoFit16x9,
  kVideoFit4x3,
  kVideoFitOriginal,
];

/// Returns [id] when it is a known mode, otherwise [kVideoFitDefault].
String normalizeVideoFit(String? id) => kVideoFitIds.contains(id) ? id! : kVideoFitDefault;

/// Display ratio forced by modes that override the stream's own shape; null
/// when the mode keeps the stream's ratio ([kVideoFitFit], [kVideoFitFill]) or
/// stretches to the player's shape ([kVideoFitStretch]) or uses 1:1 pixels
/// ([kVideoFitOriginal]).
double? videoFitForcedRatio(String id) => switch (id) {
      kVideoFit16x9 => 16 / 9,
      kVideoFit4x3 => 4 / 3,
      _ => null,
    };

/// Logical size (Flutter layout pixels) of the picture in the "100%" mode:
/// one video pixel maps to one physical device pixel. [videoWidth] and
/// [videoHeight] are the stream's pixels in display orientation.
Size videoFitOriginalLogicalSize(int videoWidth, int videoHeight, double devicePixelRatio) {
  final dpr = devicePixelRatio > 0 ? devicePixelRatio : 1.0;
  return Size(videoWidth / dpr, videoHeight / dpr);
}
