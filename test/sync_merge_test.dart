import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vela/core/sync_merge.dart';

Map<String, dynamic> _settings({
  bool autoPickBestSource = true,
  bool fastStart = true,
  String preferredQuality = 'best',
  bool allowCamSources = false,
  bool autoplayNext = true,
  String accent = 'ember',
  String theme = 'dark',
  bool showHeroSpotlight = true,
  double posterScale = 1.0,
}) =>
    {
      'autoPickBestSource': autoPickBestSource,
      'fastStart': fastStart,
      'preferredQuality': preferredQuality,
      'allowCamSources': allowCamSources,
      'autoplayNext': autoplayNext,
      'relockOnBackground': true,
      'biometricUnlock': false,
      'autoSkipIntro': false,
      'accent': accent,
      'theme': theme,
      'subtitleSize': 'medium',
      'subtitleBackground': 'medium',
      'subtitleColor': 'white',
      'subtitleDelayMs': 0,
      'language': 'system',
      'audioLanguage': 'any',
      'preferLighterStreams': true,
      'videoFit': 'fit',
      'showHeroSpotlight': showHeroSpotlight,
      'posterScale': posterScale,
      'homeSections': <dynamic>[],
    };

Map<String, dynamic> _libraryItem(String id, String type, String name) =>
    {'id': id, 'type': type, 'name': name, 'poster': null, 'background': null, 'posterShape': null, 'releaseInfo': null, 'description': null, 'imdbRating': null};

Map<String, dynamic> _profileData({
  List<dynamic> library = const [],
  Map<String, dynamic> progress = const {},
  Map<String, dynamic>? settings,
  List<dynamic> favorites = const [],
}) =>
    {
      'library': library,
      'progress': progress,
      'settings': settings ?? _settings(),
      'channelFavorites': favorites,
    };

Map<String, dynamic> _payload({
  List<dynamic> addons = const [],
  List<dynamic> playlists = const [],
  List<dynamic> xtream = const [],
  Map<String, dynamic> intro = const {},
  List<dynamic> servers = const [],
  List<dynamic>? profiles,
  Map<String, dynamic>? profilesData,
  bool onboarded = true,
}) =>
    {
      'version': 2,
      'data': {
        'addons': addons,
        'playlists': playlists,
        'xtreamAccounts': xtream,
        'introMarkers': intro,
        'mediaServers': servers,
        'onboarded': onboarded,
        'profiles': profiles ?? [
          {'id': 'main', 'name': 'Main', 'createdAt': 0},
        ],
        'profilesData': profilesData ?? {'main': _profileData()},
      },
    };

Map<String, dynamic> _dataOf(Map<String, dynamic> payload) => payload['data'] as Map<String, dynamic>;

String _canon(Object? value) => canonicalJson(value);

