import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/addon_client.dart';
import 'package:vela/core/stream_ranker.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';

const _addonUrl = 'https://flaky.addon.test';

/// Fake addon with controllable manifests/catalogs: counts calls, tracks how
/// many catalog requests run at once and can answer HTTP 429 for chosen
/// catalogs (first attempt only, or always).
class _FlakyAddonClient extends AddonClient {
  _FlakyAddonClient({
    this.catalogCount = 12,
    this.manifestGate,
    this.failFirst429 = const {},
    this.always429 = const {},
    this.streams = const [],
  });

  final int catalogCount;
  Completer<void>? manifestGate;
  final Set<String> failFirst429;
  final Set<String> always429;
  bool manifestFails = false;
  final List<Map<String, dynamic>> streams;

  int manifestCalls = 0;
  int catalogCalls = 0;
  int catalogConcurrent = 0;
  int maxCatalogConcurrent = 0;
  final Map<String, int> attempts = {};

  @override
  Future<AddonManifest> fetchManifest(String base) async {
    manifestCalls++;
    if (manifestGate != null) await manifestGate!.future;
    if (manifestFails) throw const AddonException('Could not reach that addon.');
    return AddonManifest.fromJson({
      'id': 'flaky',
      'name': 'Flaky Addon',
      'version': '1.0.0',
      'description': '',
      'resources': [
        {'name': 'catalog', 'types': ['movie']},
        {'name': 'stream', 'types': ['movie']},
      ],
      'types': ['movie'],
      'catalogs': [
        for (var i = 0; i < catalogCount; i++) {'type': 'movie', 'id': 'c$i', 'name': 'Catalog $i'},
      ],
    });
  }

  @override
  Future<List<MediaItem>> fetchCatalog(String base, ManifestCatalog catalog, {Map<String, String> extra = const {}}) async {
    catalogCalls++;
    catalogConcurrent++;
    if (catalogConcurrent > maxCatalogConcurrent) maxCatalogConcurrent = catalogConcurrent;
    final attempt = (attempts[catalog.id] ?? 0) + 1;
    attempts[catalog.id] = attempt;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 15));
      if (always429.contains(catalog.id) || (failFirst429.contains(catalog.id) && attempt == 1)) {
        throw const AddonException('The addon responded with an error (429).', statusCode: 429);
      }
      return [MediaItem(id: '${catalog.id}-item', type: 'movie', name: 'Item from ${catalog.name}')];
    } finally {
      catalogConcurrent--;
    }
  }

  @override
  Future<List<StreamCandidate>> fetchStreams(String base, String addonName, String type, String id) async {
    return [for (final s in streams) StreamRanker.fromJson(s, addonName: addonName, addonUrl: base)];
  }
}

