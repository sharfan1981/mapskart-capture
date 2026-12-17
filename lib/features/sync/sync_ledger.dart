import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/features/reviews/review_store.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What sync has confirmed so far for each record: the photos the server
/// has, and the server's last rejection while one applies. Kept in prefs
/// (`sync.ledger.v1`), so a killed app doesn't upload photos twice, and a
/// record sent back and fixed doesn't upload unchanged photos again. Photo
/// entries stay after the record is accepted; a retaken photo has a new
/// key, so it still goes. `accepted` is set once `sync_push` accepts the
/// record and stays (the server keeps the tree, even if it is edited
/// later); only [clear] removes it.
///
/// Shape: `{treeId: {photos: {kind: photoKey}, rejection, rejectedAt,
/// accepted}}`.
class SyncLedger {
  SyncLedger(this._prefs) : _trees = _read(_prefs);

  static const _key = 'sync.ledger.v1';

  final SharedPreferences _prefs;
  final Map<String, Map<String, Object?>> _trees;

  static Map<String, Map<String, Object?>> _read(SharedPreferences prefs) {
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    try {
      return {
        for (final MapEntry(:key, :value) in (jsonDecode(raw) as Map).entries)
          key as String: (value as Map).cast<String, Object?>(),
      };
    } on Object {
      // Losing the ledger costs re-uploads and the `accepted` marks (which
      // guard deletion; sync backfills them for synced records).
      return {};
    }
  }

  final _changes = StreamController<void>.broadcast();

  /// Fires after every change.
  Stream<void> get changes => _changes.stream;

  Future<void> _write() async {
    await _prefs.setString(_key, jsonEncode(_trees));
    _changes.add(null);
  }

  Map<String, Object?> _entry(String treeId) =>
      _trees.putIfAbsent(treeId, () => {});

  /// Whether the server has the photo stored under [photoKey]. A retaken
  /// photo has a new key, so it is uploaded again.
  bool photoUploaded(String treeId, PhotoKind kind, String photoKey) {
    final photos = _trees[treeId]?['photos'];
    return photos is Map && photos[kind.name] == photoKey;
  }

  Future<void> markPhotoUploaded(
    String treeId,
    PhotoKind kind,
    String photoKey,
  ) async {
    final entry = _entry(treeId);
    final photos = (entry['photos'] as Map?)?.cast<String, Object?>() ?? {};
    entry['photos'] = {...photos, kind.name: photoKey};
    await _write();
  }

  /// The server's rejection code, or null.
  String? rejection(String treeId) => _trees[treeId]?['rejection'] as String?;

  /// The record's `updatedAt` when it was rejected.
  DateTime? rejectedAt(String treeId) {
    final raw = _trees[treeId]?['rejectedAt'];
    return raw is String ? DateTime.tryParse(raw) : null;
  }

  /// [r]'s rejection code while it still applies: [r] is unsynced and
  /// not edited since the server refused it. Null otherwise.
  String? activeRejection(TreeRecord r) {
    final code = rejection(r.id);
    final at = rejectedAt(r.id);
    if (code == null || at == null || r.synced) return null;
    return at.isAtSameMomentAs(r.updatedAt) ? code : null;
  }

  Future<void> markRejected(
    String treeId,
    String code,
    DateTime updatedAt,
  ) async {
    _entry(treeId)
      ..['rejection'] = code
      ..['rejectedAt'] = updatedAt.toUtc().toIso8601String();
    await _write();
  }

  /// Whether the server has accepted [treeId] at least once.
  bool accepted(String treeId) => _trees[treeId]?['accepted'] == true;

  Future<void> markAccepted(String treeId) async {
    final entry = _entry(treeId);
    if (entry['accepted'] == true) return;
    entry['accepted'] = true;
    await _write();
  }

  /// Forgets [treeId]'s rejection (after the server accepted it), keeping
  /// its uploaded photos.
  Future<void> clearRejection(String treeId) async {
    final entry = _trees[treeId];
    if (entry == null) return;
    final had = entry.remove('rejection') != null;
    if (entry.remove('rejectedAt') != null || had) await _write();
  }

  /// Forgets everything about [treeId].
  Future<void> clear(String treeId) async {
    if (_trees.remove(treeId) != null) await _write();
  }
}

/// Whether the server has [r]: accepted by a push ([SyncLedger.accepted]),
/// or, for trees accepted before that mark existed, synced or reviewed. A
/// tree the server has is never deleted on the phone.
bool serverHasTree(TreeRecord r, SyncLedger ledger, ReviewStore reviews) =>
    ledger.accepted(r.id) || r.synced || reviews.latest(r.id) != null;

final syncLedgerProvider = Provider<SyncLedger>(
  (ref) => SyncLedger(ref.watch(sharedPreferencesProvider)),
);

/// Counts ledger changes, so views that read the ledger can watch it.
final syncLedgerRevisionProvider = StreamProvider<int>((ref) async* {
  var revision = 0;
  yield revision;
  await for (final _ in ref.watch(syncLedgerProvider).changes) {
    yield ++revision;
  }
});
