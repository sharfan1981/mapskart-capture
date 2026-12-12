import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';

class SyncFailure extends Failure {
  const SyncFailure(super.code, {super.cause});
}

/// Uploads saved records to the Mapskart server.
abstract interface class SyncService {
  /// Returns the ids the server accepted.
  Future<Result<Set<String>, SyncFailure>> push(List<TreeRecord> records);
}

/// No server is configured yet, so every push reports that honestly and
/// records stay queued on the device.
class UnconfiguredSyncService implements SyncService {
  const UnconfiguredSyncService();

  @override
  Future<Result<Set<String>, SyncFailure>> push(
    List<TreeRecord> records,
  ) async => const Err(SyncFailure('not_configured'));
}

final syncServiceProvider = Provider<SyncService>(
  (ref) => const UnconfiguredSyncService(),
);

/// Saved records waiting to upload. Derived from the record stream.
final pendingSyncProvider = Provider<List<TreeRecord>>((ref) {
  final trees = ref.watch(treesProvider).value ?? const [];
  return [
    for (final t in trees)
      if (t.status == RecordStatus.saved && !t.synced) t,
  ];
});

/// Runs a sync: push, then mark accepted records as synced.
Future<Result<int, SyncFailure>> syncNow(WidgetRef ref) async {
  final pending = ref.read(pendingSyncProvider);
  if (pending.isEmpty) return const Ok(0);
  final result = await ref.read(syncServiceProvider).push(pending);
  switch (result) {
    case Ok(:final value):
      await ref.read(treeRepositoryProvider).markSynced(value);
      return Ok(value.length);
    case Err(:final failure):
      return Err(failure);
  }
}
