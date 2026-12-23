import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/local_media_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('LocalMediaFile round-trips through JSON and StreamCandidate keeps localPath', () {
    const file = LocalMediaFile(id: 'abc', name: 'Clip.mp4', path: '/x/local_media/abc.mp4', sizeBytes: 1234, addedAt: 99);
    final parsed = LocalMediaFile.fromJson(file.toJson());
    expect(parsed.id, 'abc');
    expect(parsed.name, 'Clip.mp4');
    expect(parsed.path, '/x/local_media/abc.mp4');
    expect(parsed.sizeBytes, 1234);
    expect(parsed.addedAt, 99);
    const candidate = StreamCandidate(addonName: 'Local files', addonUrl: 'local', url: '', score: 1, localPath: '/x/a.mp4');
    expect(candidate.localPath, '/x/a.mp4');
    expect(candidate.copyWith(score: 2).localPath, '/x/a.mp4');
  });

  test('LocalMediaStore copies stream/file into local_media and deletes it', () async {
    final tmp = await Directory.systemTemp.createTemp('vela_local_media_test_');
    addTearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });
    final store = LocalMediaStore(tmp);
    final source = File('${tmp.path}/my clip.MP4');
    await source.writeAsBytes(List<int>.generate(4096, (i) => i % 251));
    final saved = await store.importFile(source.path);
    expect(saved.name, 'my clip.MP4');
    expect(saved.sizeBytes, 4096);
    expect(saved.path, contains('local_media'));
    expect(saved.path, endsWith('.mp4'));
    expect(saved.path, isNot(source.path));
    expect(await File(saved.path).readAsBytes(), await source.readAsBytes());

    final streamed = await store.importFromStream(Stream.fromIterable([
      [1, 2, 3],
      [4, 5],
    ]), displayName: 'stream.webm');
    expect(streamed.sizeBytes, 5);
    expect(streamed.path, endsWith('.webm'));
    expect(await File(streamed.path).readAsBytes(), [1, 2, 3, 4, 5]);

    await store.deleteFile(saved);
    expect(await File(saved.path).exists(), isFalse);
    await expectLater(store.importFile('${tmp.path}/missing.mp4'), throwsA(isA<FileSystemException>()));
  });

  test('AppState imports, persists, restores and removes local media (not synced)', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'media@example.com', name: 'Owner', password: 'password123');
    final tmp = await Directory.systemTemp.createTemp('vela_local_app_test_');
    addTearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });
    final source = File('${tmp.path}/clip.mp4');
    await source.writeAsBytes([1, 2, 3, 4]);
    final base = Directory('${tmp.path}/support');
    final store = LocalMediaStore(base);
    final state = AppState(Storage(prefs), accounts, localMediaStore: store);
    await state.init();
    expect(state.localMedia, isEmpty);

    final saved = await state.importLocalMediaFile(source.path, name: 'Clip.mp4');
    expect(saved, isNotNull);
    expect(state.localMedia.single.name, 'Clip.mp4');
    expect(prefs.getString('vela.local.media.v1'), contains('Clip.mp4'));
    expect(prefs.getString('vela.sync.v1'), isNull);

    final reopened = AppState(Storage(await SharedPreferences.getInstance()), accounts, localMediaStore: store);
    await reopened.init();
    expect(reopened.localMedia.single.id, saved!.id);
    expect(reopened.localMedia.single.path, contains('local_media'));

    await reopened.removeLocalMedia(saved.id);
    expect(reopened.localMedia, isEmpty);
    expect(await File(saved.path).exists(), isFalse);
    expect(prefs.getString('vela.local.media.v1'), '[]');

    final streamed = await reopened.importLocalMediaStream(Stream.fromIterable([
      [9, 8, 7],
    ]), name: 'Streamed.mkv');
    expect(streamed?.sizeBytes, 3);
    expect(reopened.localMedia.single.name, 'Streamed.mkv');

    await Future<void>.delayed(const Duration(milliseconds: 60));
    state.dispose();
    reopened.dispose();
  });
}
