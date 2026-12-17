import 'dart:typed_data';

import 'package:mapskart_core/mapskart_core.dart' hide SpeciesCheck, TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/review/review_api.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';

/// The default photos of a fake tree: the four the phone takes, plus a
/// leaf and a bark photo.
const fakePhotos = [
  TreePhoto(kind: 'fullTree', path: 'p/fullTree.jpg'),
  TreePhoto(kind: 'trunk', path: 'p/trunk.jpg'),
  TreePhoto(kind: 'canopy', path: 'p/canopy.jpg'),
  TreePhoto(kind: 'leaf', path: 'p/leaf.jpg'),
  TreePhoto(kind: 'bark', path: 'p/bark.jpg'),
];

/// The review of [row], with the phone's species choice and a few values.
TreeReview fakeReview(
  TreeRow row, {
  List<TreePhoto> photos = fakePhotos,
  List<ReviewEntry> reviews = const [],
  List<SpeciesCheck> speciesChecks = const [],
  DateTime? updatedAt,
}) => TreeReview(
  row: row,
  updatedAt: updatedAt ?? DateTime.utc(2026, 12, 14, 8, 42, 0, 0, 123),
  capturedAt: DateTime.utc(2026, 12, 14, 0, 42),
  device: 'Galaxy A54',
  appVersion: '1.0.3',
  gpsAccuracyM: 3.4,
  health: 'fair',
  risk: 'moderate',
  girthCm: 223,
  canopyNsM: 8.4,
  canopyEwM: 7.9,
  defects: const ['deadBranches'],
  leanDeg: 8,
  leanToward: 'NE',
  species: SpeciesChoice(
    scientificName: row.speciesScientific ?? 'Samanea saman',
    localName: row.speciesLocal,
    score: 0.82,
    source: SpeciesSource.plantNet,
    confirmed: true,
  ),
  heightMethod: HeightMethod.clinometer,
  dbhMethod: DbhMethod.girth,
  photos: photos,
  qc: const [
    QcItem(check: 'photos', severity: 'pass', detail: ''),
    QcItem(check: 'proportion', severity: 'warn', detail: 'unconfirmed'),
  ],
  reviews: reviews,
  speciesChecks: speciesChecks,
);

/// One recorded call to [FakeReviewApi.decide].
typedef DecideCall = ({
  String treeId,
  ReviewDecision decision,
  String? note,
  DateTime treeUpdatedAt,
});

/// An in-memory [ReviewApi]. Trees it doesn't know are `not_found`, the
/// way row-level security hides them.
class FakeReviewApi implements ReviewApi {
  FakeReviewApi({Map<String, TreeReview>? reviews}) : reviews = reviews ?? {};

  /// A review for every tree in [rows].
  factory FakeReviewApi.fromTrees(List<TreeRow> rows) =>
      FakeReviewApi(reviews: {for (final r in rows) r.id: fakeReview(r)});

  final Map<String, TreeReview> reviews;

  final List<String> loads = [];
  final List<DecideCall> decisions = [];

  /// When set, the next [decide] fails with it once. With
  /// `stale_tree_version` the tree is first replaced by [changedTree].
  ApiFailure? decideFailure;
  TreeReview? changedTree;

  /// The organs of every [recheckSpecies] call.
  final List<List<String>> recheckOrgans = [];

  /// What [recheckSpecies] finds (or [recheckFailure]).
  List<SpeciesSuggestion> recheckMatches = const [
    SpeciesSuggestion(
      scientificName: 'Pterocarpus indicus',
      localName: 'Angsana',
      score: 0.91,
    ),
    SpeciesSuggestion(
      scientificName: 'Pterocarpus macrocarpus',
      localName: 'Burma padauk',
      score: 0.05,
    ),
  ];
  ApiFailure? recheckFailure;

  @override
  Future<Result<TreeReview, ApiFailure>> load(String treeId) async {
    loads.add(treeId);
    final r = reviews[treeId];
    return r == null ? const Err(ApiFailure('not_found')) : Ok(r);
  }

  @override
  Future<Result<Uri, ApiFailure>> photoUrl(String path) async =>
      // No network in tests: the tile shows its placeholder.
      const Err(ApiFailure('offline'));

