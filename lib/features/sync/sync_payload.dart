import 'package:mapskart_core/mapskart_core.dart';

/// Where a photo lives in the `tree-photos` bucket. The ids are
/// lower-cased (the server compares uuids as lower-case text); the kind
/// keeps its own spelling, as storage expects (`fullTree.jpg`).
String photoPath(String projectId, String treeId, PhotoKind kind) =>
    'projects/${projectId.toLowerCase()}/trees/${treeId.toLowerCase()}/'
    '${kind.name}.jpg';

/// One `photos` entry of a sync item. The phone doesn't know the size.
Map<String, Object?> photoEntry(
  String projectId,
  String treeId,
  PhotoKind kind,
) => {
  'kind': kind.name,
  'path': photoPath(projectId, treeId, kind),
  'width': null,
  'height': null,
};

/// One item of a `sync_push` call: the record (times in UTC, ending in
/// `Z`), its summary, its uploaded [photos] and the device.
Map<String, Object?> syncItem(
  TreeRecord r, {
  required double requiredGpsMeters,
  required List<Map<String, Object?>> photos,
  required String installId,
  String? appVersion,
}) => {
  'record': {
    ...r.toJson(),
    'createdAt': r.createdAt.toUtc().toIso8601String(),
    'updatedAt': r.updatedAt.toUtc().toIso8601String(),
  },
  'summary': TreeSummary.of(r, requiredGpsMeters: requiredGpsMeters).toJson(),
  'photos': photos,
  'device': {'name': installId, 'appVersion': ?appVersion},
};
