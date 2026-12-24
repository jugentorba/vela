import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/biometric_auth.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';

class _FakeLocalAuth extends LocalAuthentication {
  _FakeLocalAuth({this.supported = true, this.enrolled = const [], this.result = true, this.error});

  final bool supported;
  final List<BiometricType> enrolled;
  final bool result;
  final Object? error;
  int authCalls = 0;
  String? lastReason;
  bool? lastBiometricOnly;
  bool? lastPersist;

  @override
  Future<bool> isDeviceSupported() async => supported;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => enrolled;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<AuthMessages> authMessages = const <AuthMessages>[],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    authCalls++;
    lastReason = localizedReason;
    lastBiometricOnly = biometricOnly;
    lastPersist = persistAcrossBackgrounding;
    if (error != null) throw error!;
    return result;
  }
}

class _FakeBiometric implements BiometricAuthenticator {
  _FakeBiometric({this.avail = const BiometricAvailability(available: true, label: 'Fingerprint')});

  BiometricAvailability avail;
  BiometricOutcome outcome = BiometricOutcome.success;
  int authCalls = 0;
  int availabilityCalls = 0;
  final List<String> reasons = [];

  @override
  Future<BiometricAvailability> availability() async {
    availabilityCalls++;
    return avail;
  }

  @override
  Future<BiometricOutcome> authenticate({required String reason}) async {
    authCalls++;
    reasons.add(reason);
    return outcome;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    BiometricAuth.overrideForTesting = null;
  });

  group('biometric helpers', () {
    test('availability labels depend on enrolled types and platform', () {
      expect(biometricAvailabilityForTypes(const [], platform: TargetPlatform.android).available, isFalse);
      final faceIos = biometricAvailabilityForTypes(const [BiometricType.face], platform: TargetPlatform.iOS);
      expect(faceIos.available, isTrue);
      expect(faceIos.label, 'Face ID');
      expect(faceIos.face, isTrue);
      final faceAndroid = biometricAvailabilityForTypes(const [BiometricType.face], platform: TargetPlatform.android);
      expect(faceAndroid.label, 'Face unlock');
      expect(faceAndroid.face, isTrue);
      final fingerIos = biometricAvailabilityForTypes(const [BiometricType.fingerprint], platform: TargetPlatform.iOS);
      expect(fingerIos.label, 'Touch ID');
      expect(fingerIos.face, isFalse);
      final fingerAndroid = biometricAvailabilityForTypes(const [BiometricType.fingerprint], platform: TargetPlatform.android);
      expect(fingerAndroid.label, 'Fingerprint');
      final both = biometricAvailabilityForTypes(const [BiometricType.face, BiometricType.fingerprint], platform: TargetPlatform.iOS);
      expect(both.label, 'Biometrics');
      expect(both.available, isTrue);
      final weakOnly = biometricAvailabilityForTypes(const [BiometricType.strong, BiometricType.weak], platform: TargetPlatform.android);
      expect(weakOnly.label, 'Biometrics');
    });

    test('local_auth exception codes map to outcomes', () {
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.userCanceled), BiometricOutcome.cancelled);
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.systemCanceled), BiometricOutcome.cancelled);
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.timeout), BiometricOutcome.cancelled);
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.userRequestedFallback), BiometricOutcome.cancelled);
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.authInProgress), BiometricOutcome.cancelled);
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.temporaryLockout), BiometricOutcome.lockedOut);
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.biometricLockout), BiometricOutcome.lockedOut);
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.noBiometricsEnrolled), BiometricOutcome.unavailable);
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.noBiometricHardware), BiometricOutcome.unavailable);
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.noCredentialsSet), BiometricOutcome.unavailable);
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.uiUnavailable), BiometricOutcome.unavailable);
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.deviceError), BiometricOutcome.error);
      expect(biometricOutcomeForCode(LocalAuthExceptionCode.unknownError), BiometricOutcome.error);
    });

    test('error messages are actionable and keep the PIN as fallback', () {
      expect(biometricErrorMessage(BiometricOutcome.success), isEmpty);
      for (final outcome in [BiometricOutcome.failed, BiometricOutcome.cancelled, BiometricOutcome.lockedOut, BiometricOutcome.unavailable, BiometricOutcome.error]) {
        final msg = biometricErrorMessage(outcome);
        expect(msg, isNotEmpty);
        expect(msg.toLowerCase(), contains('pin'));
      }
      expect(biometricErrorMessage(BiometricOutcome.cancelled), contains('cancelled'));
      expect(biometricErrorMessage(BiometricOutcome.lockedOut), contains('locked'));
    });
  });

  group('LocalAuthBiometricAuthenticator', () {
    test('reports unavailable without support or enrollment, and labels enrolled biometrics', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect((await LocalAuthBiometricAuthenticator(auth: _FakeLocalAuth(supported: false)).availability()).available, isFalse);
      expect((await LocalAuthBiometricAuthenticator(auth: _FakeLocalAuth(enrolled: const [])).availability()).available, isFalse);

      final fp = await LocalAuthBiometricAuthenticator(auth: _FakeLocalAuth(enrolled: const [BiometricType.fingerprint])).availability();
      expect(fp.available, isTrue);
      expect(fp.label, 'Fingerprint');
      expect(fp.face, isFalse);

      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final face = await LocalAuthBiometricAuthenticator(auth: _FakeLocalAuth(enrolled: const [BiometricType.face])).availability();
      expect(face.available, isTrue);
      expect(face.label, 'Face ID');
      expect(face.face, isTrue);
    });

    test('authenticate requests biometric-only auth and maps results and local_auth exceptions', () async {
      final ok = _FakeLocalAuth();
      final outcome = await LocalAuthBiometricAuthenticator(auth: ok).authenticate(reason: 'Unlock Main in Vela');
      expect(outcome, BiometricOutcome.success);
      expect(ok.authCalls, 1);
      expect(ok.lastReason, 'Unlock Main in Vela');
      expect(ok.lastBiometricOnly, isTrue);
      expect(ok.lastPersist, isTrue);

      expect(await LocalAuthBiometricAuthenticator(auth: _FakeLocalAuth(result: false)).authenticate(reason: 'r'), BiometricOutcome.failed);
      expect(
        await LocalAuthBiometricAuthenticator(auth: _FakeLocalAuth(error: const LocalAuthException(code: LocalAuthExceptionCode.userCanceled))).authenticate(reason: 'r'),
        BiometricOutcome.cancelled,
      );
      expect(
        await LocalAuthBiometricAuthenticator(auth: _FakeLocalAuth(error: const LocalAuthException(code: LocalAuthExceptionCode.biometricLockout))).authenticate(reason: 'r'),
        BiometricOutcome.lockedOut,
      );
      expect(
        await LocalAuthBiometricAuthenticator(auth: _FakeLocalAuth(error: const LocalAuthException(code: LocalAuthExceptionCode.noBiometricsEnrolled))).authenticate(reason: 'r'),
        BiometricOutcome.unavailable,
      );
      expect(
        await LocalAuthBiometricAuthenticator(auth: _FakeLocalAuth(error: const LocalAuthException(code: LocalAuthExceptionCode.deviceError))).authenticate(reason: 'r'),
        BiometricOutcome.error,
      );
      expect(
        await LocalAuthBiometricAuthenticator(auth: _FakeLocalAuth(error: PlatformException(code: 'oops'))).authenticate(reason: 'r'),
        BiometricOutcome.error,
      );
    });

    test('BiometricAuth.instance uses the test override when set', () async {
      final fake = _FakeBiometric();
      BiometricAuth.overrideForTesting = fake;
      expect(await BiometricAuth.instance.availability(), same(fake.avail));
      expect(BiometricAuth.instance, same(fake));
    });
  });

  group('AppState biometric unlock', () {
    test('setting is off by default, persists, and unlock needs an enrolled biometric', () async {
      expect(const AppSettings().biometricUnlock, isFalse);
      expect(const AppSettings(biometricUnlock: true).toJson()['biometricUnlock'], isTrue);
      expect(AppSettings.fromJson({'biometricUnlock': true}).biometricUnlock, isTrue);
      expect(AppSettings.fromJson(const {'relockOnBackground': false}).biometricUnlock, isFalse);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fake = _FakeBiometric(avail: BiometricAvailability.none);
      final state = AppState(Storage(prefs), AccountStore(prefs, iterations: 25), biometricAuthenticator: fake);
      await state.init();
      await state.createAccount(email: 'bio@example.com', name: 'Avery', password: 'password123');
      addTearDown(state.dispose);

      await state.refreshBiometricAvailability(force: true);
      expect(state.biometricAvailability.available, isFalse);
      expect(state.canUseBiometrics, isFalse);

      await state.setBiometricUnlock(true);
      expect(state.settings.biometricUnlock, isTrue);
      expect(state.canUseBiometrics, isFalse); // no enrolled biometric yet
      await Future<void>.delayed(Duration.zero);
      expect(state.canUseBiometrics, isFalse);

      fake.avail = const BiometricAvailability(available: true, label: 'Fingerprint');
      await state.refreshBiometricAvailability(force: true);
      expect(state.canUseBiometrics, isTrue);
      expect(Storage(prefs).loadSettings().biometricUnlock, isTrue);

      await state.setBiometricUnlock(false);
      expect(state.canUseBiometrics, isFalse);
      expect(await state.unlockActiveProfileWithBiometrics(), BiometricOutcome.unavailable);
      expect(fake.authCalls, 0);
    });

    test('unlocks the active PIN gate with biometrics; failure/cancel keep it locked; success clears cooldown', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fake = _FakeBiometric();
      final state = AppState(Storage(prefs), AccountStore(prefs, iterations: 25), biometricAuthenticator: fake);
      await state.init();
      await state.createAccount(email: 'bio@example.com', name: 'Avery', password: 'password123');
      addTearDown(state.dispose);
      expect(await state.setProfilePin(Profile.defaultId, '1357'), isTrue);

      await state.setBiometricUnlock(true);
      await state.refreshBiometricAvailability(force: true);
      expect(state.canUseBiometrics, isTrue);

      // Leaving the app re-locks the PIN-protected profile.
      state.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(state.isActiveProfileLocked, isTrue);
      expect(state.canBiometricUnlockActiveProfile, isTrue);

      fake.outcome = BiometricOutcome.failed;
      expect(await state.unlockActiveProfileWithBiometrics(), BiometricOutcome.failed);
      expect(state.isActiveProfileLocked, isTrue);
      expect(fake.reasons.last, contains('Main'));

      fake.outcome = BiometricOutcome.cancelled;
      expect(await state.unlockActiveProfileWithBiometrics(), BiometricOutcome.cancelled);
      expect(state.isActiveProfileLocked, isTrue);

      // Trigger the wrong-PIN cooldown; a successful biometric unlock clears it.
      for (var i = 0; i < 5; i++) {
        expect(await state.unlockProfile('0000'), isFalse);
      }
      expect(state.pinCooldownRemaining(Profile.defaultId), greaterThan(0));

      fake.outcome = BiometricOutcome.success;
      expect(await state.unlockActiveProfileWithBiometrics(), BiometricOutcome.success);
      expect(state.isActiveProfileLocked, isFalse);
      expect(state.pinCooldownRemaining(Profile.defaultId), 0);
      expect(fake.authCalls, 3);
    });

    test('switches to a locked profile with biometrics; failures, disabled setting and missing enrollment do not call it', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fake = _FakeBiometric();
      final state = AppState(Storage(prefs), AccountStore(prefs, iterations: 25), biometricAuthenticator: fake);
      await state.init();
      await state.createAccount(email: 'bio@example.com', name: 'Avery', password: 'password123');
      addTearDown(state.dispose);
      await state.setProfilePin(Profile.defaultId, '1357');
      await state.setBiometricUnlock(true);
      await state.refreshBiometricAvailability(force: true);

      // Add a second profile (adding switches to it), then return to Main and
      // lock the new profile from Main (owner).
      final kids = await state.addProfile('Kids');
      expect(kids, isNotNull);
      expect(state.activeProfile.id, kids!.id);
      expect(await state.switchProfile(Profile.defaultId, pin: '1357'), isTrue);
      expect(await state.setProfilePin(kids.id, '2468'), isTrue);
      expect(state.activeProfile.id, Profile.defaultId);
      expect(state.canUseBiometrics, isTrue);

      fake.outcome = BiometricOutcome.failed;
      expect(await state.switchProfileWithBiometrics(kids.id), BiometricOutcome.failed);
      expect(state.activeProfile.id, Profile.defaultId);
      expect(fake.reasons.last, contains('Kids'));

      fake.outcome = BiometricOutcome.success;
      expect(await state.switchProfileWithBiometrics(kids.id), BiometricOutcome.success);
      expect(state.activeProfile.id, kids.id);
      expect(state.isActiveProfileLocked, isFalse);

      // Kids has its own (default off) biometric setting; switch back to Main.
      expect(state.canUseBiometrics, isFalse);
      expect(await state.switchProfileWithBiometrics(Profile.defaultId), BiometricOutcome.unavailable);
      expect(await state.switchProfile(Profile.defaultId, pin: '1357'), isTrue);
      expect(state.canUseBiometrics, isTrue);

      // Turning the setting off blocks biometric switching without prompting.
      final callsBefore = fake.authCalls;
      await state.setBiometricUnlock(false);
      expect(await state.switchProfileWithBiometrics(kids.id), BiometricOutcome.unavailable);
      expect(fake.authCalls, callsBefore);

      // No enrolled biometric → unavailable.
      await state.setBiometricUnlock(true);
      fake.avail = BiometricAvailability.none;
      await state.refreshBiometricAvailability(force: true);
      expect(await state.switchProfileWithBiometrics(kids.id), BiometricOutcome.unavailable);
      expect(fake.authCalls, callsBefore);
    });
  });
}