  @override
  Future<Result<Uint8List, ApiFailure>> photoBytes(String path) async =>
      Ok(Uint8List.fromList([0xFF, 0xD8, 0xFF]));

  @override
  Future<Result<void, ApiFailure>> decide(
    String treeId,
    ReviewDecision d, {
    required DateTime treeUpdatedAt,
    String? note,
  }) async {
    decisions.add((
      treeId: treeId,
      decision: d,
      note: note,
      treeUpdatedAt: treeUpdatedAt,
    ));
    if (decideFailure case final f?) {
      decideFailure = null;
      if (f.code == 'stale_tree_version' && changedTree != null) {
        reviews[treeId] = changedTree!;
      }
      return Err(f);
    }
    final old = reviews[treeId]!;
    if (old.updatedAt != treeUpdatedAt) {
      return const Err(ApiFailure('stale_tree_version'));
    }
    reviews[treeId] = _withReview(
      old,
      ReviewEntry(
        state: d.state,
        at: DateTime.utc(2026, 12, 15, 9),
        note: note,
        reviewerId: 'u1',
        reviewerName: 'Farah Kamal',
      ),
    );
    return const Ok(null);
  }

  @override
  Future<Result<SpeciesCheck, ApiFailure>> recheckSpecies(String treeId) async {
    final tree = reviews[treeId];
    if (tree == null) return const Err(ApiFailure('not_found'));
    final photos = recheckPhotos(tree.photos);
    if (photos.isEmpty) return const Err(ApiFailure('invalid'));
    recheckOrgans.add([for (final p in photos) p.kind]);
    if (recheckFailure case final f?) return Err(f);
    final check = SpeciesCheck(
      source: 'dashboard',
      organs: [for (final p in photos) p.kind],
      matches: recheckMatches.take(3).toList(),
      at: DateTime.utc(2026, 12, 15, 9),
      byName: 'Farah Kamal',
    );
    reviews[treeId] = TreeReview(
      row: tree.row,
      updatedAt: tree.updatedAt,
      capturedAt: tree.capturedAt,
      device: tree.device,
      appVersion: tree.appVersion,
      species: tree.species,
      photos: tree.photos,
      qc: tree.qc,
      reviews: tree.reviews,
      speciesChecks: [check, ...tree.speciesChecks],
    );
    return Ok(check);
  }

  @override
  Future<Result<List<String>, ApiFailure>> queue(ProjectScope scope) async {
    final waiting =
        reviews.values
            .map((r) => r.row)
            .where(
              (t) =>
                  (scope.projectId == null || t.projectId == scope.projectId) &&
                  (t.status == TreeStatus.isNew ||
                      t.status == TreeStatus.qcFlag),
            )
            .toList()
          ..sort((a, b) => a.syncedAt.compareTo(b.syncedAt));
    return Ok([for (final t in waiting) t.id]);
  }

  /// [tree] with [entry] appended and its row's review state updated.
  static TreeReview _withReview(TreeReview tree, ReviewEntry entry) {
    final r = tree.row;
    return TreeReview(
      row: TreeRow(
        id: r.id,
        projectId: r.projectId,
        tag: r.tag,
        syncedAt: r.syncedAt,
        reviewState: entry.state,
        qcFlags: r.qcFlags,
        speciesScientific: r.speciesScientific,
        speciesLocal: r.speciesLocal,
        heightM: r.heightM,
        dbhCm: r.dbhCm,
        collectorName: r.collectorName,
        lat: r.lat,
        lng: r.lng,
        zoneName: r.zoneName,
      ),
      updatedAt: tree.updatedAt,
      capturedAt: tree.capturedAt,
      device: tree.device,
      appVersion: tree.appVersion,
      gpsAccuracyM: tree.gpsAccuracyM,
      health: tree.health,
      risk: tree.risk,
      girthCm: tree.girthCm,
      canopyNsM: tree.canopyNsM,
      canopyEwM: tree.canopyEwM,
      defects: tree.defects,
      leanDeg: tree.leanDeg,
      leanToward: tree.leanToward,
      species: tree.species,
      heightMethod: tree.heightMethod,
      dbhMethod: tree.dbhMethod,
      photos: tree.photos,
      qc: tree.qc,
      reviews: [...tree.reviews, entry],
      speciesChecks: tree.speciesChecks,
    );
  }
}
