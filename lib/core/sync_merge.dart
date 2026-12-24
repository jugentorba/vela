import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;

/// Result of a three-way merge of sync payloads.
class SyncMergeResult {
  /// The merged v2 payload (`{version: 2, data: {...}}`).
  final Map<String, dynamic> payload;

  /// Number of items/fields that were changed differently on both sides and
  /// resolved by a deterministic tie-break (or modification over deletion).
  final int conflicts;

  const SyncMergeResult({required this.payload, required this.conflicts});
}

class _Absent {
  const _Absent();
}

const _absent = _Absent();

/// Canonical JSON with object keys sorted recursively. Used for content
/// hashing and conflict tie-breaks so that every device computes the same
/// result regardless of map insertion order or which side is "local".
Object? canonicalizeJson(Object? value) {
  if (value is Map) {
    final keys = value.keys.map((k) => k.toString()).toList()..sort();
    return <String, dynamic>{for (final k in keys) k: canonicalizeJson(value[k])};
  }
  if (value is List) return value.map(canonicalizeJson).toList();
  return value;
}

String canonicalJson(Object? value) => jsonEncode(canonicalizeJson(value));

/// Content hash of a sync payload (order-independent).
String syncPayloadHash(String payloadJson) =>
    crypto.sha256.convert(utf8.encode(canonicalJson(jsonDecode(payloadJson)))).toString();

/// Three-way merge of encrypted-sync payloads (v2 structure).
///
/// [base] is the last payload both devices agreed on (common ancestor),
/// [local] is this device's current payload and [remote] is the payload pulled
/// from the sync server. The merge is **symmetric** in local/remote: conflicts
/// resolve to the same value no matter which device runs the merge, and items
/// are matched by stable keys:
///
/// - addons (`url`), playlists (`url`), xtream accounts (`server|username`),
///   media servers (`id`), profiles (`id`) and settings fields merge per field;
///   adding, editing, toggling and deleting different items merges cleanly.
/// - libraries (media `type:id`), watch progress, intro markers and per-profile
///   data merge per item (whole-object atomic for correlated fields).
/// - profile PINs are treated as one atomic group (salt + hash + iterations).
/// - channel favourites merge as a three-way set.
/// - When both sides changed the same thing differently: a modification wins
///   over a deletion; two different modifications are resolved by comparing
///   canonical JSON (larger wins) and counted as a conflict.
SyncMergeResult mergeSyncPayloads({
  required Map<String, dynamic> base,
  required Map<String, dynamic> local,
  required Map<String, dynamic> remote,
}) {
  final merger = _SyncMerger();
  final payload = merger.mergePayloads(base, local, remote);
  return SyncMergeResult(payload: payload, conflicts: merger.conflicts);
}

class _SyncMerger {
  int conflicts = 0;

  static const _pinKeys = ['pinSalt', 'pinHash', 'pinIterations'];

  bool _same(Object? a, Object? b) {
    if (identical(a, _absent) || identical(b, _absent)) return identical(a, b);
    return canonicalJson(a) == canonicalJson(b);
  }

  Object? _tieBreak(Object? local, Object? remote) {
    if (identical(local, _absent)) return remote;
    if (identical(remote, _absent)) return local;
    return canonicalJson(local).compareTo(canonicalJson(remote)) >= 0 ? local : remote;
  }

