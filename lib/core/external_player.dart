import 'package:url_launcher/url_launcher.dart';

/// Signature for handing a stream URL to another app (injectable in tests).
typedef ExternalUrlLauncher = Future<bool> Function(Uri uri);

/// Default launcher: opens the URI with the platform's external-app handler.
Future<bool> launchInExternalPlayer(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// Whether [url] can be handed off to an external player. Only absolute
/// http(s) URLs qualify — local files (`file://`, device-local copies) and
/// in-app relative/loader URLs are not handed off.
bool canHandOffToExternalPlayer(String? url) {
  final raw = (url ?? '').trim();
  if (raw.isEmpty) return false;
  final uri = Uri.tryParse(raw);
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) return false;
  return uri.scheme == 'http' || uri.scheme == 'https';
}
