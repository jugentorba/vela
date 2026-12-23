import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Number of PBKDF2-HMAC-SHA256 iterations for profile PIN hashes.
/// Prototype value: a 4-digit PIN has a small keyspace by nature, so this is a
/// casual-access / parental lock, not a high-security secret.
const int kProfilePinIterations = 10000;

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
Future<String> hashProfilePin(String pin, String salt) async {
  final pbkdf2 = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: kProfilePinIterations, bits: 256);
  final derived = await pbkdf2.deriveKey(
    secretKey: SecretKey(utf8.encode(pin)),
    nonce: utf8.encode('vela-profile-pin-v1|$salt'),
  );
  return base64UrlEncode(await derived.extractBytes()).replaceAll('=', '');
}

/// Constant-time comparison of the freshly derived hash with the stored hash.
Future<bool> verifyProfilePin(String pin, {required String salt, required String hash}) async {
  if (salt.isEmpty || hash.isEmpty || !isValidProfilePin(pin)) return false;
  final computed = await hashProfilePin(pin, salt);
  if (computed.length != hash.length) return false;
  var diff = 0;
  for (var i = 0; i < computed.length; i++) {
    diff |= computed.codeUnitAt(i) ^ hash.codeUnitAt(i);
  }
  return diff == 0;
}
