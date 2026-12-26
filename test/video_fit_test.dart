import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/video_fit.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('video fit modes', () {
    test('known ids, default and normalization', () {
      expect(kVideoFitDefault, 'fit');
      expect(kVideoFitIds, ['fit', 'fill', 'stretch', 'ratio16x9', 'ratio4x3', 'original']);
      expect(normalizeVideoFit('fill'), 'fill');
      expect(normalizeVideoFit('ratio16x9'), 'ratio16x9');
      expect(normalizeVideoFit('original'), 'original');
      expect(normalizeVideoFit(null), 'fit');
      expect(normalizeVideoFit(''), 'fit');
      expect(normalizeVideoFit('zoom'), 'fit');
    });

    test('forced ratios only apply to the ratio presets', () {
      expect(videoFitForcedRatio('ratio16x9'), closeTo(16 / 9, 1e-9));
      expect(videoFitForcedRatio('ratio4x3'), closeTo(4 / 3, 1e-9));
      expect(videoFitForcedRatio('fit'), isNull);
      expect(videoFitForcedRatio('fill'), isNull);
      expect(videoFitForcedRatio('stretch'), isNull);
      expect(videoFitForcedRatio('original'), isNull);
    });

    test('100% maps one video pixel to one physical screen pixel', () {
      final logical = videoFitOriginalLogicalSize(1920, 1080, 3.0);
      expect(logical.width, 640);
      expect(logical.height, 360);
      final hdpi = videoFitOriginalLogicalSize(1280, 720, 2.0);
      expect(hdpi.width, 640);
      expect(hdpi.height, 360);
      // Defensive: a non-positive DPR never divides by zero.
      expect(videoFitOriginalLogicalSize(1280, 720, 0).width, 1280);
    });
  });

  group('AppSettings.videoFit', () {
    test('defaults to fit and round-trips through copyWith / JSON', () {
      const defaults = AppSettings();
      expect(defaults.videoFit, 'fit');

      final custom = defaults.copyWith(videoFit: 'fill');
      expect(custom.videoFit, 'fill');
      final json = custom.toJson();
      expect(json['videoFit'], 'fill');

      final restored = AppSettings.fromJson(Map<String, dynamic>.from(jsonDecode(jsonEncode(json)) as Map));
      expect(restored.videoFit, 'fill');

      // Other fields are untouched by copyWith(videoFit: …).
      expect(custom.audioLanguage, defaults.audioLanguage);
      expect(custom.preferLighterStreams, defaults.preferLighterStreams);
    });

    test('legacy JSON without videoFit keeps fit; invalid values fall back', () {
      expect(AppSettings.fromJson({'accent': 'ocean'}).videoFit, 'fit');
      expect(AppSettings.fromJson({'videoFit': 'stretch'}).videoFit, 'stretch');
      expect(AppSettings.fromJson({'videoFit': 'ratio4x3'}).videoFit, 'ratio4x3');
      expect(AppSettings.fromJson({'videoFit': 'original'}).videoFit, 'original');
      expect(AppSettings.fromJson({'videoFit': 'warp'}).videoFit, 'fit');
      expect(AppSettings.fromJson({'videoFit': 42}).videoFit, 'fit');
    });
  });

  group('AppState.setVideoFit', () {
    test('persists per profile, validates and restores after reopening', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final accounts = AccountStore(prefs, iterations: 25);
      final state = AppState(Storage(prefs), accounts);
      await state.init();
      addTearDown(state.dispose);
      await state.createAccount(email: 'video-fit@example.com', name: 'Avery', password: 'password123');
      expect(state.settings.videoFit, 'fit');

      await state.setVideoFit('fill');
      expect(state.settings.videoFit, 'fill');
      expect(Storage(prefs).loadSettings().videoFit, 'fill');
      expect(jsonDecode(prefs.getString('vela.settings.v1')!)['videoFit'], 'fill');

      await state.setVideoFit('ratio16x9');
      expect(state.settings.videoFit, 'ratio16x9');

      // Unknown ids fall back to the default instead of persisting junk.
      await state.setVideoFit('warp');
      expect(state.settings.videoFit, 'fit');

      await state.setVideoFit('original');
      final reopened = AppState(Storage(await SharedPreferences.getInstance()), accounts);
      await reopened.init();
      addTearDown(reopened.dispose);
      expect(reopened.settings.videoFit, 'original');

      // Setting the same value again is a no-op (no extra write).
      final before = prefs.getString('vela.settings.v1');
      await reopened.setVideoFit('original');
      expect(prefs.getString('vela.settings.v1'), before);
    });
  });
}