Future<bool> _waitFor(bool Function() condition, {int tries = 1200}) async {
  for (var i = 0; i < tries; i++) {
    if (condition()) return true;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  return condition();
}

Future<AppState> _state(_FlakyAddonClient client, {List<CatalogRow> cache = const []}) async {
  SharedPreferences.setMockInitialValues({
    'vela.addons.v1': jsonEncode([
      {'url': _addonUrl, 'enabled': true},
    ]),
  });
  final prefs = await SharedPreferences.getInstance();
  if (cache.isNotEmpty) await Storage(prefs).saveCatalogCache(cache);
  final accounts = AccountStore(prefs, iterations: 25);
  await accounts.createAccount(email: 'm52@example.com', name: 'Owner', password: 'password123');
  final state = AppState(Storage(prefs), accounts, addonClient: client, autoSyncAfterSignIn: false);
  await state.init();
  addTearDown(state.dispose);
  return state;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('concurrent refreshSources calls are coalesced and catalog fetches are capped at 4 at once', () async {
    final gate = Completer<void>();
    final client = _FlakyAddonClient(catalogCount: 12, manifestGate: gate);
    final state = await _state(client);

    // init() started one refresh; wait until it is fetching the manifest.
    expect(await _waitFor(() => client.manifestCalls == 1), isTrue);
    expect(state.catalogsLoading, isTrue);

    // Two more refresh requests while the first is still running join it
    // instead of starting another storm of requests.
    final a = state.refreshSources();
    final b = state.refreshSources();
    expect(identical(a, b), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(client.manifestCalls, 1);

    gate.complete();
    await a;
    expect(await _waitFor(() => !state.catalogsLoading && state.catalogRows.length == 12), isTrue);
    expect(client.manifestCalls, 1, reason: 'coalesced refresh fetches each manifest once');
    expect(client.catalogCalls, 12);
    expect(client.maxCatalogConcurrent, lessThanOrEqualTo(4));
    expect(client.maxCatalogConcurrent, greaterThan(0));
    expect(state.catalogRows.map((r) => r.catalog.id).toList(), [for (var i = 0; i < 12; i++) 'c$i']);
  });

  test('catalogs answered with HTTP 429 are retried after a backoff and still load', () async {
    final client = _FlakyAddonClient(
      catalogCount: 6,
      failFirst429: {'c0', 'c1', 'c2', 'c3', 'c4', 'c5'},
    );
    final state = await _state(client);
    expect(await _waitFor(() => !state.catalogsLoading && state.catalogRows.length == 6, tries: 800), isTrue);
    expect(state.catalogRows, hasLength(6));
    for (final id in ['c0', 'c1', 'c2', 'c3', 'c4', 'c5']) {
      expect(client.attempts[id], 2, reason: '$id should be retried once after the 429');
    }
    expect(client.maxCatalogConcurrent, lessThanOrEqualTo(4));
  });

  test('a catalog that keeps failing keeps its previously cached row on Home', () async {
    final cache = [
      CatalogRow(
        addonName: 'Flaky Addon',
        addonUrl: _addonUrl,
        catalog: const ManifestCatalog(type: 'movie', id: 'c0', name: 'Catalog 0'),
        items: const [MediaItem(id: 'old-0', type: 'movie', name: 'Old 0')],
      ),
      CatalogRow(
        addonName: 'Flaky Addon',
        addonUrl: _addonUrl,
        catalog: const ManifestCatalog(type: 'movie', id: 'c1', name: 'Catalog 1'),
        items: const [MediaItem(id: 'old-1', type: 'movie', name: 'Old 1')],
      ),
    ];
    final client = _FlakyAddonClient(catalogCount: 2, always429: {'c1'});
    final state = await _state(client, cache: cache);
    expect(await _waitFor(() => !state.catalogsLoading && client.attempts['c1'] == 3, tries: 900), isTrue);
    // c1 was retried 3 times and still failed: its cached row is kept.
    // c0 refreshed successfully: its new items replace the cached ones.
    expect(state.catalogRows.map((r) => r.catalog.id).toList(), ['c0', 'c1']);
    expect(state.catalogRows[0].items.single.name, 'Item from Catalog 0');
    expect(state.catalogRows[1].items.single.name, 'Old 1');
    final saved = Storage(await SharedPreferences.getInstance()).loadCatalogCache();
    expect(saved.map((r) => r.catalog.id).toList(), ['c0', 'c1']);
    expect(saved[1].items.single.name, 'Old 1');
  });

  test('fetchStreams still works during a refresh and loads missing manifests on demand', () async {
    final client = _FlakyAddonClient(
      catalogCount: 1,
      streams: [
        {'url': 'https://cdn.example/movie-1080p.mp4', 'name': '1080p WEB-DL', 'title': 'Movie 1080p WEB-DL x264'},
      ],
    );
    final state = await _state(client);
    expect(await _waitFor(() => !state.catalogsLoading && state.catalogRows.isNotEmpty), isTrue);
    expect(state.manifests[_addonUrl], isNotNull);

    // A refresh is in flight (manifest request still pending): the previous
    // manifests stay available, so starting playback works immediately.
    final gate = Completer<void>();
    client.manifestGate = gate;
    final refresh = state.refreshSources();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    final during = await state.fetchStreams('movie', 'tt9');
    expect(during, hasLength(1));
    expect(during.single.playable, isTrue);
    expect(state.manifests[_addonUrl], isNotNull);
    gate.complete();
    await refresh;
    expect(await _waitFor(() => !state.catalogsLoading), isTrue);

    // Manifests lost (e.g. fresh sign-in state): fetchStreams loads the
    // manifest on demand instead of reporting "no sources".
    client.manifestGate = null;
    state.manifests.clear();
    final before = client.manifestCalls;
    final onDemand = await state.fetchStreams('movie', 'tt9');
    expect(onDemand, hasLength(1));
    expect(client.manifestCalls, greaterThan(before));
    expect(state.manifests[_addonUrl], isNotNull);

    // If the manifest cannot be fetched either, it fails cleanly with no
    // sources instead of throwing.
    state.manifests.clear();
    client.manifestFails = true;
    expect(await state.fetchStreams('movie', 'tt9'), isEmpty);
  });
}
