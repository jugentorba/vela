import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Number of PBKDF2-HMAC-SHA256 iterations for NEW profile PIN hashes.
/// Raised from 10,000 to 50,000 in M14; legacy PINs keep their stored
/// per-profile iteration count so older hashes still verify.
const int kProfilePinIterations = 50000;

/// Iteration count used by PINs created before per-profile counts were stored.
const int kLegacyProfilePinIterations = 10000;

final RegExp _pinPattern = RegExp(r'^\d{4}$');

/// A profile PIN is exactly four digits.
bool isValidProfilePin(String pin) => _pinPattern.hasMatch(pin);

/// Random 128-bit salt (base64url, unpadded).
String generateProfilePinSalt() {
  final rnd = Random.secure();
  final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
  return base64UrlEncode(bytes).replaceAll('=', '');
}

/// PBKDF2-HMAC-SHA256 hash of a 4-digit PIN and per-profile salt.
/// Returns base64url text; never store the PIN itself.
Future<String> hashProfilePin(String pin, String salt, {int iterations = kProfilePinIterations}) async {
  final pbkdf2 = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: iterations, bits: 256);
  final derived = await pbkdf2.deriveKey(
    secretKey: SecretKey(utf8.encode(pin)),
    nonce: utf8.encode('vela-profile-pin-v1|$salt'),
  );
  return base64UrlEncode(await derived.extractBytes()).replaceAll('=', '');
}

/// Constant-time comparison of the freshly derived hash with the stored hash.
Future<bool> verifyProfilePin(
  String pin, {
  required String salt,
  required String hash,
  int iterations = kProfilePinIterations,
}) async {
  if (salt.isEmpty || hash.isEmpty || !isValidProfilePin(pin)) return false;
  final computed = await hashProfilePin(pin, salt, iterations: iterations);
  if (computed.length != hash.length) return false;
  var diff = 0;
  for (var i = 0; i < computed.length; i++) {
    diff |= computed.codeUnitAt(i) ^ hash.codeUnitAt(i);
  }
  return diff == 0;
}
