import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// [TreesApi] on the `tree_rows` and `zone_shapes` views. Both are
/// security-invoker views, so row-level security decides what comes back.
class SupabaseTreesApi implements TreesApi {
  SupabaseTreesApi(this._client);

  final SupabaseClient _client;

  static const _waitingStates = ['new', 'resubmitted'];

  static const rowColumns =
      'id, project_id, tag, synced_at, review_state, qc_flags, '
      'species_scientific, species_local, height_m, dbh_cm, collector_name, '
      'lat, lng, zone_name';

  Future<Result<T, ApiFailure>> _guard<T>(Future<T> Function() run) async {
    try {
      return Ok(await run());
    } on Object catch (e) {
      return Err(ApiFailure.fromError(e));
    }
  }

  /// Applies the scope and every filter of [q] (not the page).
  PostgrestFilterBuilder<T> _filter<T>(
    PostgrestFilterBuilder<T> b,
    TreeQuery q,
  ) {
    var f = b;
    if (q.scope.projectId case final id?) f = f.eq('project_id', id);
    if (q.zoneId case final id?) f = f.eq('zone_id', id);
    if (q.collectorId case final id?) f = f.eq('collector_id', id);
    if (q.since case final t?) {
      f = f.gte('synced_at', t.toUtc().toIso8601String());
    }
    if (q.waiting) return f.inFilter('review_state', _waitingStates);
    return switch (q.status) {
      null => f,
      TreeStatus.approved => f.eq('review_state', 'approved'),
      TreeStatus.sentBack => f.eq('review_state', 'sent_back'),
      TreeStatus.qcFlag =>
        f.inFilter('review_state', _waitingStates).gt('qc_flags', 0),
      TreeStatus.isNew =>
        f.inFilter('review_state', _waitingStates).eq('qc_flags', 0),
    };
  }

  @override
  Future<Result<TreePage, ApiFailure>> page(TreeQuery q) => _guard(() async {
    final from = (q.page - 1) * q.pageSize;
    final res = await _filter(_client.from('tree_rows').select(rowColumns), q)
        .order('synced_at', ascending: q.oldestFirst)
        .order('id')
        .range(from, from + q.pageSize - 1)
        .count(CountOption.exact);
    return TreePage(
      rows: [for (final r in res.data) parseRow(r)],
      total: res.count,
    );
  });

  @override
  Future<Result<List<TreePoint>, ApiFailure>> mapPoints(TreeQuery q) =>
      _guard(() async {
        // Range by range, in a stable order, as the server caps each
        // answer at 1,000 rows.
        final rows = <Map<String, dynamic>>[];
        for (final (from, to) in rowRanges(TreesApi.mapPointLimit)) {
          final page =
              await _filter(
                    _client
                        .from('tree_rows')
                        .select('id, tag, lat, lng, review_state, qc_flags'),
                    q,
                  )
                  .not('lat', 'is', null)
                  .not('lng', 'is', null)
                  .order('synced_at', ascending: q.oldestFirst)
                  .order('id')
                  .range(from, to);
          rows.addAll(page);
          if (page.length < to - from + 1) break;
        }
        return [
          for (final r in rows)
            TreePoint(
              id: r['id'] as String,
              tag: r['tag'] as String,
              lat: (r['lat'] as num).toDouble(),
              lng: (r['lng'] as num).toDouble(),
              status: displayStatus(
                r['review_state'] as String,
                (r['qc_flags'] as num?)?.toInt() ?? 0,
              ),
            ),
        ];
      });

  @override
  Future<Result<List<ZoneShape>, ApiFailure>> zones(String projectId) =>
      _guard(() async {
        final rows = await _client
            .from('zone_shapes')
            .select('id, name, colour, geojson')
            .eq('project_id', projectId)
            .order('name');
        return [
          for (final r in rows)
            ZoneShape(
              id: r['id'] as String,
              name: r['name'] as String,
              colour: r['colour'] as String?,
              outline: zoneOutlineFromGeoJson(r['geojson']),
            ),
        ];
      });

  @override
  Future<Result<List<Collector>, ApiFailure>> collectors(String projectId) =>
      _guard(() async {
        final rows = await _client
            .from('project_members')
            .select('user_id, collector_code, profiles(display_name, staff_id)')
            .eq('project_id', projectId);
        final list = [
          for (final r in rows)
            Collector(id: r['user_id'] as String, name: _personName(r)),
        ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  static String _personName(Map<String, dynamic> member) {
    final p = member['profiles'];
    if (p is Map<String, dynamic>) {
      for (final key in ['display_name', 'staff_id']) {
        if (p[key] case final String s when s.isNotEmpty) return s;
      }
    }
    return member['collector_code'] as String? ?? '';
  }

  @override
  Future<Result<Map<TreeStatus, int>, ApiFailure>> statusCounts(
    ProjectScope scope,
  ) => _guard(() async {
    // One head count per status; each counts on the server.
    Future<int> count(TreeStatus s) => _filter(
      _client.from('tree_rows').count(),
      TreeQuery(scope: scope, status: s),
    );
    final counts = await Future.wait([
      for (final s in TreeStatus.values) count(s),
    ]);
    return {for (final (i, s) in TreeStatus.values.indexed) s: counts[i]};
  });

  @override
  Future<Result<List<ProjectRef>, ApiFailure>> projects() => _guard(() async {
    final rows = await _client
        .from('projects')
        .select('id, name')
        .order('name');
    return [
      for (final r in rows)
        ProjectRef(id: r['id'] as String, name: r['name'] as String),
    ];
  });

  static TreeRow parseRow(Map<String, dynamic> r) => TreeRow(
    id: r['id'] as String,
    projectId: r['project_id'] as String,
    tag: r['tag'] as String,
    syncedAt: DateTime.parse(r['synced_at'] as String),
    reviewState: r['review_state'] as String,
    qcFlags: (r['qc_flags'] as num?)?.toInt() ?? 0,
    speciesScientific: r['species_scientific'] as String?,
    speciesLocal: r['species_local'] as String?,
    heightM: (r['height_m'] as num?)?.toDouble(),
    dbhCm: (r['dbh_cm'] as num?)?.toDouble(),
    collectorName: r['collector_name'] as String?,
    lat: (r['lat'] as num?)?.toDouble(),
    lng: (r['lng'] as num?)?.toDouble(),
    zoneName: r['zone_name'] as String?,
  );
}
