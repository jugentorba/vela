import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vela/core/addon_client.dart';
import 'package:vela/core/search_rank.dart';
import 'package:vela/data/account_store.dart';
import 'package:vela/data/storage.dart';
import 'package:vela/models/models.dart';
import 'package:vela/state/app_state.dart';

/// Local fake addon: 3 movie catalogs (Top, Fresh behind a gate, Search) that
/// return canned results without any network access.
class _FakeAddonClient extends AddonClient {
  _FakeAddonClient({this.freshGate, this.manifestGate, this.offline = false});

  final Completer<void>? freshGate;
  final Completer<void>? manifestGate;
  final bool offline;

  @override
  Future<AddonManifest> fetchManifest(String base) async {
    if (manifestGate != null) await manifestGate!.future;
    if (offline) throw const AddonException('Could not reach that addon.');
    return AddonManifest.fromJson({
      'id': 'fake',
      'name': 'Fake Addon',
      'version': '1.0.0',
      'description': '',
      'resources': [
        {'name': 'catalog', 'types': ['movie']},
        {'name': 'stream', 'types': ['movie']},
      ],
      'types': ['movie'],
      'catalogs': [
        {'type': 'movie', 'id': 'top', 'name': 'Top'},
        {'type': 'movie', 'id': 'fresh', 'name': 'Fresh'},
        {'type': 'movie', 'id': 'search', 'name': 'Search', 'extra': [{'name': 'search'}]},
      ],
    });
  }

  @override
  Future<List<MediaItem>> fetchCatalog(String base, ManifestCatalog catalog, {Map<String, String> extra = const {}}) async {
    if (catalog.id == 'top') {
      return const [MediaItem(id: 'tt1', type: 'movie', name: 'Spider-Man', poster: 'https://img/1.jpg')];
    }
    if (catalog.id == 'fresh') {
      if (freshGate != null) await freshGate!.future;
      return const [MediaItem(id: 'tt2', type: 'movie', name: 'Fresh Movie')];
    }
    if (catalog.id == 'search') {
      final q = (extra['search'] ?? '').toLowerCase();
      if (!q.contains('spider')) return const [];
      return const [
        // Loosely related addon hit: must be filtered out by the title check.
        MediaItem(id: 'tt9', type: 'movie', name: 'Superman'),
        MediaItem(id: 'tt3', type: 'movie', name: 'Spider-Man: No Way Home'),
        MediaItem(id: 'tt4', type: 'movie', name: 'The Amazing Spider-Man'),
      ];
    }
    return const [];
  }
}

