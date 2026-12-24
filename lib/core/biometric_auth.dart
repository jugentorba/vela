import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

/// Result of a biometric authentication attempt.
enum BiometricOutcome { success, failed, cancelled, lockedOut, unavailable, error }

/// Device biometric capability: whether an enrolled biometric is available and
/// a friendly name/icon hint for the UI.
class BiometricAvailability {
  final bool available;

  /// 'Face ID', 'Touch ID', 'Face unlock', 'Fingerprint' or 'Biometrics'.
  final String label;

  /// True when the available biometric is face-based (for choosing an icon).
  final bool face;

  const BiometricAvailability({required this.available, this.label = 'Biometrics', this.face = false});

  static const BiometricAvailability none = BiometricAvailability(available: false);
}

/// Abstraction over device biometrics so unit/integration tests can inject a
/// fake authenticator and the app still uses `local_auth` in production.
abstract class BiometricAuthenticator {
  Future<BiometricAvailability> availability();
  Future<BiometricOutcome> authenticate({required String reason});
}

/// Test seam: tests may set [overrideForTesting] before `app.main()` to avoid
/// depending on real device biometric enrollment. Production uses local_auth.
class BiometricAuth {
  static BiometricAuthenticator? overrideForTesting;
  static BiometricAuthenticator get instance => overrideForTesting ?? LocalAuthBiometricAuthenticator();
}

/// Maps the platform's enrolled biometric types to a label/hint.
BiometricAvailability biometricAvailabilityForTypes(List<BiometricType> types, {TargetPlatform? platform}) {
  if (types.isEmpty) return BiometricAvailability.none;
  final pf = platform ?? defaultTargetPlatform;
  final hasFace = types.contains(BiometricType.face);
  final hasFingerprint = types.contains(BiometricType.fingerprint);
  if (hasFace && !hasFingerprint) {
    return BiometricAvailability(available: true, label: pf == TargetPlatform.iOS ? 'Face ID' : 'Face unlock', face: true);
  }
  if (hasFingerprint && !hasFace) {
    return BiometricAvailability(available: true, label: pf == TargetPlatform.iOS ? 'Touch ID' : 'Fingerprint', face: false);
  }
  return const BiometricAvailability(available: true, label: 'Biometrics', face: false);
}

/// Maps local_auth failure codes to the app's small outcome enum.
BiometricOutcome biometricOutcomeForCode(LocalAuthExceptionCode code) {
  switch (code) {
    case LocalAuthExceptionCode.userCanceled:
    case LocalAuthExceptionCode.systemCanceled:
    case LocalAuthExceptionCode.timeout:
    case LocalAuthExceptionCode.userRequestedFallback:
    case LocalAuthExceptionCode.authInProgress:
      return BiometricOutcome.cancelled;
    case LocalAuthExceptionCode.temporaryLockout:
    case LocalAuthExceptionCode.biometricLockout:
      return BiometricOutcome.lockedOut;
    case LocalAuthExceptionCode.noCredentialsSet:
    case LocalAuthExceptionCode.noBiometricsEnrolled:
    case LocalAuthExceptionCode.noBiometricHardware:
    case LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
    case LocalAuthExceptionCode.uiUnavailable:
      return BiometricOutcome.unavailable;
    default:
      return BiometricOutcome.error;
  }
}

/// Friendly error shown on the PIN gate when biometrics don't succeed. The PIN
/// always remains available as the fallback.
String biometricErrorMessage(BiometricOutcome outcome) {
  switch (outcome) {
    case BiometricOutcome.success:
      return '';
    case BiometricOutcome.cancelled:
      return 'Biometric unlock cancelled. Use your PIN instead.';
    case BiometricOutcome.lockedOut:
      return 'Biometrics are locked. Use your PIN instead.';
    case BiometricOutcome.unavailable:
      return 'Biometrics aren’t available right now. Use your PIN instead.';
    case BiometricOutcome.failed:
      return 'Biometric unlock failed. Use your PIN instead.';
    case BiometricOutcome.error:
      return 'Couldn’t use biometrics. Use your PIN instead.';
  }
}

/// Production authenticator backed by `local_auth` (BiometricPrompt on
/// Android, Face ID / Touch ID on iOS). Always biometric-only — device
/// passcode/pattern fallback is intentionally not accepted here because Vela
/// has its own PIN gate.
class LocalAuthBiometricAuthenticator implements BiometricAuthenticator {
  LocalAuthBiometricAuthenticator({LocalAuthentication? auth}) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<BiometricAvailability> availability() async {
    try {
      if (!await _auth.isDeviceSupported()) return BiometricAvailability.none;
      final enrolled = await _auth.getAvailableBiometrics();
      return biometricAvailabilityForTypes(enrolled);
    } catch (_) {
      return BiometricAvailability.none;
    }
  }

  @override
  Future<BiometricOutcome> authenticate({required String reason}) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      return ok ? BiometricOutcome.success : BiometricOutcome.failed;
    } on LocalAuthException catch (e) {
      return biometricOutcomeForCode(e.code);
    } catch (_) {
      return BiometricOutcome.error;
    }
  }
}
