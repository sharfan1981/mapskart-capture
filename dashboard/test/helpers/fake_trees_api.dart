import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';

/// One tree the fake serves, in project [projectId].
TreeRow fakeTree(
  int i, {
  String projectId = 'p1',
  String reviewState = 'new',
  int qcFlags = 0,
}) => TreeRow(
  id: 'tree-$i',
  projectId: projectId,
  tag: 'T-${i.toString().padLeft(5, '0')}',
  speciesScientific: 'Samanea saman',
  speciesLocal: 'Pukul lima',
  heightM: 14.8,
  dbhCm: 70,
  collectorName: 'Aiman R.',
  syncedAt: DateTime.utc(2026, 12, 14, 8).subtract(Duration(minutes: i)),
  reviewState: reviewState,
  qcFlags: qcFlags,
  lat: 2.8 + (i % 50) * 0.001,
  lng: 101.8 + (i ~/ 50) * 0.001,
  zoneName: 'Zone A',
);

/// An in-memory [TreesApi]. It filters [trees] by the query the way the
/// server does and records every query it gets.
class FakeTreesApi implements TreesApi {
  FakeTreesApi({
    List<TreeRow>? trees,
    this.allProjects = const [ProjectRef(id: 'p1', name: 'Alpha')],
    this.pointCount,
  }) : trees =
           trees ??
           [
             fakeTree(1, reviewState: 'approved'),
             fakeTree(2, qcFlags: 1),
             fakeTree(3, reviewState: 'sent_back'),
             fakeTree(4),
             fakeTree(5, reviewState: 'resubmitted'),
           ];

  final List<TreeRow> trees;
  final List<ProjectRef> allProjects;

  /// When set, [mapPoints] returns this many points (capped at 2,001 like
  /// the server) instead of the filtered trees.
  final int? pointCount;

  final List<TreeQuery> pageQueries = [];
  final List<TreeQuery> pointQueries = [];
  int projectsCalls = 0;
  int collectorsCalls = 0;

  bool _matches(TreeRow t, TreeQuery q) {
    if (q.scope case OneProject(:final id) when t.projectId != id) {
      return false;
    }
    if (q.waiting) {
      return t.status != TreeStatus.approved && t.status != TreeStatus.sentBack;
    }
    if (q.status case final s?) return t.status == s;
    return true;
  }

  List<TreeRow> _filtered(TreeQuery q) {
    final rows = trees.where((t) => _matches(t, q)).toList()
      ..sort(
        (a, b) => q.waiting
            ? a.syncedAt.compareTo(b.syncedAt)
            : b.syncedAt.compareTo(a.syncedAt),
      );
    return rows;
  }

  @override
  Future<Result<TreePage, ApiFailure>> page(TreeQuery q) async {
    pageQueries.add(q);
    final rows = _filtered(q);
    final from = (q.page - 1) * q.pageSize;
    return Ok(
      TreePage(
        rows: rows.skip(from).take(q.pageSize).toList(),
        total: rows.length,
      ),
    );
  }

  @override
  Future<Result<List<TreePoint>, ApiFailure>> mapPoints(TreeQuery q) async {
    pointQueries.add(q);
    if (pointCount case final n?) {
      return Ok([
        for (var i = 0; i < n && i < TreesApi.mapPointLimit; i++)
          TreePoint(
            id: 'pt-$i',
            tag: 'P-$i',
            lat: 2.8 + (i % 50) * 0.0001,
            lng: 101.8 + (i ~/ 50) * 0.0001,
            status: TreeStatus.isNew,
          ),
      ]);
    }
    return Ok([
      for (final t in _filtered(q).take(TreesApi.mapPointLimit))
        TreePoint(
          id: t.id,
          tag: t.tag,
          lat: t.lat!,
          lng: t.lng!,
          status: t.status,
        ),
    ]);
  }

  @override
  Future<Result<List<ZoneShape>, ApiFailure>> zones(String projectId) async =>
      const Ok([]);

  @override
  Future<Result<List<Collector>, ApiFailure>> collectors(
    String projectId,
  ) async {
    collectorsCalls++;
    return const Ok([Collector(id: 'c1', name: 'Aiman R.')]);
  }

  @override
  Future<Result<Map<TreeStatus, int>, ApiFailure>> statusCounts(
    ProjectScope scope,
  ) async {
    final counts = {for (final s in TreeStatus.values) s: 0};
    for (final t in trees) {
      if (_matches(t, TreeQuery(scope: scope))) {
        counts[t.status] = counts[t.status]! + 1;
      }
    }
    return Ok(counts);
  }

  @override
  Future<Result<List<ProjectRef>, ApiFailure>> projects() async {
    projectsCalls++;
    return Ok(allProjects);
  }
}
