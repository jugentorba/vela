import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/sync_client.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/secure_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/l10n/l10n.dart';
import 'package:vela/screens/settings_screen.dart';
import 'package:vela/state/app_state.dart';
import 'package:vela/theme.dart';

/// Minimal in-memory sync endpoint (zero-knowledge: stores the opaque blob).
class _TinyBackend {
  String? blob;
  int revision = 0;
  int updatedAt = 0;
  int puts = 0;

  late final MockClient client = MockClient((req) async {
    if (req.method == 'GET') {
      if (blob == null) return http.Response('{"error":"not_found"}', 404);
      return http.Response(jsonEncode({'blob': blob, 'revision': revision, 'updatedAt': updatedAt, 'deviceName': 'test'}), 200);
    }
    if (req.method == 'PUT') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final existed = blob != null;
      blob = body['blob'] as String?;
      revision++;
      puts++;
      updatedAt = DateTime.now().millisecondsSinceEpoch;
      return http.Response(jsonEncode({'revision': revision, 'updatedAt': updatedAt}), existed ? 200 : 201);
    }
    if (req.method == 'DELETE') {
      blob = null;
      return http.Response('{"ok":true}', 200);
    }
    return http.Response('{"error":"method_not_allowed"}', 405);
  });
}

void main() {
  testWidgets('Sync details sheet shows status, pending changes and counts; Sync now clears pending', (tester) async {
    tester.view.physicalSize = const Size(1170, 15600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final backend = _TinyBackend();
    final storage = Storage(prefs, secureStore: MemorySecureStore());
    final accounts = AccountStore(prefs, iterations: 25);
    final state = AppState(
      storage,
      accounts,
      syncClient: SyncClient(
        httpClient: backend.client,
        sleep: (_) async {},
        retryJitter: 0,
        retryBaseDelay: const Duration(milliseconds: 1),
      ),
      autoSyncAfterSignIn: true,
    );
    // Account creation + the 210k PBKDF2 key derivation run in real async time
    // (outside the widget-test fake clock).
    await tester.runAsync(() async {
      await state.init();
      await state.createAccount(email: 'details@example.com', name: 'Avery', password: 'password123');
      await state.autoEnableSync(email: 'details@example.com', password: 'password123');
    });
    expect(state.syncEnabled, isTrue);
    expect(state.syncConfig!.kdfVersion, 2);

    await tester.pumpWidget(ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: velaLocalizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        theme: buildVelaTheme(),
        home: const SettingsScreen(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);

    final detailsButton = find.byKey(const Key('sync-details-button'));
    expect(detailsButton, findsOneWidget);
    await tester.ensureVisible(detailsButton);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(detailsButton);
    await tester.pump(const Duration(milliseconds: 450));

    // Sheet header + summary rows.
    expect(find.byKey(const Key('sync-details-status')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('sync-details-status'))).data, 'Encrypted sync is on');
    expect(tester.widget<Text>(find.byKey(const Key('sync-details-changes'))).data, 'Everything is synced');
    expect(find.text('AES-256-GCM · PBKDF2 210,000 rounds'), findsOneWidget);
    expect(find.text('Local video files stay on this device and are never uploaded.'), findsOneWidget);
    // What-syncs counts: 6 empty lists + 1 profile.
    expect(find.text('Addons'), findsOneWidget);
    expect(find.text('M3U playlists'), findsOneWidget);
    expect(find.text('Xtream accounts'), findsOneWidget);
    expect(find.text('Media servers'), findsOneWidget);
    expect(find.text('Library items'), findsOneWidget);
    expect(find.text('Watch progress'), findsOneWidget);
    expect(find.text('Profiles'), findsWidgets); // sheet row + Settings section header

    // A local edit shows up as pending immediately.
    await state.setAccent('ocean');
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.widget<Text>(find.byKey(const Key('sync-details-changes'))).data, 'Local changes waiting to sync');

    // Sync now pushes the change and the sheet flips back to up to date.
    final putsBefore = backend.puts;
    await tester.tap(find.byKey(const Key('sync-details-now')));
    await tester.pump();
    await tester.runAsync(() async {
      // Let the encrypted PUT round-trip finish on the mock HTTP client.
      for (var i = 0; i < 40 && backend.puts == putsBefore; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    });
    await tester.pump(const Duration(milliseconds: 400));
    expect(backend.puts, putsBefore + 1);
    expect(tester.widget<Text>(find.byKey(const Key('sync-details-changes'))).data, 'Everything is synced');
    expect(state.syncHasPendingChanges, isFalse);

    // Tear down cleanly: dispose the sync runtime/timers and flush the snack.
    state.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
