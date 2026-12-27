import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/subtitles.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/local_media_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/screens/local_media_screen.dart';
import 'package:vela/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('subtitle delay helpers (M45)', () {
    test('formatSubtitleDelay renders signed seconds', () {
      expect(formatSubtitleDelay(0), '0.0 s');
      expect(formatSubtitleDelay(500), '+0.5 s');
      expect(formatSubtitleDelay(1500), '+1.5 s');
      expect(formatSubtitleDelay(-500), '-0.5 s');
      expect(formatSubtitleDelay(-10000), '-10.0 s');
      expect(formatSubtitleDelay(10000), '+10.0 s');
    });

    test('normalizeSubtitleDelayMs clamps to ±10 s and snaps to 500 ms steps', () {
      expect(normalizeSubtitleDelayMs(0), 0);
      expect(normalizeSubtitleDelayMs(240), 0);
      expect(normalizeSubtitleDelayMs(260), 500);
      expect(normalizeSubtitleDelayMs(740), 500);
      expect(normalizeSubtitleDelayMs(760), 1000);
      expect(normalizeSubtitleDelayMs(-300), -500);
      expect(normalizeSubtitleDelayMs(99999), kSubtitleDelayMaxMs);
      expect(normalizeSubtitleDelayMs(-99999), -kSubtitleDelayMaxMs);
    });

    test('activeCueAtWithDelay shifts cue timing (positive = later, negative = earlier)', () {
      final cues = parseSubtitleCues(
        '1\n00:00:01,000 --> 00:00:02,000\nHello\n\n2\n00:00:03,000 --> 00:00:04,000\nWorld\n',
      );
      // As authored.
      expect(activeCueAtWithDelay(cues, 1200, 0)?.text, 'Hello');
      expect(activeCueAtWithDelay(cues, 2500, 0), isNull);
      // +500 ms: the first cue appears at 1.5 s and ends at 2.5 s.
      expect(activeCueAtWithDelay(cues, 1200, 500), isNull);
      expect(activeCueAtWithDelay(cues, 1600, 500)?.text, 'Hello');
      expect(activeCueAtWithDelay(cues, 2400, 500)?.text, 'Hello');
      expect(activeCueAtWithDelay(cues, 2600, 500), isNull);
      // -1000 ms: the first cue appears at 0 s and ends at 1 s.
      expect(activeCueAtWithDelay(cues, 200, -1000)?.text, 'Hello');
      expect(activeCueAtWithDelay(cues, 1200, -1000), isNull);
      // Negative delay shifts the second cue earlier too (2.0 s – 3.0 s).
      expect(activeCueAtWithDelay(cues, 2200, -1000)?.text, 'World');
      expect(activeCueAtWithDelay(cues, 3200, -1000), isNull);
      // Positive delay shifts it later (3.5 s – 4.5 s).
      expect(activeCueAtWithDelay(cues, 3700, 500)?.text, 'World');
      expect(activeCueAtWithDelay(cues, 3400, 500), isNull);
    });

    test('AppSettings subtitleDelayMs defaults to 0, round-trips and sanitizes', () {
      const def = AppSettings();
      expect(def.subtitleDelayMs, 0);
      final set = def.copyWith(subtitleDelayMs: 1500);
      expect(set.subtitleDelayMs, 1500);
      final json = set.toJson();
      expect(json['subtitleDelayMs'], 1500);
      expect(AppSettings.fromJson(json).subtitleDelayMs, 1500);
      expect(AppSettings.fromJson({'subtitleDelayMs': -750}).subtitleDelayMs, -1000);
      expect(AppSettings.fromJson({'subtitleDelayMs': -710}).subtitleDelayMs, -500);
      expect(AppSettings.fromJson({'subtitleDelayMs': 999999}).subtitleDelayMs, kSubtitleDelayMaxMs);
      expect(AppSettings.fromJson({'subtitleDelayMs': 'oops'}).subtitleDelayMs, 0);
      expect(AppSettings.fromJson({'subtitleDelayMs': 260}).subtitleDelayMs, 500);
      expect(AppSettings.fromJson(const {}).subtitleDelayMs, 0);
    });
  });

  test('AppState.setSubtitleDelayMs clamps, persists per profile and resets', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'delay@example.com', name: 'Owner', password: 'password123');
    final state = AppState(Storage(prefs), accounts, autoSyncAfterSignIn: false);
    await state.init();
    expect(state.settings.subtitleDelayMs, 0);

    await state.setSubtitleDelayMs(700);
    expect(state.settings.subtitleDelayMs, 500);
    await state.setSubtitleDelayMs(99999);
    expect(state.settings.subtitleDelayMs, kSubtitleDelayMaxMs);
    await state.setSubtitleDelayMs(-1234);
    expect(state.settings.subtitleDelayMs, -1000);
    expect(Storage(prefs).loadSettings().subtitleDelayMs, -1000);

    final reopened = AppState(Storage(prefs), accounts, autoSyncAfterSignIn: false);
    await reopened.init();
    expect(reopened.settings.subtitleDelayMs, -1000);
    await reopened.setSubtitleDelayMs(0);
    expect(reopened.settings.subtitleDelayMs, 0);

    state.dispose();
    reopened.dispose();
  });

  test('localFileTarget builds a playable target and ordered local queue', () {
    const a = LocalMediaFile(id: 'a', name: 'A.mp4', path: '/x/a.mp4', sizeBytes: 10, addedAt: 1);
    const b = LocalMediaFile(id: 'b', name: 'B.mp4', path: '/x/b.mp4', sizeBytes: 20, addedAt: 2);
    final ta = localFileTarget(a);
    final tb = localFileTarget(b);
    expect(ta.streamId, 'local:a');
    expect(ta.displayTitle, 'A.mp4');
    expect(ta.item.type, 'local');
    expect(ta.item.name, 'A.mp4');
    expect(ta.isLive, isFalse);
    expect(ta.preCandidates!.single.localPath, '/x/a.mp4');
    expect(ta.preCandidates!.single.addonUrl, 'local');
    expect(tb.streamId, 'local:b');
    expect(tb.preCandidates!.single.localPath, '/x/b.mp4');
    expect([ta, tb].map((t) => t.streamId).toList(), ['local:a', 'local:b']);
  });

  test('AppState.search includes device-local video files by name', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    await accounts.createAccount(email: 'search@example.com', name: 'Owner', password: 'password123');
    final tmp = await Directory.systemTemp.createTemp('vela_m45_search_');
    addTearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });
    final source = File('${tmp.path}/My Holiday Clip.mp4');
    await source.writeAsBytes([1, 2, 3, 4]);
    final state = AppState(Storage(prefs), accounts, localMediaStore: LocalMediaStore(Directory('${tmp.path}/support')), autoSyncAfterSignIn: false);
    await state.init();
    addTearDown(state.dispose);

    final saved = await state.importLocalMediaFile(source.path, name: 'My Holiday Clip.mp4');
    expect(saved, isNotNull);
    final results = await state.search('holiday');
    expect(results, hasLength(1));
    expect(results.single.id, 'local:${saved!.id}');
    expect(results.single.type, 'local');
    expect(results.single.name, 'My Holiday Clip.mp4');
    expect(await state.search('HOLIDAY'), hasLength(1)); // case-insensitive
    expect(await state.search('nothing-matches-this'), isEmpty);
    expect(await state.search('   '), isEmpty);
  });
}