  /// Generic three-way value merge. Absent values are represented by
  /// [_absent]; a modification beats a deletion; two different modifications
  /// are resolved deterministically and counted as one conflict.
  Object? mergeValue(Object? base, Object? local, Object? remote) {
    if (_same(local, remote)) return local;
    if (_same(local, base)) return remote;
    if (_same(remote, base)) return local;
    conflicts++;
    final localGone = identical(local, _absent);
    final remoteGone = identical(remote, _absent);
    if (localGone != remoteGone) return localGone ? remote : local;
    return _tieBreak(local, remote);
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map) return value.map((k, v) => MapEntry(k.toString(), v));
    return <String, dynamic>{};
  }

  Map<String, dynamic>? _asMapOrNull(Object? value) => value is Map ? value.map((k, v) => MapEntry(k.toString(), v)) : null;

  Map<String, dynamic> _without(Map<String, dynamic> source, List<String> keys) =>
      <String, dynamic>{for (final e in source.entries) if (!keys.contains(e.key)) e.key: e.value};

  Map<String, dynamic> _sub(Map<String, dynamic> source, List<String> keys) =>
      <String, dynamic>{for (final k in keys) if (source.containsKey(k)) k: source[k]};

  /// Three-way merge of a JSON object field by field.
  Map<String, dynamic> mergeFields(Map<String, dynamic>? base, Map<String, dynamic> local, Map<String, dynamic> remote) {
    final b = base ?? const <String, dynamic>{};
    final keys = <String>{...b.keys, ...local.keys, ...remote.keys}.toList()..sort();
    final out = <String, dynamic>{};
    for (final k in keys) {
      final bv = b.containsKey(k) ? b[k] : _absent;
      final lv = local.containsKey(k) ? local[k] : _absent;
      final rv = remote.containsKey(k) ? remote[k] : _absent;
      final merged = mergeValue(bv, lv, rv);
      if (!identical(merged, _absent)) out[k] = merged;
    }
    return out;
  }

  /// Profiles merge field by field except the PIN fields, which are
  /// correlated (salt + hash + iterations) and therefore merged as one unit.
  Map<String, dynamic> _mergeProfile(Map<String, dynamic>? base, Map<String, dynamic> local, Map<String, dynamic> remote) {
    final b = base ?? const <String, dynamic>{};
    final merged = mergeFields(_without(b, _pinKeys), _without(local, _pinKeys), _without(remote, _pinKeys));
    final bPin = _sub(b, _pinKeys);
    final lPin = _sub(local, _pinKeys);
    final rPin = _sub(remote, _pinKeys);
    final pin = mergeValue(
      bPin.isEmpty ? _absent : bPin,
      lPin.isEmpty ? _absent : lPin,
      rPin.isEmpty ? _absent : rPin,
    );
    if (pin is Map) {
      pin.forEach((k, v) => merged[k.toString()] = v);
    }
    return merged;
  }

  /// Atomic item merge (whole object wins/loses): libraries, progress entries
  /// and intro markers have correlated fields and must never be mixed.
  Map<String, dynamic>? _mergeAtomic(Map<String, dynamic>? base, Map<String, dynamic> local, Map<String, dynamic> remote) {
    if (_same(local, remote)) return local;
    if (base != null && _same(local, base)) return remote;
    if (base != null && _same(remote, base)) return local;
    conflicts++;
    final winner = _tieBreak(local, remote);
    return winner is Map ? _asMap(winner) : local;
  }

  Map<String, dynamic> _indexEntities(List<dynamic>? list, String Function(Map<String, dynamic>) keyOf) {
    final out = <String, Map<String, dynamic>>{};
    if (list == null) return out;
    for (final item in list) {
      if (item is! Map) continue;
      final map = _asMap(item);
      final key = keyOf(map);
      if (key.isEmpty) continue;
      out.putIfAbsent(key, () => map);
    }
    return out;
  }

  List<String> _orderedKeys(Map<String, dynamic> base, Map<String, dynamic> local, Map<String, dynamic> remote) {
    final keys = <String>[...base.keys];
    final extras = <String>{...local.keys, ...remote.keys}..removeAll(base.keys);
    keys.addAll(extras.toList()..sort());
    return keys;
  }

  List<dynamic> _mergeEntityList(
    List<dynamic>? baseList,
    List<dynamic>? localList,
    List<dynamic>? remoteList, {
    required String Function(Map<String, dynamic>) keyOf,
    required Map<String, dynamic>? Function(Map<String, dynamic>? base, Map<String, dynamic> local, Map<String, dynamic> remote) mergeItem,
  }) {
    final base = _indexEntities(baseList, keyOf);
    final local = _indexEntities(localList, keyOf);
    final remote = _indexEntities(remoteList, keyOf);
    final out = <dynamic>[];
    for (final key in _orderedKeys(base, local, remote)) {
      final b = base[key];
      final l = local[key];
      final r = remote[key];
      Map<String, dynamic>? merged;
      if (l == null && r == null) {
        merged = null;
      } else if (l != null && r != null) {
        merged = mergeItem(b, l, r);
      } else {
        final present = l ?? r!;
        if (b == null) {
          merged = present;
        } else if (_same(present, b)) {
          merged = null; // deleted on one side, untouched on the other
        } else {
          conflicts++;
          merged = present; // modification beats deletion
        }
      }
      if (merged != null) out.add(merged);
    }
    return out;
  }

  Map<String, dynamic> _mergeKeyedMap(
    Map<String, dynamic>? baseMap,
    Map<String, dynamic>? localMap,
    Map<String, dynamic>? remoteMap, {
    required Map<String, dynamic>? Function(Map<String, dynamic>? base, Map<String, dynamic> local, Map<String, dynamic> remote) mergeItem,
  }) {
    final base = <String, Map<String, dynamic>>{for (final e in _indexByKey(baseMap).entries) e.key: _asMap(e.value)};
    final local = <String, Map<String, dynamic>>{for (final e in _indexByKey(localMap).entries) e.key: _asMap(e.value)};
    final remote = <String, Map<String, dynamic>>{for (final e in _indexByKey(remoteMap).entries) e.key: _asMap(e.value)};
    final out = <String, dynamic>{};
    for (final key in _orderedKeys(base, local, remote)) {
      final b = base[key];
      final l = local[key];
      final r = remote[key];
      Map<String, dynamic>? merged;
      if (l == null && r == null) {
        merged = null;
      } else if (l != null && r != null) {
        merged = mergeItem(b, l, r);
      } else {
        final present = l ?? r!;
        if (b == null) {
          merged = present;
        } else if (_same(present, b)) {
          merged = null;
        } else {
          conflicts++;
          merged = present;
        }
      }
      if (merged != null) out[key] = merged;
    }
    return out;
  }

  Map<String, dynamic> _indexByKey(Map<dynamic, dynamic>? map) {
    final out = <String, dynamic>{};
    if (map == null) return out;
    for (final e in map.entries) {
      final key = e.key.toString();
      if (key.isEmpty) continue;
      out.putIfAbsent(key, () => e.value);
    }
    return out;
  }

  /// Three-way set merge for flat string lists (channel favourites).
  List<dynamic> _mergeStringSet(List<dynamic>? baseList, List<dynamic>? localList, List<dynamic>? remoteList) {
    List<String> norm(List<dynamic>? list) => [if (list != null) for (final v in list) v.toString()];
    final base = norm(baseList);
    final local = norm(localList);
    final remote = norm(remoteList);
    final baseSet = base.toSet();
    final localSet = local.toSet();
    final remoteSet = remote.toSet();
    final all = <String>{...baseSet, ...localSet, ...remoteSet};
    final kept = <String>{};
    for (final key in all) {
      final inB = baseSet.contains(key);
      final inL = localSet.contains(key);
      final inR = remoteSet.contains(key);
      if (inL == inR) {
        if (inL) kept.add(key);
      } else if (inL == inB) {
        if (inR) kept.add(key);
      } else if (inR == inB) {
        if (inL) kept.add(key);
      }
    }
    final newKeys = kept.difference(baseSet).toList()..sort();
    return <dynamic>[...base.where(kept.contains), ...newKeys];
  }

  /// Playlists are keyed by URL; local imported playlists (which may have an
  /// empty URL in older snapshots) use a stable name + content hash key.
  String _playlistKey(Map<String, dynamic> item) {
    final url = (item['url'] ?? '').toString().trim();
    if (url.isNotEmpty) return url;
    final content = (item['content'] ?? '').toString();
    final digest = crypto.sha256.convert(utf8.encode(content)).toString();
    return 'local:${(item['name'] ?? '').toString()}:${digest.substring(0, 16)}';
  }

  String _mediaKey(Map<String, dynamic> item) {
    final type = (item['type'] ?? 'movie').toString();
    final id = (item['id'] ?? '').toString();
    return id.isEmpty ? '' : '$type:$id';
  }

  Map<String, dynamic> _mergeProfileData(Map<String, dynamic>? base, Map<String, dynamic> local, Map<String, dynamic> remote) {
    final out = <String, dynamic>{};
    final handled = <String>{'library', 'progress', 'settings', 'channelFavorites'};
    out['library'] = _mergeEntityList(base?['library'] as List?, local['library'] as List?, remote['library'] as List?, keyOf: _mediaKey, mergeItem: _mergeAtomic);
    out['progress'] = _mergeKeyedMap(
      _asMapOrNull(base?['progress']),
      _asMapOrNull(local['progress']),
      _asMapOrNull(remote['progress']),
      mergeItem: _mergeAtomic,
    );
    out['settings'] = mergeFields(_asMapOrNull(base?['settings']), _asMap(local['settings']), _asMap(remote['settings']));
    out['channelFavorites'] = _mergeStringSet(base?['channelFavorites'] as List?, local['channelFavorites'] as List?, remote['channelFavorites'] as List?);
    final otherKeys = <String>{
      ..._asMap(base).keys,
      ..._asMap(local).keys,
      ..._asMap(remote).keys,
    }.difference(handled).toList()..sort();
    for (final key in otherKeys) {
      final b = _asMap(base);
      final merged = mergeValue(
        b.containsKey(key) ? b[key] : _absent,
        local.containsKey(key) ? local[key] : _absent,
        remote.containsKey(key) ? remote[key] : _absent,
      );
      if (!identical(merged, _absent)) out[key] = merged;
    }
    return out;
  }

  Map<String, dynamic> mergePayloads(Map<String, dynamic> base, Map<String, dynamic> local, Map<String, dynamic> remote) {
    final baseData = _asMap(base['data']);
    final localData = _asMap(local['data']);
    final remoteData = _asMap(remote['data']);

    final mergedProfiles = _mergeEntityList(
      baseData['profiles'] as List?,
      localData['profiles'] as List?,
      remoteData['profiles'] as List?,
      keyOf: (m) => (m['id'] ?? '').toString(),
      mergeItem: _mergeProfile,
    );

    final basePd = _indexByKey(_asMapOrNull(baseData['profilesData']));
    final localPd = _indexByKey(_asMapOrNull(localData['profilesData']));
    final remotePd = _indexByKey(_asMapOrNull(remoteData['profilesData']));
    final profileIds = <String>[for (final p in mergedProfiles) if (p is Map) (p['id'] ?? '').toString()];
    final mergedPd = <String, dynamic>{};
    for (final id in profileIds) {
      if (id.isEmpty) continue;
      final b = _asMapOrNull(basePd[id]);
      final l = _asMapOrNull(localPd[id]);
      final r = _asMapOrNull(remotePd[id]);
      Map<String, dynamic>? merged;
      if (l != null && r != null) {
        merged = _mergeProfileData(b, l, r);
      } else if (l != null || r != null) {
        final present = l ?? r!;
        if (b == null) {
          merged = present;
        } else if (_same(present, b)) {
          merged = null;
        } else {
          conflicts++;
          merged = present;
        }
      }
      if (merged != null) mergedPd[id] = merged;
    }

    final mergedData = <String, dynamic>{
      'addons': _mergeEntityList(baseData['addons'] as List?, localData['addons'] as List?, remoteData['addons'] as List?, keyOf: (m) => (m['url'] ?? '').toString(), mergeItem: mergeFields),
      'playlists': _mergeEntityList(baseData['playlists'] as List?, localData['playlists'] as List?, remoteData['playlists'] as List?, keyOf: _playlistKey, mergeItem: mergeFields),
      'xtreamAccounts': _mergeEntityList(baseData['xtreamAccounts'] as List?, localData['xtreamAccounts'] as List?, remoteData['xtreamAccounts'] as List?, keyOf: (m) => '${m['server'] ?? ''}|${m['username'] ?? ''}', mergeItem: mergeFields),
      'introMarkers': _mergeKeyedMap(_asMapOrNull(baseData['introMarkers']), _asMapOrNull(localData['introMarkers']), _asMapOrNull(remoteData['introMarkers']), mergeItem: _mergeAtomic),
      'mediaServers': _mergeEntityList(baseData['mediaServers'] as List?, localData['mediaServers'] as List?, remoteData['mediaServers'] as List?, keyOf: (m) => (m['id'] ?? '').toString(), mergeItem: mergeFields),
      'onboarded': mergeValue(
            baseData.containsKey('onboarded') ? baseData['onboarded'] : _absent,
            localData.containsKey('onboarded') ? localData['onboarded'] : _absent,
            remoteData.containsKey('onboarded') ? remoteData['onboarded'] : _absent,
          ) ==
          true,
      'profiles': mergedProfiles,
      'profilesData': mergedPd,
    };

    final handledData = <String>{'addons', 'playlists', 'xtreamAccounts', 'introMarkers', 'mediaServers', 'onboarded', 'profiles', 'profilesData'};
    final extraKeys = <String>{...baseData.keys, ...localData.keys, ...remoteData.keys}.difference(handledData).toList()..sort();
    for (final key in extraKeys) {
      final merged = mergeValue(
        baseData.containsKey(key) ? baseData[key] : _absent,
        localData.containsKey(key) ? localData[key] : _absent,
        remoteData.containsKey(key) ? remoteData[key] : _absent,
      );
      if (!identical(merged, _absent)) mergedData[key] = merged;
    }

    return <String, dynamic>{'version': 2, 'data': mergedData};
  }
}
