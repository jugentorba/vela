import 'dart:io';

import '../models/models.dart';

/// Manages the user's own video files copied into the app's private storage.
/// Nothing is uploaded or synced — entries only exist on this device.
class LocalMediaStore {
  LocalMediaStore(this.baseDir);

  final Directory baseDir;

  static const int maxFileBytes = 4 * 1024 * 1024 * 1024; // 4 GB per file

  Directory get _mediaDir => Directory('${baseDir.path}${Platform.pathSeparator}local_media');

  /// Streams [stream] into a new file under `local_media/`.
  Future<LocalMediaFile> importFromStream(Stream<List<int>> stream, {required String displayName}) async {
    await _mediaDir.create(recursive: true);
    final cleanName = displayName.trim().isEmpty ? 'Local video' : displayName.trim();
    final id = '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${DateTime.now().microsecond.toRadixString(36)}';
    final ext = _extension(cleanName);
    final target = File('${_mediaDir.path}${Platform.pathSeparator}$id$ext');
    final sink = target.openWrite();
    var written = 0;
    try {
      await for (final chunk in stream) {
        written += chunk.length;
        if (written > maxFileBytes) {
          throw const FileSystemException('That file is too large (max 4 GB).');
        }
        sink.add(chunk);
      }
      await sink.flush();
    } catch (_) {
      await sink.close().catchError((_) {});
      if (await target.exists()) {
        try {
          await target.delete();
        } catch (_) {}
      }
      rethrow;
    }
    await sink.close();
    return LocalMediaFile(
      id: id,
      name: cleanName,
      path: target.path,
      sizeBytes: written,
      addedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Copies a file already on disk (used by tests and file-path imports).
  Future<LocalMediaFile> importFile(String sourcePath, {String? displayName}) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw FileSystemException('That file no longer exists.', sourcePath);
    }
    final name = displayName ?? sourcePath.split(Platform.pathSeparator).last;
    return importFromStream(source.openRead(), displayName: name);
  }

  Future<void> deleteFile(LocalMediaFile file) async {
    final f = File(file.path);
    if (await f.exists()) {
      try {
        await f.delete();
      } catch (_) {}
    }
  }

  static String _extension(String name) {
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) return '';
    final ext = name.substring(dot).toLowerCase();
    return RegExp(r'^\.[a-z0-9]{1,6}$').hasMatch(ext) ? ext : '';
  }
}
