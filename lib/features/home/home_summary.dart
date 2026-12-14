import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/features/settings/data/settings_repository.dart';
import 'package:mapskart_capture/features/sync/sync_ledger.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_core/mapskart_core.dart';

/// A record with its derived checks and status.
class TreeView {
  const TreeView(this.record, this.checks, this.status, {this.rejection});
  final TreeRecord record;
  final List<QcCheck> checks;
  final TreeStatus status;

  /// The server's code when it refused this version of the record
  /// (`duplicate_tag`, `invalid`, ...); null otherwise.
  final String? rejection;
}

/// Every record with QC run on read. Newest first.
final treeViewsProvider = Provider<List<TreeView>>((ref) {
  final trees = ref.watch(treesProvider).value ?? const [];
  final gps = ref.watch(
    settingsProvider.select((s) => s.requiredGpsAccuracyMeters),
  );
  ref.watch(syncLedgerRevisionProvider);
  final ledger = ref.watch(syncLedgerProvider);
  return [
    for (final t in trees)
      () {
        final checks = runQc(t, requiredGpsMeters: gps);
        return TreeView(
          t,
          checks,
          statusOf(t, checks),
          rejection: ledger.activeRejection(t),
        );
      }(),
  ];
});

/// Today's counts for the project card.
class TodaySummary {
  const TodaySummary({
    required this.total,
    required this.ready,
    required this.needFix,
    required this.target,
  });
  final int total;
  final int ready;
  final int needFix;
  final int target;
}

final todaySummaryProvider = Provider<TodaySummary>((ref) {
  final now = ref.watch(clockProvider).now();
  final today = ref
      .watch(treeViewsProvider)
      .where(
        (v) =>
            v.record.createdAt.year == now.year &&
            v.record.createdAt.month == now.month &&
            v.record.createdAt.day == now.day,
      )
      .toList();
  final ready = today.where((v) => v.status == TreeStatus.ready).length;
  return TodaySummary(
    total: today.length,
    ready: ready,
    needFix: today.length - ready,
    target: ref.watch(settingsProvider.select((s) => s.dailyTarget)),
  );
});
