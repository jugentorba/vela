import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);
  @override
  String toString() => message;
}

class LocalAccount {
  final String email;
  final String name;
  final String salt;
  final String passwordHash;
  final int iterations;
  final int createdAt;

  const LocalAccount({
    required this.email,
    required this.name,
    required this.salt,
    required this.passwordHash,
    required this.iterations,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'email': email,
        'name': name,
        'salt': salt,
        'passwordHash': passwordHash,
        'iterations': iterations,
        'createdAt': createdAt,
      };

  factory LocalAccount.fromJson(Map<String, dynamic> json) => LocalAccount(
        email: (json['email'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        salt: (json['salt'] ?? '').toString(),
        passwordHash: (json['passwordHash'] ?? '').toString(),
        iterations: (json['iterations'] as num?)?.toInt() ?? 0,
        createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      );

  LocalAccount copyWith({String? name}) => LocalAccount(
        email: email,
        name: name ?? this.name,
        salt: salt,
        passwordHash: passwordHash,
        iterations: iterations,
        createdAt: createdAt,
      );
}

/// On-device account store for the M1/M2 prototype.
///
/// Passwords are stored only as a salted PBKDF2-HMAC-SHA256 hash. There is no
/// server yet, so the account lives on this device only; encrypted cross-device
/// sync is a later milestone. This is intentionally NOT a claim of server auth.
class AccountStore {
  static const _kAccount = 'vela.account.v1';
  static const _kSession = 'vela.account.session.v1';

  final SharedPreferences _prefs;
  final int iterations;
  final Random _random;

  /// [iterations] applies to newly created accounts and password resets;
  /// existing accounts keep verifying with their stored per-account count.
  AccountStore(this._prefs, {this.iterations = 50000, Random? random}) : _random = random ?? Random.secure();

  static Future<AccountStore> open() async => AccountStore(await SharedPreferences.getInstance());

  bool get hasAccount => loadAccount() != null;

  LocalAccount? loadAccount() {
    final raw = _prefs.getString(_kAccount);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return null;
      final account = LocalAccount.fromJson(Map<String, dynamic>.from(json));
      if (account.email.isEmpty || account.salt.isEmpty || account.passwordHash.isEmpty) return null;
      return account;
    } catch (_) {
      return null;
    }
  }

  /// Email of the last account used on this device (for sign-in prefill).
  String? get knownEmail => loadAccount()?.email;

  bool get isSignedIn {
    final account = loadAccount();
    if (account == null) return false;
    return _prefs.getString(_kSession) == account.email;
  }

  LocalAccount? get signedInAccount => isSignedIn ? loadAccount() : null;

  static String _normalizeEmail(String value) => value.trim().toLowerCase();

  static bool _looksLikeEmail(String email) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

  Future<LocalAccount> createAccount({
    required String email,
    required String name,
    required String password,
  }) async {
    if (loadAccount() != null) {
      throw const AuthException('An account already exists on this device. Sign in or delete it first.');
    }
    final normalized = _normalizeEmail(email);
    if (!_looksLikeEmail(normalized)) {
      throw const AuthException('Enter a valid email address.');
    }
    if (password.length < 8) {
      throw const AuthException('Use at least 8 characters for your password.');
    }
    final trimmedName = name.trim();
    final displayName = trimmedName.isNotEmpty ? trimmedName : _nameFromEmail(normalized);
    final salt = _newSalt();
    final hash = hashPassword(password, salt, iterations);
    final account = LocalAccount(
      email: normalized,
      name: displayName,
      salt: salt,
      passwordHash: hash,
      iterations: iterations,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _saveAccount(account);
    await _prefs.setString(_kSession, account.email);
    return account;
  }

  Future<LocalAccount> signIn({required String email, required String password}) async {
    final account = loadAccount();
    if (account == null) {
      throw const AuthException('No account exists on this device yet. Create one first.');
    }
    final normalized = _normalizeEmail(email);
    if (normalized != account.email) {
      throw const AuthException('Email or password is incorrect.');
    }
    final candidate = hashPassword(password, account.salt, account.iterations);
    if (!_constantTimeEquals(candidate, account.passwordHash)) {
      throw const AuthException('Email or password is incorrect.');
    }
    await _prefs.setString(_kSession, account.email);
    return account;
  }

  Future<void> signOut() => _prefs.remove(_kSession);

  /// Device-local password recovery: resets the account password when [email]
  /// matches the account stored on this device, then signs it in with the new
  /// password. Nothing is emailed in this prototype (there is no server yet).
  Future<LocalAccount> resetPasswordWithEmail({
    required String email,
    required String newPassword,
  }) async {
    final account = loadAccount();
    if (account == null) {
      throw const AuthException('No account exists on this device yet. Create one first.');
    }
    final normalized = _normalizeEmail(email);
    if (normalized != account.email) {
      throw const AuthException('That email doesn’t match the account on this device.');
    }
    if (newPassword.length < 8) {
      throw const AuthException('Use at least 8 characters for your new password.');
    }
    final salt = _newSalt();
    final hash = hashPassword(newPassword, salt, iterations);
    final updated = LocalAccount(
      email: account.email,
      name: account.name,
      salt: salt,
      passwordHash: hash,
      iterations: iterations,
      createdAt: account.createdAt,
    );
    await _saveAccount(updated);
    await _prefs.setString(_kSession, updated.email);
    return updated;
  }

  /// Checks [password] against the stored local account without changing the
  /// signed-in session. Used for owner actions such as recovering Main's PIN.
  bool verifyPassword(String password) {
    final account = loadAccount();
    if (account == null) return false;
    final candidate = hashPassword(password, account.salt, account.iterations);
    return _constantTimeEquals(candidate, account.passwordHash);
  }

  Future<void> deleteAccount() async {
    await _prefs.remove(_kSession);
    await _prefs.remove(_kAccount);
  }

  Future<LocalAccount> updateName(String name) async {
    final account = loadAccount();
    if (account == null) throw const AuthException('No account found.');
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const AuthException('Name cannot be empty.');
    final updated = account.copyWith(name: trimmed);
    await _saveAccount(updated);
    return updated;
  }

  Future<void> _saveAccount(LocalAccount account) =>
      _prefs.setString(_kAccount, jsonEncode(account.toJson()));

  String _newSalt() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return base64Encode(bytes);
  }

  static String _nameFromEmail(String email) {
    final local = email.split('@').first.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), ' ').trim();
    if (local.isEmpty) return 'Vela User';
    return local.split(' ').where((p) => p.isNotEmpty).map((p) => p[0].toUpperCase() + p.substring(1)).join(' ');
  }

  /// PBKDF2-HMAC-SHA256 (single 32-byte block, which is the standard dkLen=32 case).
  static String hashPassword(String password, String salt, int iterations) {
    final hmac = Hmac(sha256, utf8.encode(password));
    var u = hmac.convert([...utf8.encode(salt), 0, 0, 0, 1]).bytes;
    final result = List<int>.from(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }
    return base64Encode(result);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
