/// Offline download policy (M46).
///
/// Vela only downloads **direct video files** the user owns or is authorized
/// to save — a plain HTTP(S) URL whose path ends in a video file extension.
/// HLS/DASH playlists, segmented streams, addon stream endpoints and web pages
/// are never downloaded or recorded; they are played online only.
const List<String> kDownloadableVideoExtensions = [
  'mp4',
  'm4v',
  'mov',
  'webm',
  'mkv',
  'ts',
  'avi',
  'mpg',
  'mpeg',
  '3gp',
  'flv',
  'wmv',
];

/// True when [url] is an http(s) URL that points directly at a single video
/// file (recognised by its file extension). Playlists and stream manifests
/// (`.m3u8`, `.m3u`, `.mpd`, `.ism`, …) have no video extension and are
/// therefore rejected.
bool isDownloadableVideoUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) return false;
  final segments = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
  if (segments.isEmpty) return false;
  final name = segments.last.toLowerCase();
  final dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return false;
  return kDownloadableVideoExtensions.contains(name.substring(dot + 1));
}

/// File name suggested by a direct video URL (the URL-decoded last path
/// segment), e.g. `https://host/media/My%20Clip.mp4?token=1` → `My Clip.mp4`.
String downloadFileNameFromUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) return '';
  final segments = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
  if (segments.isEmpty) return '';
  return segments.last.trim();
}
