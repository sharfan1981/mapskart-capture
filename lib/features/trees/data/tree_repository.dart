import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/features/trees/data/photo_storage.dart';
import 'package:mapskart_capture/features/trees/data/tag_counter.dart';
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:uuid/uuid.dart';

/// The only route a tree record reaches storage: persist first, then emit.
class TreeRepository {
  TreeRepository(this._store, this._clock, this._tags)
    : _records = _store.readAll();

  final TreeStore _store;
  final Clock _clock;
  final TagCounter _tags;
  List<TreeRecord> _records;
  final _changes = StreamController<List<TreeRecord>>.broadcast();

  /// Writes run one at a time, each starting from the records the previous
  /// one left, so a sync marking records can't undo an edit saved meanwhile.
  Future<void> _lastWrite = Future.value();

  Future<T> _serial<T>(Future<T> Function() write) {
    final result = _lastWrite.then((_) => write());
    _lastWrite = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Drafts from [newDraft] not saved yet: id → the number of their
  /// generated tag. The counter is raised on first save, so an abandoned
  /// draft doesn't burn a number.
  final _unsavedNumbers = <String, ({Membership project, int n})>{};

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

  /// A fresh, unsaved draft in [project] with the next tag number.
  TreeRecord newDraft({
    required HeightMethod heightMethod,
    required Membership project,
    required String collectorId,
  }) {
    final now = _clock.now();
    final n = nextTagNumber(project);
    final draft = TreeRecord(
      id: const Uuid().v4(),
      tag: TagCounter.format(project, n),
      createdAt: now,
      updatedAt: now,
      height: HeightReading(method: heightMethod),
      projectId: project.projectId,
      collectorId: collectorId,
    );
    _unsavedNumbers[draft.id] = (project: project, n: n);
    return draft;
  }

  /// `max(counter, highest local tag in [project]'s series) + 1`. Other
  /// projects and typed tags don't count.
  int nextTagNumber(Membership project) {
    var highest = _tags.highWater(project.projectId);
    for (final r in _records) {
      if (r.projectId != project.projectId) continue;
      final n = TagCounter.numberOf(project, r.tag);
      if (n != null) highest = math.max(highest, n);
    }
    return highest + 1;
  }

  /// Saves [record] with [status]; marks it as needing sync.
  Future<Result<TreeRecord, PersistFailure>> put(
    TreeRecord record, {
    required RecordStatus status,
  }) => _serial(() async {
    final result = await _save(record, status: status);
    if (result case Ok(:final value)) await _raiseCounterFor(value);
    return result;
  });

  /// Gives record [id] the next number in [project]'s series (the
  /// [newDraft] rule) and raises the counter to it, but only when the
  /// record is still the version uploaded at [sentUpdatedAt]. Checked and
  /// written in one queued step, so an edit saved meanwhile always wins.
  /// Returns the renamed record, or null when it was left alone.
  Future<Result<TreeRecord?, PersistFailure>> renumberIfUnchanged(
    String id,
    DateTime sentUpdatedAt,
    Membership project,
  ) => _serial(() async {
    final current = byId(id);
    if (current == null || !current.updatedAt.isAtSameMomentAs(sentUpdatedAt)) {
      return const Ok(null);
    }
    final n = nextTagNumber(project);
    final renamed = TreeRecord.fromJson({
      ...current.toJson(),
      'tag': TagCounter.format(project, n),
    });
    final result = await _save(renamed, status: current.status);
    switch (result) {
      case Ok(:final value):
        await _tags.raiseTo(project.projectId, n);
        return Ok(value);
      case Err(:final failure):
        return Err(failure);
    }
  });

  /// Only call inside [_serial].
  Future<Result<TreeRecord, PersistFailure>> _save(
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

  /// Replaces every record at once (used to adopt old records).
  Future<Result<void, PersistFailure>> replaceAll(List<TreeRecord> records) =>
      _serial(() async {
        final next = [...records];
        final result = await _store.writeAll(next);
        if (result case Ok()) {
          _records = next;
          _changes.add(all);
        }
        return result;
      });

  /// Removes record [id] (nothing to do when it isn't stored). The tag
  /// counter is left as it is, so the deleted tree's number is not reused.
  Future<Result<void, PersistFailure>> delete(String id) => _serial(() async {
    _unsavedNumbers.remove(id);
    if (byId(id) == null) return const Ok(null);
    final next = [
      for (final r in _records)
        if (r.id != id) r,
    ];
    final result = await _store.writeAll(next);
    if (result case Ok()) {
      _records = next;
      _changes.add(all);
    }
    return result;
  });

  Future<void> _raiseCounterFor(TreeRecord saved) async {
    final pending = _unsavedNumbers.remove(saved.id);
    if (pending == null) return;
    // A typed tag replaced the generated one: its number is not used.
    if (saved.tag != TagCounter.format(pending.project, pending.n)) return;
    await _tags.raiseTo(pending.project.projectId, pending.n);
  }

  /// Marks the given records as synced (called after a successful upload).
  ///
  /// With [versions] (id → the `updatedAt` that was uploaded), a record
  /// edited since then is left unsynced, so the edit is uploaded next time.
  Future<Result<void, PersistFailure>> markSynced(
    Set<String> ids, {
    Map<String, DateTime>? versions,
  }) => _serial(() async {
    bool uploaded(TreeRecord r) {
      if (!ids.contains(r.id)) return false;
      final sent = versions?[r.id];
      return versions == null ||
          (sent != null && r.updatedAt.isAtSameMomentAs(sent));
    }

    final next = [
      for (final r in _records)
        if (uploaded(r)) r.copyWith(synced: true) else r,
    ];
    final result = await _store.writeAll(next);
    if (result case Ok()) {
      _records = next;
      _changes.add(all);
    }
    return result;
  });

  Future<void> dispose() => _changes.close();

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
    ref.watch(tagCounterProvider),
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
