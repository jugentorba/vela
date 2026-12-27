import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/sync_client.dart';
import 'package:vela/core/sync_crypto.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/secure_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';

String _sha256Hex(String value) => crypto.sha256.convert(utf8.encode(value)).toString();

/// Minimal in-memory sync backend (same wire protocol as server/node + Worker).
class _FakeBackend {
  final Map<String, Map<String, dynamic>> records = {};
  int puts = 0;
  int gets = 0;

  late final MockClient client = MockClient((req) async {
    final m = RegExp(r'^/v1/sync/([a-f0-9]{64})$').firstMatch(req.url.path);
    if (m == null) return http.Response('{"error":"not_found"}', 404);
    final id = m.group(1)!;
    final authHash = _sha256Hex(req.headers['X-Vela-Auth'] ?? '');
    final now = DateTime.now().millisecondsSinceEpoch;
    if (req.method == 'GET') {
      gets++;
      final rec = records[id];
      if (rec == null) return http.Response('{"error":"not_found"}', 404);
      if (rec['authHash'] != authHash) return http.Response('{"error":"unauthorized"}', 401);
      return http.Response(jsonEncode({'blob': rec['blob'], 'revision': rec['revision'], 'updatedAt': rec['updatedAt'], 'deviceName': rec['deviceName']}), 200);
    }
    if (req.method == 'PUT') {
      puts++;
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final existing = records[id];
      final rotated = body['authToken'];
      if (existing != null) {
        if (existing['authHash'] != authHash) return http.Response('{"error":"unauthorized"}', 401);
        existing['revision'] = (existing['revision'] as int) + 1;
        existing['blob'] = body['blob'];
        existing['updatedAt'] = now;
        if (rotated is String && rotated.isNotEmpty) existing['authHash'] = _sha256Hex(rotated);
        return http.Response(jsonEncode({'revision': existing['revision'], 'updatedAt': now}), 200);
      }
      records[id] = {
        'authHash': authHash,
        'blob': body['blob'],
        'revision': 1,
        'updatedAt': now,
        'deviceName': body['deviceName'],
      };
      return http.Response(jsonEncode({'revision': 1, 'updatedAt': now}), 201);
    }
    if (req.method == 'DELETE') {
      final rec = records[id];
      if (rec == null) return http.Response('{"error":"not_found"}', 404);
      if (rec['authHash'] != authHash) return http.Response('{"error":"unauthorized"}', 401);
      records.remove(id);
      return http.Response('{"ok":true}', 200);
    }
    return http.Response('{"error":"method_not_allowed"}', 405);
  });

  SyncClient syncClient() => SyncClient(httpClient: client, sleep: (_) async {}, retryJitter: 0, retryBaseDelay: const Duration(milliseconds: 1));
}

