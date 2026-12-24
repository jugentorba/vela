import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vela/core/audio_tracks.dart';
import 'package:vela/core/external_player.dart';
import 'package:vela/core/pip.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('audio track labels', () {
    test('maps ISO 639-1/2 language codes, strips region/script suffixes', () {
      expect(audioLanguageName('eng'), 'English');
      expect(audioLanguageName('en'), 'English');
      expect(audioLanguageName('en-US'), 'English');
      expect(audioLanguageName('spa'), 'Spanish');
      expect(audioLanguageName('es'), 'Spanish');
      expect(audioLanguageName('ES_es'), 'Spanish');
      expect(audioLanguageName('fra'), 'French');
      expect(audioLanguageName('fre'), 'French');
      expect(audioLanguageName('deu'), 'German');
      expect(audioLanguageName('ger'), 'German');
      expect(audioLanguageName('jpn'), 'Japanese');
      expect(audioLanguageName('zh-Hant'), 'Chinese');
      expect(audioLanguageName('por'), 'Portuguese');
      expect(audioLanguageName(null), isNull);
      expect(audioLanguageName(''), isNull);
      expect(audioLanguageName('und'), isNull);
      expect(audioLanguageName('zxx'), isNull);
      expect(audioLanguageName('mul'), isNull);
      expect(audioLanguageName('xyz'), isNull);
    });

    test('labels prefer the mapped language, then platform label, then code, then Track N', () {
      expect(audioTrackLabel(language: 'eng', label: 'Main Mix', index: 0), 'English');
      expect(audioTrackLabel(language: 'spa', label: null, index: 1), 'Spanish');
      expect(audioTrackLabel(language: null, label: 'Director’s Commentary', index: 2), 'Director’s Commentary');
      expect(audioTrackLabel(language: 'und', label: 'Stereo', index: 0), 'Stereo');
      expect(audioTrackLabel(language: 'und', label: null, index: 0), 'Track 1');
      expect(audioTrackLabel(language: 'xyz', label: '', index: 4), 'XYZ');
      expect(audioTrackLabel(language: null, label: '   ', index: 1), 'Track 2');
    });

    test('details line formats codec, channels, bitrate and sample rate', () {
      expect(audioTrackDetails(codec: 'aac', channelCount: 2, bitrate: 128000), 'AAC · Stereo · 128 kbps');
      expect(audioTrackDetails(codec: 'ac3', channelCount: 1, sampleRate: 48000), 'AC3 · Mono · 48.0 kHz');
      expect(audioTrackDetails(codec: 'eac3', channelCount: 6, bitrate: 384000), 'EAC3 · 6 channels · 384 kbps');
      expect(audioTrackDetails(), isNull);
      expect(audioTrackDetails(codec: '  '), isNull);
      expect(audioTrackDetails(sampleRate: 44100), '44.1 kHz');
    });
  });

  group('external player handoff eligibility', () {
    test('only absolute http(s) URLs are handed off', () {
      expect(canHandOffToExternalPlayer('http://10.0.2.2:8899/media/a.mp4'), isTrue);
      expect(canHandOffToExternalPlayer('https://cdn.example/stream.m3u8?token=abc'), isTrue);
      expect(canHandOffToExternalPlayer(''), isFalse);
      expect(canHandOffToExternalPlayer(null), isFalse);
      expect(canHandOffToExternalPlayer('file:///storage/emulated/0/movie.mp4'), isFalse);
      expect(canHandOffToExternalPlayer('/data/user/0/app/local_media/a.mp4'), isFalse);
      expect(canHandOffToExternalPlayer('ftp://example.com/a.mp4'), isFalse);
      expect(canHandOffToExternalPlayer('magnet:?xt=urn:btih:abc'), isFalse);
      expect(canHandOffToExternalPlayer('https://'), isFalse);
      expect(canHandOffToExternalPlayer('not a url'), isFalse);
    });
  });

  group('Android Picture-in-Picture bridge', () {
    const channel = MethodChannel(VelaPip.channelName);
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'isSupported':
            return true;
          case 'enter':
            return true;
          case 'isInPip':
            return true;
          default:
            return null;
        }
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    });

    test('init, playback state, enter and native pipChanged are bridged', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final pip = VelaPip(channel: channel);
      addTearDown(pip.dispose);
      expect(await pip.init(), isTrue);
      expect(pip.isSupported, isTrue);
      await pip.updatePlaybackState(active: true, width: 1920, height: 1080);
      expect(await pip.enter(), isTrue);
      expect(await pip.isInPip(), isTrue);
      expect(calls.map((c) => c.method).toList(), ['isSupported', 'setPlaybackState', 'enter', 'isInPip']);
      final args = calls[1].arguments as Map;
      expect(args['active'], isTrue);
      expect(args['autoPip'], isTrue);
      expect(args['width'], 1920);
      expect(args['height'], 1080);

      // Native -> Dart: entering/leaving PiP updates the notifier.
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      await messenger.handlePlatformMessage(
        VelaPip.channelName,
        const StandardMethodCodec().encodeMethodCall(const MethodCall('pipChanged', true)),
        (_) {},
      );
      expect(pip.inPip.value, isTrue);
      await messenger.handlePlatformMessage(
        VelaPip.channelName,
        const StandardMethodCodec().encodeMethodCall(const MethodCall('pipChanged', false)),
        (_) {},
      );
      expect(pip.inPip.value, isFalse);
    });

    test('unsupported devices report false and still forward no enter request', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'isSupported') return false;
        if (call.method == 'enter') return false;
        return null;
      });
      final pip = VelaPip(channel: channel);
      addTearDown(pip.dispose);
      expect(await pip.init(), isFalse);
      expect(await pip.enter(), isFalse);
      await pip.updatePlaybackState(active: true);
      // enter()/updatePlaybackState() short-circuit locally once unsupported.
      expect(calls.map((c) => c.method).toList(), ['isSupported']);
    });

    test('non-Android platforms never touch the channel', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final pip = VelaPip(channel: channel);
      addTearDown(pip.dispose);
      expect(await pip.init(), isFalse);
      expect(await pip.enter(), isFalse);
      expect(await pip.isInPip(), isFalse);
      await pip.updatePlaybackState(active: true);
      expect(calls, isEmpty);
    });
  });
}