Future<bool> _waitFor(bool Function() condition, {int tries = 600}) async {
  for (var i = 0; i < tries; i++) {
    if (condition()) return true;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  return condition();
}

Future<({AppState state, SharedPreferences prefs})> _stateWithFakeAddon(AddonClient client) async {
  final prefs = await SharedPreferences.getInstance();
  final accounts = AccountStore(prefs, iterations: 25);
  await accounts.createAccount(email: 'm47@example.com', name: 'Owner', password: 'password123');
  final state = AppState(Storage(prefs), accounts, addonClient: client, autoSyncAfterSignIn: false);
  await state.init();
  return (state: state, prefs: prefs);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('search ranking (M47)', () {
    test('foldSearchText removes case, accents and extra whitespace', () {
      expect(foldSearchText('  Spider-Man: No Way Home  '), 'spider-man: no way home');
      expect(foldSearchText('Español'), 'espanol');
      expect(foldSearchText('PÓKEMON'), 'pokemon');
      expect(foldSearchText('Ångström'), 'angstrom');
      expect(foldSearchText('Café\u0301'), 'cafe');
      expect(foldSearchText('Œuvre'), 'oeuvre');
      expect(foldSearchText('Straße'), 'strasse');
    });

    test('searchTokens splits, folds and deduplicates query words', () {
      expect(searchTokens('  Spider   Man  man '), ['spider', 'man']);
      expect(searchTokens('ESPAÑOL'), ['espanol']);
      expect(searchTokens('   '), isEmpty);
    });

    test('searchScore requires every query word and ranks exact > prefix > word-start > contains', () {
      expect(searchScore('Spider-Man', 'spider man'), greaterThan(0));
      expect(searchScore('Superman', 'spider man'), 0);
      expect(searchScore('Spider-Man: No Way Home', 'spider man'), greaterThan(0));
      expect(searchScore('Pókemon', 'pokemon'), 1000);
      expect(searchScore('Español', 'espanol'), 1000);

      final exact = searchScore('Spider-Man', 'spider-man');
      final prefix = searchScore('Spider-Man: Homecoming', 'spider');
      final wordStart = searchScore('The Spider-Man', 'spider');
      final contains = searchScore('Unspiderman', 'spider');
      expect(exact, 1000);
      expect(prefix, lessThan(exact));
      expect(prefix, greaterThan(wordStart));
      expect(wordStart, greaterThan(contains));
      expect(contains, greaterThan(0));
      expect(searchScore('', 'spider'), 0);
      expect(searchScore('Spider-Man', ''), 0);
    });

    test('rankSearchResults filters, dedupes same type+title preferring artwork, and orders by relevance', () {
      const items = [
        MediaItem(id: 'a1', type: 'movie', name: 'Spider-Man'),
        MediaItem(id: 'a2', type: 'movie', name: 'Spider-Man', poster: 'https://img/2.jpg'),
        MediaItem(id: 'a3', type: 'movie', name: 'Spider-Man: No Way Home'),
        MediaItem(id: 'a4', type: 'series', name: 'Spider-Man'),
        MediaItem(id: 'a5', type: 'movie', name: 'Superman'),
        MediaItem(id: 'a6', type: 'movie', name: 'The Amazing Spider-Man'),
        MediaItem(id: 'a7', type: 'movie', name: 'Spider-Man', poster: 'https://img/7.jpg'),
      ];
      final ranked = rankSearchResults(items, 'spider man');
      expect(ranked.map((e) => e.name).toList(), ['Spider-Man', 'Spider-Man', 'Spider-Man: No Way Home', 'The Amazing Spider-Man']);
      // Two Spider-Man entries remain: one movie (merged from a1/a2/a7) and one series.
      expect(ranked.where((e) => e.type == 'movie' && e.name == 'Spider-Man').single.id, 'a2');
      expect(ranked.any((e) => e.name == 'Superman'), isFalse);
      // Exact title wins over longer titles; accents are ignored.
      expect(rankSearchResults(items, 'SPIDER-MAN').first.name, 'Spider-Man');
      expect(rankSearchResults(items, '   '), isEmpty);
      expect(rankSearchResults(items, 'spider man', max: 2), hasLength(2));
    });
  });

  test('catalogs publish progressively as each catalog arrives, then fill the cache', () async {
    SharedPreferences.setMockInitialValues({
      'vela.addons.v1': jsonEncode([
        {'url': 'https://fake.addon.test', 'enabled': true},
      ]),
    });
    final gate = Completer<void>();
    final d = await _stateWithFakeAddon(_FakeAddonClient(freshGate: gate));
    addTearDown(d.state.dispose);

    // Top arrives first while Fresh is still in flight → Home gets a row early.
    expect(await _waitFor(() => d.state.catalogRows.isNotEmpty), isTrue);
    expect(d.state.catalogRows.map((r) => r.catalog.name).toList(), ['Top']);
    expect(d.state.catalogsLoading, isTrue);

    gate.complete();
    expect(await _waitFor(() => d.state.catalogRows.length == 2 && !d.state.catalogsLoading), isTrue);
    // Stable manifest order regardless of which response finished first.
    expect(d.state.catalogRows.map((r) => r.catalog.name).toList(), ['Top', 'Fresh']);
    expect(d.state.catalogRows[0].items.single.name, 'Spider-Man');

    final cached = Storage(d.prefs).loadCatalogCache();
    expect(cached.map((r) => r.catalog.name).toList(), ['Top', 'Fresh']);
    expect(cached[1].items.single.name, 'Fresh Movie');
    expect(cached[0].catalog.searchable, isFalse);
  });

  test('next launch shows cached rows immediately, then refreshes in the background', () async {
    SharedPreferences.setMockInitialValues({
      'vela.addons.v1': jsonEncode([
        {'url': 'https://fake.addon.test', 'enabled': true},
      ]),
    });
    // Seed a cache (as if a previous session had loaded both rows).
    final prefs = await SharedPreferences.getInstance();
    final storage = Storage(prefs);
    await storage.saveCatalogCache(const [
      CatalogRow(
        addonName: 'Fake Addon',
        addonUrl: 'https://fake.addon.test',
        catalog: ManifestCatalog(type: 'movie', id: 'top', name: 'Top'),
        items: [MediaItem(id: 'tt1', type: 'movie', name: 'Spider-Man')],
      ),
      CatalogRow(
        addonName: 'Fake Addon',
        addonUrl: 'https://fake.addon.test',
        catalog: ManifestCatalog(type: 'movie', id: 'fresh', name: 'Fresh'),
        items: [MediaItem(id: 'tt2', type: 'movie', name: 'Fresh Movie')],
      ),
    ]);

    // Manifest request hangs: cached rows are already on screen meanwhile.
    final manifestGate = Completer<void>();
    final d = await _stateWithFakeAddon(_FakeAddonClient(manifestGate: manifestGate));
    addTearDown(d.state.dispose);
    expect(await _waitFor(() => d.state.catalogRows.length == 2), isTrue);
    expect(d.state.catalogRows.map((r) => r.catalog.name).toList(), ['Top', 'Fresh']);
    expect(d.state.catalogsLoading, isTrue);

    manifestGate.complete();
    expect(await _waitFor(() => !d.state.catalogsLoading && d.state.manifests.isNotEmpty), isTrue);
    expect(d.state.catalogRows.map((r) => r.catalog.name).toList(), ['Top', 'Fresh']);
  });

  test('offline refresh keeps the cached rows instead of emptying Home', () async {
    SharedPreferences.setMockInitialValues({
      'vela.addons.v1': jsonEncode([
        {'url': 'https://fake.addon.test', 'enabled': true},
      ]),
    });
    final prefs = await SharedPreferences.getInstance();
    await Storage(prefs).saveCatalogCache(const [
      CatalogRow(
        addonName: 'Fake Addon',
        addonUrl: 'https://fake.addon.test',
        catalog: ManifestCatalog(type: 'movie', id: 'top', name: 'Top'),
        items: [MediaItem(id: 'tt1', type: 'movie', name: 'Spider-Man')],
      ),
    ]);
    final d = await _stateWithFakeAddon(_FakeAddonClient(offline: true));
    addTearDown(d.state.dispose);
    expect(await _waitFor(() => d.state.addonErrors.isNotEmpty && !d.state.catalogsLoading), isTrue);
    expect(d.state.catalogRows.single.items.single.name, 'Spider-Man');
  });

  test('search streams local matches first, filters unrelated addon hits and ranks results', () async {
    SharedPreferences.setMockInitialValues({
      'vela.addons.v1': jsonEncode([
        {'url': 'https://fake.addon.test', 'enabled': true},
      ]),
    });
    final d = await _stateWithFakeAddon(_FakeAddonClient());
    addTearDown(d.state.dispose);
    expect(await _waitFor(() => d.state.catalogRows.length == 2 && !d.state.catalogsLoading), isTrue);

    final updates = <List<MediaItem>>[];
    final results = await d.state.search('SPIDER', onUpdate: updates.add);
    expect(updates, isNotEmpty);
    // The first update came from the already-loaded catalog, before addon search.
    expect(updates.first.map((e) => e.name).toList(), ['Spider-Man']);
    expect(updates.last.map((e) => e.name).toList(), ['Spider-Man', 'Spider-Man: No Way Home', 'The Amazing Spider-Man']);
    expect(results.map((e) => e.name).toList(), ['Spider-Man', 'Spider-Man: No Way Home', 'The Amazing Spider-Man']);
    // The addon returned "Superman" too, but it does not match the query words.
    expect(results.any((e) => e.name == 'Superman'), isFalse);
    expect(results.map((e) => e.id).toList(), ['tt1', 'tt3', 'tt4']);

    // Multi-word any-order query (accent-insensitive) matches too.
    final multi = await d.state.search('man spider');
    expect(multi.map((e) => e.name).toList(), ['Spider-Man', 'Spider-Man: No Way Home', 'The Amazing Spider-Man']);
    // No match anywhere → empty.
    expect(await d.state.search('zzzz-nothing'), isEmpty);
  });
}
