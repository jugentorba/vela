import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';

class SyncCryptoException implements Exception {
  final String message;
  const SyncCryptoException(this.message);
  @override
  String toString() => message;
}

class SyncKeys {
  /// Opaque identifier derived from the account email only (not reversible).
  final String accountId;

  /// 256-bit AES key derived from email + passphrase. Never sent to the server.
  final Uint8List keyBytes;

  /// Knowledge proof sent to the server in `X-Vela-Auth`; derived from the key.
  final String authToken;

  /// KDF version used to derive these keys (1 = legacy 60k, 2 = 210k).
  final int kdfVersion;
  final int iterations;

  const SyncKeys({
    required this.accountId,
    required this.keyBytes,
    required this.authToken,
    this.kdfVersion = kSyncKdfVersion,
    this.iterations = kSyncKdfIterationsV2,
  });
}

/// PBKDF2-HMAC-SHA256 iteration counts for the sync key derivation.
///
/// - v1 (pre-M27 builds): 60,000 iterations, salt `vela-sync-salt-v1|email`.
/// - v2 (M27+): 210,000 iterations (3.5×), salt `vela-sync-salt-v2|email`.
///
/// Cloud copies created with v1 are migrated transparently the next time sync
/// is enabled with the passphrase: the payload is decrypted with the legacy
/// key, re-encrypted with the v2 key and the server auth hash is rotated.
const int kSyncKdfIterationsLegacy = 60000;
const int kSyncKdfIterationsV2 = 210000;
const int kSyncKdfVersion = 2;

/// Current default iteration count (v2). Kept under the old name for callers.
const int kSyncKdfIterations = kSyncKdfIterationsV2;

/// Derives the sync account id, AES key and auth token from the account email
/// and the user's sync passphrase using the current (v2) KDF. Everything is
/// deterministic across devices, so the same email + passphrase on another
/// device yields the same keys.
Future<SyncKeys> deriveSyncKeys({required String email, required String passphrase}) =>
    deriveSyncKeysForVersion(email: email, passphrase: passphrase, version: kSyncKdfVersion);

/// Derives keys with the legacy v1 KDF (60,000 iterations). Only used to read
/// and migrate cloud copies created by pre-M27 builds.
Future<SyncKeys> deriveLegacySyncKeys({required String email, required String passphrase}) =>
    deriveSyncKeysForVersion(email: email, passphrase: passphrase, version: 1);

Future<SyncKeys> deriveSyncKeysForVersion({
  required String email,
  required String passphrase,
  required int version,
}) async {
  final normalized = email.trim().toLowerCase();
  if (normalized.isEmpty) {
    throw const SyncCryptoException('Sign in to your Vela account first.');
  }
  if (passphrase.length < 8) {
    throw const SyncCryptoException('Use at least 8 characters for your sync passphrase.');
  }
  final legacy = version <= 1;
  final iterations = legacy ? kSyncKdfIterationsLegacy : kSyncKdfIterationsV2;
  final salt = legacy ? 'vela-sync-salt-v1|$normalized' : 'vela-sync-salt-v2|$normalized';

  final pbkdf2 = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: iterations, bits: 256);
  final derived = await pbkdf2.deriveKey(
    secretKey: SecretKey(utf8.encode(passphrase)),
    nonce: utf8.encode(salt),
  );
  final keyBytes = Uint8List.fromList(await derived.extractBytes());

  return SyncKeys(
    accountId: syncAccountIdForEmail(normalized),
    keyBytes: keyBytes,
    authToken: syncAuthTokenForKey(keyBytes),
    kdfVersion: legacy ? 1 : kSyncKdfVersion,
    iterations: iterations,
  );
}

/// Opaque sync namespace id derived from the account email (no secrets).
String syncAccountIdForEmail(String email) =>
    crypto.sha256.convert(utf8.encode('vela-sync-account-v1|${email.trim().toLowerCase()}')).toString();

/// Auth token derived from the stored encryption key (sent to the sync server).
String syncAuthTokenForKey(List<int> keyBytes) {
  final auth = crypto.Hmac(crypto.sha256, keyBytes).convert(utf8.encode('vela-sync-auth-v1')).bytes;
  return base64UrlEncode(auth).replaceAll('=', '');
}

class SyncPayloadCodec {
  /// AES-256-GCM encryption. Output = base64(nonce[12] || ciphertext || mac[16]).
  static Future<String> encrypt(String plaintext, Uint8List keyBytes) async {
    final algorithm = AesGcm.with256bits();
    final nonce = algorithm.newNonce();
    final box = await algorithm.encrypt(
      utf8.encode(plaintext),
      secretKey: SecretKey(keyBytes),
      nonce: nonce,
    );
    final combined = <int>[...nonce, ...box.cipherText, ...box.mac.bytes];
    return base64Encode(combined);
  }

  static Future<String> decrypt(String blobBase64, Uint8List keyBytes) async {
    try {
      final raw = base64Decode(blobBase64);
      if (raw.length < 12 + 16 + 2) throw const FormatException('blob too short');
      final nonce = raw.sublist(0, 12);
      final mac = raw.sublist(raw.length - 16);
      final cipherText = raw.sublist(12, raw.length - 16);
      final algorithm = AesGcm.with256bits();
      final clear = await algorithm.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
        secretKey: SecretKey(keyBytes),
      );
      return utf8.decode(clear);
    } catch (_) {
      throw const SyncCryptoException('Could not decrypt your cloud data. Check your passphrase and try again.');
    }
  }
}