Future<({AppState state, Storage storage, AccountStore accounts, SharedPreferences prefs})> _device(_FakeBackend backend) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final storage = Storage(prefs, secureStore: MemorySecureStore());
  final accounts = AccountStore(prefs, iterations: 25);
  final state = AppState(storage, accounts, syncClient: backend.syncClient());
  await state.init();
  return (state: state, storage: storage, accounts: accounts, prefs: prefs);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('built-in sync server defaults to the deployed free Cloudflare Worker', () {
    expect(kDefaultSyncServerUrl, 'https://vela-sync.jugentorba039.workers.dev');
  });

  test('autoEnableSync after sign-up derives keys from the account password and uses the built-in server', () async {
    final backend = _FakeBackend();
    final d = await _device(backend);
    addTearDown(d.state.dispose);
    const email = 'auto-sync@example.com';
    const password = 'password123';

    await d.state.createAccount(email: email, name: 'Avery', password: password);
    // Signing up alone does not start sync inside AppState; the auth screen
    // calls autoEnableSync right after (same as the app does on submit).
    expect(d.state.syncEnabled, isFalse);

    await d.state.autoEnableSync(email: email, password: password);
    expect(d.state.syncEnabled, isTrue);
    final cfg = d.state.syncConfig!;
    expect(cfg.serverUrl, kDefaultSyncServerUrl);
    expect(cfg.kdfVersion, kSyncKdfVersion);

    final keys = await deriveSyncKeys(email: email, passphrase: password);
    expect(cfg.keyBase64, base64Encode(keys.keyBytes));
    expect(d.state.syncMessage, 'Encrypted backup created in the cloud');
    expect(backend.records.keys, [keys.accountId]);
    expect(backend.records[keys.accountId]!['revision'], 1);
    expect(backend.records[keys.accountId]!['authHash'], _sha256Hex(keys.authToken));
    // The sync config (derived key) is persisted through Storage.
    expect(d.storage.loadSyncConfig(), isNotNull);
  });

  test('a second device restores the cloud copy automatically with the same email + account password', () async {
    final backend = _FakeBackend();
    const email = 'auto-sync@example.com';
    const password = 'password123';

    final deviceA = await _device(backend);
    addTearDown(deviceA.state.dispose);
    await deviceA.state.createAccount(email: email, name: 'Avery', password: password);
    await deviceA.state.autoEnableSync(email: email, password: password);
    await deviceA.state.setAccent('ocean');
    await deviceA.state.syncNow();
    expect(deviceA.state.syncConfig!.lastRevision, 2);

    final deviceB = await _device(backend);
    addTearDown(deviceB.state.dispose);
    expect(deviceB.state.syncEnabled, isFalse);
    await deviceB.state.createAccount(email: email, name: 'Avery', password: password);
    await deviceB.state.autoEnableSync(email: email, password: password);
    expect(deviceB.state.syncEnabled, isTrue);
    expect(deviceB.state.syncMessage, 'Restored your data from the cloud');
    expect(deviceB.state.settings.accent, 'ocean');
    expect(deviceB.state.syncConfig!.lastRevision, 2);
    expect(deviceB.state.syncConfig!.serverUrl, kDefaultSyncServerUrl);
  });

  test('disableSync opts out of automatic sync; manual enableSync turns it back on and clears the opt-out', () async {
    final backend = _FakeBackend();
    final d = await _device(backend);
    addTearDown(d.state.dispose);
    const email = 'auto-sync@example.com';
    const password = 'password123';
    await d.state.createAccount(email: email, name: 'Avery', password: password);
    await d.state.autoEnableSync(email: email, password: password);
    expect(d.state.syncEnabled, isTrue);
    final putsAfterEnable = backend.puts;

    await d.state.disableSync();
    expect(d.state.syncEnabled, isFalse);
    expect(d.state.syncConfig, isNull);
    expect(d.storage.syncOptOut, isTrue);

    // Signing in again no longer silently re-enables sync on this device.
    await d.state.autoEnableSync(email: email, password: password);
    expect(d.state.syncEnabled, isFalse);
    expect(d.state.syncConfig, isNull);
    expect(backend.puts, putsAfterEnable);

    // Manually turning it on from Settings works and forgets the opt-out.
    await d.state.enableSync(passphrase: password);
    expect(d.state.syncEnabled, isTrue);
    expect(d.state.syncConfig!.serverUrl, kDefaultSyncServerUrl);
    expect(d.storage.syncOptOut, isFalse);
  });

  test('autoEnableSync never overwrites a cloud copy protected by a different password', () async {
    final backend = _FakeBackend();
    const email = 'auto-sync@example.com';
    final first = await _device(backend);
    addTearDown(first.state.dispose);
    await first.state.createAccount(email: email, name: 'Owner', password: 'password123');
    await first.state.autoEnableSync(email: email, password: 'password123');
    final keys = await deriveSyncKeys(email: email, passphrase: 'password123');
    final recordBefore = Map<String, dynamic>.from(backend.records[keys.accountId]!);

    // Another device signs in with the same email but a different password.
    final other = await _device(backend);
    addTearDown(other.state.dispose);
    await other.state.createAccount(email: email, name: 'Other', password: 'otherpass456');
    await other.state.autoEnableSync(email: email, password: 'otherpass456');
    expect(other.state.syncEnabled, isFalse);
    expect(other.state.syncConfig, isNull);
    expect(other.state.syncError, contains('Wrong passphrase'));

    // The cloud copy is untouched and the original key still reads it.
    expect(backend.records[keys.accountId]!['revision'], recordBefore['revision']);
    expect(backend.records[keys.accountId]!['blob'], recordBefore['blob']);
    final again = await backend.syncClient().pull(serverUrl: kDefaultSyncServerUrl, accountId: keys.accountId, authToken: keys.authToken);
    expect(again, isNotNull);

    // Manually trying with the wrong password fails too (no overwrite).
    await expectLater(
      other.state.enableSync(passphrase: 'otherpass456'),
      throwsA(isA<SyncException>().having((e) => e.message, 'message', contains('Wrong passphrase'))),
    );
    expect(other.state.syncEnabled, isFalse);
    expect(backend.records[keys.accountId]!['revision'], recordBefore['revision']);
  });

  test('explicit serverUrl still overrides the built-in server (self-hosting / tests)', () async {
    final backend = _FakeBackend();
    final d = await _device(backend);
    addTearDown(d.state.dispose);
    await d.state.createAccount(email: 'selfhost@example.com', name: 'Avery', password: 'password123');
    await d.state.enableSync(serverUrl: 'https://sync.example', passphrase: 'custom-pass-123');
    expect(d.state.syncEnabled, isTrue);
    expect(d.state.syncConfig!.serverUrl, 'https://sync.example');
    final keys = await deriveSyncKeys(email: 'selfhost@example.com', passphrase: 'custom-pass-123');
    expect(backend.records[keys.accountId]!['revision'], 1);
  });

  test('syncHasPendingChanges tracks local edits vs the last synced snapshot', () async {
    final backend = _FakeBackend();
    final d = await _device(backend);
    addTearDown(d.state.dispose);
    // No sync configured yet: nothing to upload.
    expect(d.state.syncHasPendingChanges, isFalse);

    await d.state.createAccount(email: 'pending@example.com', name: 'Avery', password: 'password123');
    await d.state.autoEnableSync(email: 'pending@example.com', password: 'password123');
    // Right after the first backup everything matches the synced snapshot.
    expect(d.state.syncEnabled, isTrue);
    expect(d.state.syncHasPendingChanges, isFalse);

    await d.state.setAccent('ocean');
    expect(d.state.syncHasPendingChanges, isTrue);
    await d.state.setSubtitleDelayMs(500);
    expect(d.state.syncHasPendingChanges, isTrue);

    await d.state.syncNow();
    expect(d.state.syncError, isNull);
    expect(d.state.syncHasPendingChanges, isFalse);
  });

  test('progressCount reflects saved watch progress for the active profile', () async {
    final backend = _FakeBackend();
    final d = await _device(backend);
    addTearDown(d.state.dispose);
    expect(d.state.progressCount, 0);
    await d.state.createAccount(email: 'progress@example.com', name: 'Avery', password: 'password123');
    const item = MediaItem(id: 'movie:tt1', type: 'movie', name: 'Example Movie');
    await d.state.recordProgress(item, 60000, 600000);
    expect(d.state.progressCount, 1);
    expect(d.state.syncHasPendingChanges, isFalse, reason: 'sync is not enabled on this device');
  });
}
