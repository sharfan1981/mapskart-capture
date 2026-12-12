import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/features/trees/data/photo_storage.dart';
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';

/// The only route a tree record reaches storage: persist first, then emit.
class TreeRepository {
  TreeRepository(this._store, this._clock) : _records = _store.readAll();

  final TreeStore _store;
  final Clock _clock;
  List<TreeRecord> _records;
  final _changes = StreamController<List<TreeRecord>>.broadcast();
  final _random = math.Random();

  /// Newest first.
  List<TreeRecord> get all => List.unmodifiable(_sorted(_records));

  Stream<List<TreeRecord>> watchAll() async* {
    yield all;
    yield* _changes.stream;
  }

  TreeRecord? byId(String id) {
    for (final r in _records) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// A fresh, unsaved draft with the next tree number.
  TreeRecord newDraft({required HeightMethod heightMethod}) {
    final now = _clock.now();
    final next =
        _records.fold<int>(0, (m, r) => math.max(m, _tagNumber(r.tag))) + 1;
    return TreeRecord(
      id: '${now.microsecondsSinceEpoch}-${_random.nextInt(0x7fffffff)}',
      tag: 'T-${next.toString().padLeft(5, '0')}',
      createdAt: now,
      updatedAt: now,
      height: HeightReading(method: heightMethod),
    );
  }

  /// Saves [record] with [status]; marks it as needing sync.
  Future<Result<TreeRecord, PersistFailure>> put(
    TreeRecord record, {
    required RecordStatus status,
  }) async {
    final saved = record.copyWith(
      status: status,
      synced: false,
      updatedAt: _clock.now(),
    );
    final next = [
      for (final r in _records)
        if (r.id != saved.id) r,
      saved,
    ];
    final result = await _store.writeAll(next);
    switch (result) {
      case Ok():
        _records = next;
        _changes.add(all);
        return Ok(saved);
      case Err(:final failure):
        return Err(failure);
    }
  }

  /// Marks the given records as synced (called after a successful upload).
  Future<Result<void, PersistFailure>> markSynced(Set<String> ids) async {
    final next = [
      for (final r in _records)
        if (ids.contains(r.id)) r.copyWith(synced: true) else r,
    ];
    final result = await _store.writeAll(next);
    if (result case Ok()) {
      _records = next;
      _changes.add(all);
    }
    return result;
  }

  Future<void> dispose() => _changes.close();

  static int _tagNumber(String tag) =>
      int.tryParse(tag.replaceFirst('T-', '')) ?? 0;

  static List<TreeRecord> _sorted(List<TreeRecord> list) =>
      [...list]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}

final photoStorageProvider = Provider<PhotoStorage>(
  (ref) => createPhotoStorage(),
);

final treeRepositoryProvider = Provider<TreeRepository>((ref) {
  final repo = TreeRepository(
    PrefsTreeStore(ref.watch(sharedPreferencesProvider)),
    ref.watch(clockProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
});

/// Every record, newest first; re-emits after each write.
final treesProvider = StreamProvider<List<TreeRecord>>(
  (ref) => ref.watch(treeRepositoryProvider).watchAll(),
);

/// Photo bytes by key, cached while watched.
final FutureProviderFamily<Uint8List?, String> photoBytesProvider =
    FutureProvider.family<Uint8List?, String>(
      (ref, key) => ref.watch(photoStorageProvider).load(key),
    );
