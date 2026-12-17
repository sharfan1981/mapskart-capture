import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/capture/services/camera_service.dart';
import 'package:mapskart_capture/features/capture/services/location_service.dart';
import 'package:mapskart_capture/features/reviews/review_store.dart';
import 'package:mapskart_capture/features/settings/data/settings_repository.dart';
import 'package:mapskart_capture/features/sync/sync_ledger.dart';
import 'package:mapskart_capture/features/sync/sync_service.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_core/mapskart_core.dart';

enum SaveOutcome { saved, blocked, failed }

/// How [CaptureNotifier.delete] ended. `refused`: a sync is running, or the
/// server has the tree.
enum DeleteOutcome { deleted, refused, failed }

/// Storage key of one photo shot: `<treeId>-<kind>-<millisecondsSinceEpoch>`.
String photoKey(String treeId, PhotoKind kind, DateTime at) =>
    '$treeId-${kind.name}-${at.millisecondsSinceEpoch}';

/// ViewModel for the five capture steps: owns the record being edited.
/// Null when no capture is open.
class CaptureNotifier extends Notifier<TreeRecord?> {
  TreeRepository get _repo => ref.read(treeRepositoryProvider);

  /// True while the open record is a draft (shown as "New tree").
  bool get isNew => state?.status == RecordStatus.draft;

  @override
  TreeRecord? build() => null;

  /// Opens a new draft in the active project, stamped with the user.
  /// Does nothing before a project is chosen (the router prevents that).
  void startNew() {
    final session = ref.read(sessionProvider);
    final project = session?.active;
    if (session == null || project == null) return;
    state = _repo.newDraft(
      heightMethod: ref.read(settingsProvider).defaultHeightMethod,
      project: project,
      collectorId: session.userId,
    );
  }

  /// Opens a saved record for editing. False if it no longer exists.
  bool open(String id) {
    final record = _repo.byId(id);
    state = record;
    return record != null;
  }

  void close() => state = null;

  /// Deletes the open record from this phone: the stored record (if it was
  /// saved), its photo files and its sync ledger entry, then closes the
  /// capture. Only for a tree the server has never received
  /// ([serverHasTree]). No sync runs while it deletes, so the tree can't be
  /// sent meanwhile; while one is running it is [DeleteOutcome.refused].
  /// When the record can't be removed nothing else is touched.
  Future<DeleteOutcome> delete() async {
    final current = state;
    if (current == null) return DeleteOutcome.refused;
    final outcome = await ref
        .read(syncStatusProvider.notifier)
        .whileNotSyncing(() => _delete(current));
    return outcome ?? DeleteOutcome.refused;
  }

  /// Only call under [SyncStatusNotifier.whileNotSyncing].
  Future<DeleteOutcome> _delete(TreeRecord current) async {
    final ledger = ref.read(syncLedgerProvider);
    if (serverHasTree(current, ledger, ref.read(reviewStoreProvider))) {
      return DeleteOutcome.refused;
    }
    final stored = _repo.byId(current.id);
    final removed = await _repo.delete(current.id);
    if (removed is Err) return DeleteOutcome.failed;
    final photos = ref.read(photoStorageProvider);
    // The stored version's photos too: a retake not saved yet has a new key.
    for (final key in {...current.photos.values, ...?stored?.photos.values}) {
      await photos.delete(key);
      ref.invalidate(photoBytesProvider(key));
    }
    await ledger.clear(current.id);
    close();
    return DeleteOutcome.deleted;
  }

  /// Applies an in-memory edit. Persisted by [persistProgress] or [save].
  void edit(TreeRecord Function(TreeRecord) change) {
    final current = state;
    if (current != null) state = change(current);
  }

  /// Takes a photo of [kind]. Returns null on success or cancel.
  Future<Failure?> takePhoto(PhotoKind kind) async {
    final current = state;
    if (current == null) return null;
    final shot = await ref.read(cameraServiceProvider).takePhoto();
    switch (shot) {
      case Err(:final failure):
        return failure;
      case Ok(value: null):
        return null;
      case Ok(:final value?):
        // A new key per shot: the sync ledger skips keys it already sent, so
        // a retake must not reuse the old one.
        final key = photoKey(current.id, kind, ref.read(clockProvider).now());
        final stored = await ref.read(photoStorageProvider).save(value, key);
        switch (stored) {
          case Err(:final failure):
            return failure;
          case Ok():
            ref.invalidate(photoBytesProvider(key));
            // Marks made on the old photo no longer match the new one.
            edit(
              (r) => r.copyWith(
                photos: {...r.photos, kind: key},
                photoMeasures: {
                  for (final e in r.photoMeasures.entries)
                    if (e.value.photo != kind) e.key: e.value,
                },
              ),
            );
            return null;
        }
    }
  }

  /// Takes a GPS fix to the project's required accuracy.
  Future<LocationFailure?> takeGpsFix() async {
    final result = await ref
        .read(locationServiceProvider)
        .takeFix(
          targetAccuracyMeters: ref
              .read(settingsProvider)
              .requiredGpsAccuracyMeters,
        );
    switch (result) {
      case Ok(:final value):
        edit((r) => r.copyWith(gps: value));
        return null;
      case Err(:final failure):
        return failure;
    }
  }

  /// Saves progress between steps, keeping the record's current status.
  Future<bool> persistProgress() async {
    final current = state;
    if (current == null) return false;
    final result = await _repo.put(current, status: current.status);
    if (result case Ok(:final value)) state = value;
    return result is Ok;
  }

  /// Saves as a draft, or as finished if checks pass (or saving isn't
  /// blocked on failures).
  Future<SaveOutcome> save({required bool asDraft}) async {
    final current = state;
    if (current == null) return SaveOutcome.failed;
    final settings = ref.read(settingsProvider);
    if (!asDraft && settings.blockSaveUntilPass) {
      final checks = runQc(
        current,
        requiredGpsMeters: settings.requiredGpsAccuracyMeters,
      );
      if (checks.hasFailures) return SaveOutcome.blocked;
    }
    final result = await _repo.put(
      current,
      status: asDraft ? RecordStatus.draft : RecordStatus.saved,
    );
    switch (result) {
      case Ok(:final value):
        state = value;
        return SaveOutcome.saved;
      case Err():
        return SaveOutcome.failed;
    }
  }
}

final captureProvider = NotifierProvider<CaptureNotifier, TreeRecord?>(
  CaptureNotifier.new,
);

/// QC results for the open record, derived on read.
final captureChecksProvider = Provider<List<QcCheck>>((ref) {
  final record = ref.watch(captureProvider);
  if (record == null) return const [];
  return runQc(
    record,
    requiredGpsMeters: ref.watch(
      settingsProvider.select((s) => s.requiredGpsAccuracyMeters),
    ),
  );
});
