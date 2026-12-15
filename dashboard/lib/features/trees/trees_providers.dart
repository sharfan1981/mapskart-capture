import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/supabase/supabase_client_provider.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/supabase_trees_api.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';

final treesApiProvider = Provider<TreesApi>(
  (ref) => SupabaseTreesApi(ref.watch(supabaseClientProvider)),
);

/// The status filter from the `status` URL query: a [TreeStatus], or
/// [waitingParam] for the review queue, or none.
typedef StatusFilter = ({TreeStatus? status, bool waiting});

final statusFilterProvider = Provider<StatusFilter>((ref) {
  final param = ref.watch(
    locationProvider.select((uri) => uri.queryParameters['status']),
  );
  return (status: TreeStatus.fromParam(param), waiting: param == waitingParam);
});

/// The synced-since choices of the period dropdown.
enum Period {
  allTime(null),
  last14Days(14),
  last30Days(30);

  const Period(this.days);
  final int? days;

  /// The start of the period: local midnight [days] ago, so the value is
  /// stable for the day and the queries don't re-run.
  DateTime? since(DateTime now) => switch (days) {
    null => null,
    final d => DateTime(now.year, now.month, now.day - d),
  };
}

/// The zone, collector and period dropdowns. They reset when the scope
/// changes, since zones and collectors belong to a project.
typedef TreeFilters = ({String? zoneId, String? collectorId, Period period});

final treeFiltersProvider =
    NotifierProvider<TreeFiltersController, TreeFilters>(
      TreeFiltersController.new,
    );

class TreeFiltersController extends Notifier<TreeFilters> {
  @override
  TreeFilters build() {
    ref.watch(scopeProvider);
    return (zoneId: null, collectorId: null, period: Period.allTime);
  }

  void setZone(String? id) => state = (
    zoneId: id,
    collectorId: state.collectorId,
    period: state.period,
  );

  void setCollector(String? id) =>
      state = (zoneId: state.zoneId, collectorId: id, period: state.period);

  void setPeriod(Period p) =>
      state = (zoneId: state.zoneId, collectorId: state.collectorId, period: p);
}

/// The query for the map: every filter, page 1.
final treeFilterQueryProvider = Provider<TreeQuery>((ref) {
  final scope = ref.watch(scopeProvider);
  final status = ref.watch(statusFilterProvider);
  final filters = ref.watch(treeFiltersProvider);
  return TreeQuery(
    scope: scope,
    status: status.waiting ? null : status.status,
    waiting: status.waiting,
    zoneId: filters.zoneId,
    collectorId: filters.collectorId,
    since: filters.period.since(DateTime.now()),
  );
});

/// The table page, 1-based. Back to 1 whenever a filter changes.
final treePageNumberProvider = NotifierProvider<TreePageNumber, int>(
  TreePageNumber.new,
);

class TreePageNumber extends Notifier<int> {
  @override
  int build() {
    ref.watch(treeFilterQueryProvider);
    return 1;
  }

  void go(int page) => state = page < 1 ? 1 : page;
}

final treePageProvider = FutureProvider<Result<TreePage, ApiFailure>>((ref) {
  ref.watch(sessionUserIdProvider);
  final q = ref
      .watch(treeFilterQueryProvider)
      .withPage(ref.watch(treePageNumberProvider));
  return ref.watch(treesApiProvider).page(q);
});

final treePointsProvider = FutureProvider<Result<List<TreePoint>, ApiFailure>>((
  ref,
) {
  ref.watch(sessionUserIdProvider);
  return ref
      .watch(treesApiProvider)
      .mapPoints(ref.watch(treeFilterQueryProvider));
});

final statusCountsProvider =
    FutureProvider<Result<Map<TreeStatus, int>, ApiFailure>>((ref) {
      ref.watch(sessionUserIdProvider);
      return ref.watch(treesApiProvider).statusCounts(ref.watch(scopeProvider));
    });

final FutureProviderFamily<Result<List<ZoneShape>, ApiFailure>, String>
zonesProvider =
    FutureProvider.family<Result<List<ZoneShape>, ApiFailure>, String>((
      ref,
      projectId,
    ) {
      ref.watch(sessionUserIdProvider);
      return ref.watch(treesApiProvider).zones(projectId);
    });

final FutureProviderFamily<Result<List<Collector>, ApiFailure>, String>
collectorsProvider =
    FutureProvider.family<Result<List<Collector>, ApiFailure>, String>((
      ref,
      projectId,
    ) {
      ref.watch(sessionUserIdProvider);
      return ref.watch(treesApiProvider).collectors(projectId);
    });

/// The projects the scope picker offers: every project for a Super Admin,
/// else the person's memberships.
final scopeChoicesProvider = FutureProvider<List<ProjectRef>>((ref) async {
  final me = ref.watch(meProvider);
  if (me == null) return const [];
  final own = [
    for (final m in me.memberships)
      ProjectRef(id: m.projectId, name: m.projectName),
  ];
  if (!me.isSuperAdmin) return own;
  return switch (await ref.watch(treesApiProvider).projects()) {
    Ok(:final value) => value,
    Err() => own,
  };
});

/// The tree picked in the table or on the map.
final selectedTreeProvider = NotifierProvider<SelectedTree, String?>(
  SelectedTree.new,
);

class SelectedTree extends Notifier<String?> {
  @override
  String? build() => null;

  String? get selected => state;

  set selected(String? id) => state = id;
}
