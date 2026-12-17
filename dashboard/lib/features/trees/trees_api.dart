import 'package:flutter/foundation.dart' show immutable;
import 'package:latlong2/latlong.dart';
import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';

/// One page request for the Tree records table, and (without the page)
/// the filter for the map.
@immutable
class TreeQuery {
  const TreeQuery({
    required this.scope,
    this.status,
    this.waiting = false,
    this.zoneId,
    this.collectorId,
    this.since,
    this.page = 1,
    this.pageSize = 50,
  }) : assert(!waiting || status == null, 'waiting already picks statuses');

  final ProjectScope scope;

  /// Only trees showing this status; null for any.
  final TreeStatus? status;

  /// Only trees waiting for review (new, resubmitted, QC flag).
  final bool waiting;
  final String? zoneId;
  final String? collectorId;

  /// Only trees synced at or after this time.
  final DateTime? since;

  /// 1-based.
  final int page;
  final int pageSize;

  /// The review queue reads oldest synced first; everything else newest.
  bool get oldestFirst => waiting;

  TreeQuery withPage(int page) => TreeQuery(
    scope: scope,
    status: status,
    waiting: waiting,
    zoneId: zoneId,
    collectorId: collectorId,
    since: since,
    page: page,
    pageSize: pageSize,
  );

  @override
  bool operator ==(Object other) =>
      other is TreeQuery &&
      other.scope == scope &&
      other.status == status &&
      other.waiting == waiting &&
      other.zoneId == zoneId &&
      other.collectorId == collectorId &&
      other.since == since &&
      other.page == page &&
      other.pageSize == pageSize;

  @override
  int get hashCode => Object.hash(
    scope,
    status,
    waiting,
    zoneId,
    collectorId,
    since,
    page,
    pageSize,
  );
}

/// One row of `tree_rows`, as the table shows it.
class TreeRow {
  const TreeRow({
    required this.id,
    required this.projectId,
    required this.tag,
    required this.syncedAt,
    required this.reviewState,
    required this.qcFlags,
    this.speciesScientific,
    this.speciesLocal,
    this.heightM,
    this.dbhCm,
    this.collectorName,
    this.lat,
    this.lng,
    this.zoneName,
  });

  final String id;
  final String projectId;
  final String tag;
  final DateTime syncedAt;
  final String reviewState;
  final int qcFlags;
  final String? speciesScientific;
  final String? speciesLocal;
  final double? heightM;
  final double? dbhCm;
  final String? collectorName;
  final double? lat;
  final double? lng;
  final String? zoneName;

  TreeStatus get status => displayStatus(reviewState, qcFlags);
}

class TreePage {
  const TreePage({required this.rows, required this.total});

  final List<TreeRow> rows;

  /// Every tree matching the query (exact count), not just this page.
  final int total;
}

/// A pin on the map.
class TreePoint {
  const TreePoint({
    required this.id,
    required this.tag,
    required this.lat,
    required this.lng,
    required this.status,
  });

  final String id;
  final String tag;
  final double lat;
  final double lng;
  final TreeStatus status;
}

/// A zone outline from `zone_shapes`.
class ZoneShape {
  const ZoneShape({
    required this.id,
    required this.name,
    required this.outline,
    this.colour,
  });

  final String id;
  final String name;

  /// The outer ring; empty when the zone has no shape.
  final List<LatLng> outline;

  /// `#RRGGBB` or null.
  final String? colour;
}

/// A project member who can be picked in the collector filter.
class Collector {
  const Collector({required this.id, required this.name});
  final String id;
  final String name;
}

/// A project, for the scope picker.
class ProjectRef {
  const ProjectRef({required this.id, required this.name});
  final String id;
  final String name;
}

/// The outer ring of a GeoJSON Polygon, or empty for anything else.
List<LatLng> zoneOutlineFromGeoJson(Object? geojson) {
  if (geojson is! Map || geojson['type'] != 'Polygon') return const [];
  final rings = geojson['coordinates'];
  if (rings is! List || rings.isEmpty || rings.first is! List) return const [];
  return [
    for (final p in (rings.first as List).whereType<List<dynamic>>())
      if (p.length >= 2 && p[0] is num && p[1] is num)
        LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble()),
  ];
}

/// The inclusive `(from, to)` row ranges that read the first [limit] rows
/// [pageSize] at a time. Hosted PostgREST answers at most 1,000 rows per
/// request (its Max rows setting), so a bigger read is split: 2001 rows
/// is `(0, 999), (1000, 1999), (2000, 2000)`.
List<(int, int)> rowRanges(int limit, {int pageSize = 1000}) => [
  for (var from = 0; from < limit; from += pageSize)
    (from, (from + pageSize < limit ? from + pageSize : limit) - 1),
];

/// What Tree records and the shell read from the server. Supabase
/// implements it in `supabase_trees_api.dart`; tests use a fake. Row-level
/// security scopes every read: Admins see their projects, Users their own
/// trees.
abstract interface class TreesApi {
  /// The most pins [mapPoints] returns: one more than the map draws, so
  /// the screen knows there are more.
  static const mapPointLimit = 2001;

  /// The most pins the map draws.
  static const mapPinCap = 2000;

  /// One page of `tree_rows`, ordered by `synced_at` then `id`, with the
  /// exact count of matching rows.
  Future<Result<TreePage, ApiFailure>> page(TreeQuery q);

  /// Up to [mapPointLimit] located trees matching [q] (page ignored).
  Future<Result<List<TreePoint>, ApiFailure>> mapPoints(TreeQuery q);

  Future<Result<List<ZoneShape>, ApiFailure>> zones(String projectId);

  Future<Result<List<Collector>, ApiFailure>> collectors(String projectId);

  /// Trees per status in [scope], for the filter chips and nav badges.
  Future<Result<Map<TreeStatus, int>, ApiFailure>> statusCounts(
    ProjectScope scope,
  );

  /// Every project the caller can see (all of them for a Super Admin).
  Future<Result<List<ProjectRef>, ApiFailure>> projects();
}
