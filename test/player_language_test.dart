import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/language_hints.dart';
import 'package:vela/core/stream_ranker.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/l10n/l10n.dart';
import 'package:vela/models/models.dart';
import 'package:vela/screens/settings_screen.dart';
import 'package:vela/state/app_state.dart';
import 'package:vela/theme.dart';

StreamCandidate _c({
  String addon = 'Vela Test',
  String title = 'Clip',
  String? description,
  String? fileName,
  String? qualityTag,
  String? sourceTier = 'Direct',
  int? resolution,
  int? videoSize,
  double score = 100,
  bool playable = true,
  String url = 'http://example.com/v.mp4',
}) =>
    StreamCandidate(
      addonName: addon,
      addonUrl: 'http://addon',
      url: url,
      name: addon,
      title: title,
      description: description,
      fileName: fileName,
      qualityTag: qualityTag,
      sourceTier: sourceTier,
      resolution: resolution,
      videoSize: videoSize,
      score: score,
      playable: playable,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('language hints on sources', () {
    test('detects language and multi-audio hints from title/description/filename', () {
      expect(candidateLanguageHints(_c(title: 'Película 1080p Español Latino')), {'es'});
      expect(candidateLanguageHints(_c(description: 'Audio: English + Spanish')), {'en', 'es'});
      expect(candidateLanguageHints(_c(fileName: 'movie.2024.1080p.spa-eng.mkv')), {'en', 'es'});
      expect(candidateLanguageHints(_c(title: 'Film 720p WEB-DL', description: 'Test pattern · H.264 + AAC')), isEmpty);
      expect(candidateHasMultiAudioHint(_c(title: 'Movie Dual Audio 1080p')), isTrue);
      expect(candidateHasMultiAudioHint(_c(title: 'Movie MULTI 1080p')), isTrue);
      expect(candidateHasMultiAudioHint(_c(title: 'Movie 1080p')), isFalse);
    });

    test('matches the preferred language, multi-audio sources and leaves unknown sources neutral', () {
      final spanish = _c(title: 'Film Castellano 1080p');
      final multi = _c(title: 'Film Dual Audio 1080p');
      final plain = _c(title: 'Film 1080p WEB-DL');
      expect(candidateMatchesAudioLanguage(spanish, 'es'), isTrue);
      expect(candidateMatchesAudioLanguage(spanish, 'en'), isFalse);
      expect(candidateMatchesAudioLanguage(multi, 'es'), isTrue);
      expect(candidateMatchesAudioLanguage(multi, 'ja'), isTrue);
      expect(candidateMatchesAudioLanguage(plain, 'es'), isFalse);
      expect(candidateMatchesAudioLanguage(plain, 'any'), isTrue);
    });

    test('short language chip labels and stream size formatting', () {
      expect(candidateLanguageLabel(_c(title: 'Film Español'), multiLabel: 'Multi'), 'ES');
      expect(candidateLanguageLabel(_c(title: 'Film English + Spanish'), multiLabel: 'Multi'), 'EN · ES');
      expect(candidateLanguageLabel(_c(title: 'Film Dual Audio'), multiLabel: 'Multi'), 'Multi');
      expect(candidateLanguageLabel(_c(title: 'Film 1080p'), multiLabel: 'Multi'), isNull);
      expect(formatStreamSize(null), isNull);
      expect(formatStreamSize(0), isNull);
      expect(formatStreamSize(512), '512 B');
      expect(formatStreamSize(2048), '2 KB');
      expect(formatStreamSize(12 * 1024 * 1024), '12.0 MB');
      expect(formatStreamSize(2 * 1024 * 1024 * 1024), '2.0 GB');
    });
  });

  group('audio language matching', () {
    test('canonical codes understand ISO 639-1/2 codes and language names', () {
      expect(canonicalAudioLanguage('spa'), 'es');
      expect(canonicalAudioLanguage('es-ES'), 'es');
      expect(canonicalAudioLanguage('Spanish'), 'es');
      expect(canonicalAudioLanguage('Español'), 'es');
      expect(canonicalAudioLanguage('eng'), 'en');
      expect(canonicalAudioLanguage('English'), 'en');
      expect(canonicalAudioLanguage('ger'), 'de');
      expect(canonicalAudioLanguage('jpn'), 'ja');
      expect(canonicalAudioLanguage('und'), '');
      expect(canonicalAudioLanguage(null), '');
    });

    test('languageMatchesPreference compares canonical codes and any always matches', () {
      expect(languageMatchesPreference('any', 'eng'), isTrue);
      expect(languageMatchesPreference('es', 'spa'), isTrue);
      expect(languageMatchesPreference('es', 'es-MX'), isTrue);
      expect(languageMatchesPreference('es', 'Spanish'), isTrue);
      expect(languageMatchesPreference('es', 'eng'), isFalse);
      expect(languageMatchesPreference('pt', 'por'), isTrue);
      expect(languageMatchesPreference('pt', 'spa'), isFalse);
      expect(languageMatchesPreference('fr', 'fre'), isTrue);
      expect(languageMatchesPreference('fr', ''), isFalse);
    });

    test('every offered preference has a native display name and any is empty', () {
      expect(kAudioLanguageIds.first, 'any');
      expect(audioLanguageDisplayName('any'), '');
      for (final id in kAudioLanguageIds.where((e) => e != 'any')) {
        expect(kAudioLanguageNativeNames[id], isNotNull, reason: id);
        expect(audioLanguageDisplayName(id), kAudioLanguageNativeNames[id]);
      }
    });
  });

  group('auto-pick ordering & ranking', () {
    final big4k = _c(title: 'Film 2160p', qualityTag: '4K', resolution: 2160, videoSize: 500 * 1024 * 1024, score: 400, url: 'http://x/4k.mp4');
    final hd1080 = _c(title: 'Film 1080p', qualityTag: '1080p', resolution: 1080, videoSize: 100 * 1024 * 1024, score: 300, url: 'http://x/1080.mp4');
    final hd720 = _c(title: 'Film 720p', qualityTag: '720p', resolution: 720, videoSize: 30 * 1024 * 1024, score: 200, url: 'http://x/720.mp4');
    final unknown = _c(title: 'Film WEB', sourceTier: 'Direct', score: 150, url: 'http://x/unknown.mp4');

    test('preferLighter tries the lightest known link first, unknown metadata last, quality order kept for ties', () {
      final ranked = [big4k, hd1080, hd720, unknown];
      final order = StreamRanker.autoPickOrder(ranked, preferLighter: true);
      expect(order.map((c) => c.url).toList(), ['http://x/720.mp4', 'http://x/1080.mp4', 'http://x/4k.mp4', 'http://x/unknown.mp4']);
    });

    test('preferLighter off keeps the quality-ranked order', () {
      final ranked = [big4k, hd1080, hd720, unknown];
      final order = StreamRanker.autoPickOrder(ranked, preferLighter: false);
      expect(order.map((c) => c.url).toList(), ['http://x/4k.mp4', 'http://x/1080.mp4', 'http://x/720.mp4', 'http://x/unknown.mp4']);
    });

    test('sources hinting the preferred audio language are tried before lighter ones', () {
      final spanish720 = _c(title: 'Film 720p Español Latino', qualityTag: '720p', resolution: 720, videoSize: 50 * 1024 * 1024, url: 'http://x/720-es.mp4');
      final order = StreamRanker.autoPickOrder([hd720, spanish720, hd1080], preferLighter: true, preferredAudioLanguage: 'es');
      expect(order.map((c) => c.url).toList(), ['http://x/720-es.mp4', 'http://x/720.mp4', 'http://x/1080.mp4']);
    });

    test('unsupported candidates are never in the auto-pick order', () {
      final torrent = _c(title: 'Torrent', playable: false, url: '', score: 999);
      final order = StreamRanker.autoPickOrder([torrent, hd720, hd1080], preferLighter: true);
      expect(order.every((c) => c.playable), isTrue);
      expect(order.length, 2);
    });

    test('applyPreferences boosts sources matching the preferred audio language, but the quality cap still wins', () {
      final plain1080 = _c(title: 'Film 1080p', qualityTag: '1080p', resolution: 1080, videoSize: 100 * 1024 * 1024, score: 300, url: 'http://x/plain.mp4');
      final spanish1080 = _c(title: 'Film 1080p Español', qualityTag: '1080p', resolution: 1080, videoSize: 100 * 1024 * 1024, score: 300, url: 'http://x/es.mp4');
      final ranked = StreamRanker.applyPreferences(
        [plain1080, spanish1080],
        preferredQuality: 'best',
        allowCam: true,
        preferredAudioLanguage: 'es',
      );
      expect(ranked.first.url, 'http://x/es.mp4');
      expect(ranked.first.score, closeTo(700, 0.001));
      // With the 720p cap, a 1080p Spanish source is still pushed below a 720p one.
      final capped = StreamRanker.applyPreferences(
        [spanish1080, hd720],
        preferredQuality: '720p',
        allowCam: true,
        preferredAudioLanguage: 'es',
      );
      expect(capped.first.url, hd720.url);
      // 'any' adds no bonus.
      final anyPref = StreamRanker.applyPreferences([plain1080], preferredQuality: 'best', allowCam: true);
      expect(anyPref.first.score, 300);
    });
  });

  group('AppSettings audio language & lighter preference', () {
    test('defaults, round-trip, copyWith and validation', () {
      const defaults = AppSettings();
      expect(defaults.audioLanguage, 'any');
      expect(defaults.preferLighterStreams, isTrue);

      final custom = defaults.copyWith(audioLanguage: 'es', preferLighterStreams: false);
      expect(custom.audioLanguage, 'es');
      expect(custom.preferLighterStreams, isFalse);
      final json = custom.toJson();
      expect(json['audioLanguage'], 'es');
      expect(json['preferLighterStreams'], false);
      final restored = AppSettings.fromJson(Map<String, dynamic>.from(jsonDecode(jsonEncode(json)) as Map));
      expect(restored.audioLanguage, 'es');
      expect(restored.preferLighterStreams, isFalse);

      // Legacy JSON without the fields keeps the defaults.
      final legacy = AppSettings.fromJson({'accent': 'ocean'});
      expect(legacy.audioLanguage, 'any');
      expect(legacy.preferLighterStreams, isTrue);
      // Invalid values fall back safely.
      expect(AppSettings.fromJson({'audioLanguage': 'klingon'}).audioLanguage, 'any');
      expect(AppSettings.fromJson({'audioLanguage': 7}).audioLanguage, 'any');
      expect(AppSettings.fromJson({'preferLighterStreams': 'nope'}).preferLighterStreams, isTrue);
      expect(AppSettings.fromJson({'preferLighterStreams': false}).preferLighterStreams, isFalse);
    });

    test('AppState setters persist, validate and restore', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final accounts = AccountStore(prefs, iterations: 25);
      final state = AppState(Storage(prefs), accounts);
      await state.init();
      await state.createAccount(email: 'lang-audio@example.com', name: 'Avery', password: 'password123');
      expect(state.settings.audioLanguage, 'any');
      expect(state.settings.preferLighterStreams, isTrue);

      await state.setAudioLanguage('es');
      expect(state.settings.audioLanguage, 'es');
      expect(Storage(prefs).loadSettings().audioLanguage, 'es');
      expect(jsonDecode(prefs.getString('vela.settings.v1')!)['audioLanguage'], 'es');

      await state.setAudioLanguage('klingon');
      expect(state.settings.audioLanguage, 'any');

      await state.setPreferLighterStreams(false);
      expect(state.settings.preferLighterStreams, isFalse);
      expect(Storage(prefs).loadSettings().preferLighterStreams, isFalse);

      await state.setAudioLanguage('pt');
      final reopened = AppState(Storage(await SharedPreferences.getInstance()), accounts);
      await reopened.init();
      expect(reopened.settings.audioLanguage, 'pt');
      expect(reopened.settings.preferLighterStreams, isFalse);
      reopened.dispose();
      state.dispose();
    });
  });

  testWidgets('audio language sheet picks a preference and the lighter switch toggles in Settings', (tester) async {
    tester.view.physicalSize = const Size(1170, 15600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(Storage(prefs), accounts);
    await state.init();
    await state.createAccount(email: 'sheet-audio@example.com', name: 'Avery', password: 'password123');

    await tester.pumpWidget(ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: velaLocalizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        theme: buildVelaTheme(),
        home: const SettingsScreen(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Idioma de audio preferido'), findsOneWidget);
    expect(find.text('Reproducir primero las fuentes más ligeras'), findsOneWidget);

    // The lighter-streams switch row toggles the setting.
    await tester.tap(find.text('Reproducir primero las fuentes más ligeras'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(state.settings.preferLighterStreams, isFalse);

    // Open the audio language sheet and pick Español.
    await tester.tap(find.byKey(const Key('audio-language-row')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('audio-language-sheet')), findsOneWidget);
    expect(find.text('Cualquier idioma'), findsOneWidget);
    expect(find.text('Español'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('audio-language-option-es')));
    await tester.pumpAndSettle();
    expect(state.settings.audioLanguage, 'es');
    expect(find.byKey(const Key('audio-language-sheet')), findsNothing);

    // Reopen: Español is selected, pick Any again.
    await tester.tap(find.byKey(const Key('audio-language-row')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('audio-language-option-any')));
    await tester.pumpAndSettle();
    expect(state.settings.audioLanguage, 'any');
    state.dispose();
  });
}
