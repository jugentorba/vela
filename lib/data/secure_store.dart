import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Minimal key/value secure storage abstraction.
///
/// Production uses [PlatformSecureStore]: iOS Keychain / Android Keystore-backed
/// encrypted storage. Unit tests use [MemorySecureStore].
abstract class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<void> deleteAll();
}

/// In-memory implementation used by unit tests (and as a safe fallback when a
/// [Storage] is constructed directly without platform secure storage).
class MemorySecureStore implements SecureStore {
  final Map<String, String> _values;

  MemorySecureStore([Map<String, String>? initial]) : _values = {...?initial};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }

  @override
  Future<void> deleteAll() async {
    _values.clear();
  }

  /// Read-only view of the stored values (for tests).
  Map<String, String> get snapshot => Map.unmodifiable(_values);
}

/// Real device secure storage backed by flutter_secure_storage:
/// iOS/macOS Keychain, Android Keystore-encrypted storage.
class PlatformSecureStore implements SecureStore {
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device),
    aOptions: AndroidOptions(),
    // macOS: use the login keychain instead of the data-protection keychain so
    // no keychain-access-groups entitlement / provisioning profile is needed.
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );

  const PlatformSecureStore();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();
}