void main() {
  test('canonical JSON and payload hash ignore key order', () {
    expect(_canon({'b': 1, 'a': {'y': 2, 'x': [1, 2]}}), '{"a":{"x":[1,2],"y":2},"b":1}');
    final a = jsonEncode({'x': 1, 'y': {'b': 2, 'a': 3}});
    final b = jsonEncode({'y': {'a': 3, 'b': 2}, 'x': 1});
    expect(a, isNot(b));
    expect(syncPayloadHash(a), syncPayloadHash(b));
  });

  test('no changes returns the same payload with zero conflicts', () {
    final base = _payload(addons: [
      {'url': 'https://a', 'enabled': true},
    ]);
    final result = mergeSyncPayloads(base: base, local: base, remote: base);
    expect(result.conflicts, 0);
    expect(syncPayloadHash(jsonEncode(result.payload)), syncPayloadHash(jsonEncode(base)));
  });

  test('independent additions, edits and deletes on each side all merge', () {
    final base = _payload(
      addons: [
        {'url': 'https://a', 'enabled': true},
        {'url': 'https://old', 'enabled': true},
      ],
      playlists: [
        {'url': 'https://p1.m3u', 'name': 'P1', 'enabled': true},
        {'url': 'https://p2.m3u', 'name': 'P2', 'enabled': true},
      ],
    );
    final local = _payload(
      addons: [
        {'url': 'https://a', 'enabled': false}, // local toggles A off
        {'url': 'https://old', 'enabled': true},
        {'url': 'https://local-new', 'enabled': true}, // local adds
      ],
      playlists: [
        {'url': 'https://p1.m3u', 'name': 'P1', 'enabled': true},
        {'url': 'https://p2.m3u', 'name': 'P2', 'enabled': true},
        // local keeps p1/p2
      ],
    );
    final remote = _payload(
      addons: [
        {'url': 'https://a', 'enabled': true},
        // remote deletes old
      ],
      playlists: [
        {'url': 'https://p1.m3u', 'name': 'P1 renamed', 'enabled': true}, // remote renames
        // remote deletes p2
        {'url': 'https://remote.m3u', 'name': 'Remote', 'enabled': true}, // remote adds
      ],
    );
    final merged = mergeSyncPayloads(base: base, local: local, remote: remote);
    final data = _dataOf(merged.payload);
    expect(merged.conflicts, 0);
    final addons = (data['addons'] as List).cast<Map>();
    expect(addons.map((a) => a['url']).toList(), ['https://a', 'https://local-new']);
    expect(addons.first['enabled'], isFalse);
    final playlists = (data['playlists'] as List).cast<Map>();
    expect(playlists.map((p) => p['url']).toList(), ['https://p1.m3u', 'https://remote.m3u']);
    expect(playlists.first['name'], 'P1 renamed');

    // Symmetric: swapping local and remote yields the same canonical payload.
    final swapped = mergeSyncPayloads(base: base, local: remote, remote: local);
    expect(_canon(swapped.payload), _canon(merged.payload));
    expect(swapped.conflicts, 0);
  });

  test('settings merge field by field; the same field changed on both sides is a deterministic conflict', () {
    final base = _payload();
    final local = _payload(profilesData: {
      'main': _profileData(settings: _settings(theme: 'light', allowCamSources: true, accent: 'ocean')),
    });
    final remote = _payload(profilesData: {
      'main': _profileData(settings: _settings(preferredQuality: '1080p', theme: 'amoled', accent: 'rose')),
    });
    final merged = mergeSyncPayloads(base: base, local: local, remote: remote);
    final settings = ((_dataOf(merged.payload)['profilesData'] as Map)['main'] as Map)['settings'] as Map;
    expect(settings['allowCamSources'], isTrue); // local only
    expect(settings['preferredQuality'], '1080p'); // remote only
    // Conflicts resolve by canonical JSON comparison (larger string wins):
    // "light" > "amoled" and "rose" > "ocean".
    expect(settings['theme'], 'light');
    expect(settings['accent'], 'rose');
    expect(merged.conflicts, 2);

    // Same result when merged from the other device's perspective.
    final swapped = mergeSyncPayloads(base: base, local: remote, remote: local);
    expect(_canon(swapped.payload), _canon(merged.payload));
    expect(swapped.conflicts, 2);
  });

  test('profile PIN fields move as one atomic group and never mix salt with the other side hash', () {
    final base = _payload(profiles: [
      {'id': 'main', 'name': 'Main', 'createdAt': 0},
      {'id': 'kids', 'name': 'Kids', 'createdAt': 10},
    ]);
    final localPin = {'pinSalt': 'saltL', 'pinHash': 'hashL', 'pinIterations': 50000};
    final remotePin = {'pinSalt': 'saltR', 'pinHash': 'hashR', 'pinIterations': 50000};
    final local = _payload(
      profiles: [
        {'id': 'main', 'name': 'Main', 'createdAt': 0},
        {'id': 'kids', 'name': 'Kids', 'createdAt': 10, ...localPin},
      ],
      profilesData: {
        'main': _profileData(),
        'kids': _profileData(),
      },
    );
    final remote = _payload(
      profiles: [
        {'id': 'main', 'name': 'Main', 'createdAt': 0},
        {'id': 'kids', 'name': 'Children', 'createdAt': 10, ...remotePin},
      ],
      profilesData: {
        'main': _profileData(),
        'kids': _profileData(),
      },
    );
    final merged = mergeSyncPayloads(base: base, local: local, remote: remote);
    final kids = (_dataOf(merged.payload)['profiles'] as List).cast<Map>().firstWhere((p) => p['id'] == 'kids');
    expect(kids['name'], 'Children'); // non-conflicting name change from remote
    expect(kids['pinSalt'], 'saltR'); // tie-break winner (hashR > hashL)
    expect(kids['pinHash'], 'hashR');
    expect(kids['pinIterations'], 50000);
    expect(merged.conflicts, 1);

    final swapped = mergeSyncPayloads(base: base, local: remote, remote: local);
    expect(_canon(_dataOf(swapped.payload)['profiles']), _canon(_dataOf(merged.payload)['profiles']));
  });

  test('library, progress and intro markers merge per item; modification beats deletion', () {
    final base = _payload(
      intro: {
        'series:a': {'startMs': 1000, 'endMs': 5000},
        'series:b': {'startMs': 1000, 'endMs': 5000},
      },
      profilesData: {
        'main': _profileData(
          library: [_libraryItem('m1', 'movie', 'One'), _libraryItem('m2', 'movie', 'Two')],
          progress: {
            'movie:m1': {'item': _libraryItem('m1', 'movie', 'One'), 'positionMs': 1000, 'durationMs': 10000, 'updatedAt': 1},
            'movie:m2': {'item': _libraryItem('m2', 'movie', 'Two'), 'positionMs': 1000, 'durationMs': 10000, 'updatedAt': 1},
          },
        ),
      },
    );
    final local = _payload(
      intro: {
        'series:a': {'startMs': 2000, 'endMs': 6000}, // changed locally
        'series:b': {'startMs': 1000, 'endMs': 5000},
      },
      profilesData: {
        'main': _profileData(
          library: [_libraryItem('m1', 'movie', 'One'), _libraryItem('m3', 'movie', 'Three')], // removes m2, adds m3
          progress: {
            'movie:m1': {'item': _libraryItem('m1', 'movie', 'One'), 'positionMs': 4000, 'durationMs': 10000, 'updatedAt': 2},
            'movie:m2': {'item': _libraryItem('m2', 'movie', 'Two'), 'positionMs': 1000, 'durationMs': 10000, 'updatedAt': 1},
          },
        ),
      },
    );
    final remote = _payload(
      intro: {
        'series:a': {'startMs': 1000, 'endMs': 5000},
        'series:b': {'startMs': 3000, 'endMs': 9000}, // changed remotely
      },
      profilesData: {
        'main': _profileData(
          library: [_libraryItem('m1', 'movie', 'One'), _libraryItem('m2', 'movie', 'Two'), _libraryItem('m4', 'movie', 'Four')], // adds m4
          progress: {
            'movie:m1': {'item': _libraryItem('m1', 'movie', 'One'), 'positionMs': 1000, 'durationMs': 10000, 'updatedAt': 1},
            'movie:m2': {'item': _libraryItem('m2', 'movie', 'Two'), 'positionMs': 7000, 'durationMs': 10000, 'updatedAt': 3},
          },
        ),
      },
    );
    final merged = mergeSyncPayloads(base: base, local: local, remote: remote);
    final data = _dataOf(merged.payload);
    final pd = (data['profilesData'] as Map)['main'] as Map;
    expect((pd['library'] as List).cast<Map>().map((m) => m['id']).toList(), ['m1', 'm3', 'm4']);
    // m2 was removed locally but its progress was modified remotely → modification wins.
    expect((pd['progress'] as Map).keys.toSet(), {'movie:m1', 'movie:m2'});
    expect(((pd['progress'] as Map)['movie:m2'] as Map)['positionMs'], 7000);
    expect(((pd['progress'] as Map)['movie:m1'] as Map)['positionMs'], 4000);
    final intro = data['introMarkers'] as Map;
    expect((intro['series:a'] as Map)['startMs'], 2000);
    expect((intro['series:b'] as Map)['startMs'], 3000);
    expect(merged.conflicts, 0);

    final swapped = mergeSyncPayloads(base: base, local: remote, remote: local);
    expect(_canon(swapped.payload), _canon(merged.payload));
  });

  test('channel favourites use a three-way set merge and new profiles merge with their data', () {
    final base = _payload(
      profilesData: {
        'main': _profileData(favorites: ['a', 'b', 'c']),
      },
    );
    final local = _payload(
      profiles: [
        {'id': 'main', 'name': 'Main', 'createdAt': 0},
        {'id': 'kids', 'name': 'Kids', 'createdAt': 20},
      ],
      profilesData: {
        'main': _profileData(favorites: ['a', 'd']), // removed b, c; added d
        'kids': _profileData(favorites: ['k1'], settings: _settings(accent: 'violet')),
      },
    );
    final remote = _payload(
      profiles: [
        {'id': 'main', 'name': 'Main', 'createdAt': 0},
        {'id': 'guest', 'name': 'Guest', 'createdAt': 30},
      ],
      profilesData: {
        'main': _profileData(favorites: ['a', 'b', 'e']), // kept b, removed c, added e
        'guest': _profileData(favorites: ['g1']),
      },
    );
    final merged = mergeSyncPayloads(base: base, local: local, remote: remote);
    final data = _dataOf(merged.payload);
    final pd = data['profilesData'] as Map;
    // c removed by both; b removed locally but kept remotely → removed (remote unchanged); a kept; d/e added.
    expect((pd['main'] as Map)['channelFavorites'], ['a', 'd', 'e']);
    // Existing order is kept; newly added profiles from both sides are sorted by id.
    expect((data['profiles'] as List).cast<Map>().map((p) => p['id']).toList(), ['main', 'guest', 'kids']);
    expect((pd['kids'] as Map)['channelFavorites'], ['k1']);
    expect(((pd['kids'] as Map)['settings'] as Map)['accent'], 'violet');
    expect((pd['guest'] as Map)['channelFavorites'], ['g1']);

    final swapped = mergeSyncPayloads(base: base, local: remote, remote: local);
    expect(_canon(swapped.payload), _canon(merged.payload));
  });

  test('profiles and their data deleted on one side (untouched on the other) disappear', () {
    final base = _payload(
      profiles: [
        {'id': 'main', 'name': 'Main', 'createdAt': 0},
        {'id': 'temp', 'name': 'Temp', 'createdAt': 5},
      ],
      profilesData: {
        'main': _profileData(),
        'temp': _profileData(favorites: ['x']),
      },
    );
    final local = _payload(); // temp removed, main unchanged
    final remote = _payload(
      profiles: [
        {'id': 'main', 'name': 'Main', 'createdAt': 0},
        {'id': 'temp', 'name': 'Temp', 'createdAt': 5},
      ],
      profilesData: {
        'main': _profileData(favorites: ['y']),
        'temp': _profileData(favorites: ['x']),
      },
    );
    final merged = mergeSyncPayloads(base: base, local: local, remote: remote);
    final data = _dataOf(merged.payload);
    expect((data['profiles'] as List).cast<Map>().map((p) => p['id']).toList(), ['main']);
    expect((data['profilesData'] as Map).keys.toList(), ['main']);
    expect(((data['profilesData'] as Map)['main'] as Map)['channelFavorites'], ['y']);
    expect(merged.conflicts, 0);
  });

  test('both deleting the same item is not a conflict', () {
    final base = _payload(addons: [
      {'url': 'https://a', 'enabled': true},
      {'url': 'https://gone', 'enabled': true},
    ]);
    final local = _payload(addons: [
      {'url': 'https://a', 'enabled': true},
    ]);
    final remote = _payload(addons: [
      {'url': 'https://a', 'enabled': true},
    ]);
    final merged = mergeSyncPayloads(base: base, local: local, remote: remote);
    expect(merged.conflicts, 0);
    expect((_dataOf(merged.payload)['addons'] as List), hasLength(1));
  });
}
