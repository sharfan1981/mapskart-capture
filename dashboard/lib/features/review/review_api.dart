import 'dart:convert' show base64Encode;
import 'dart:typed_data';

import 'package:mapskart_core/mapskart_core.dart' hide SpeciesCheck, TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';

/// What the reviewer decides. [state] is the `reviews.state` it writes.
enum ReviewDecision {
  approve('approved'),
  sendBack('sent_back');

  const ReviewDecision(this.state);
  final String state;
}

/// One photo of the tree in the private `tree-photos` bucket.
class TreePhoto {
  const TreePhoto({required this.kind, required this.path});

  /// `fullTree`, `trunk`, `canopy`, `tag`, `leaf` or `bark`.
  final String kind;
  final String path;
}

/// One QC check the phone ran (`qc_results`).
class QcItem {
  const QcItem({required this.check, required this.severity, this.detail});

  /// e.g. `photos`, `gps`, `measure.height`, `proportion`.
  final String check;

  /// `pass`, `warn` or `fail`.
  final String severity;

  /// Machine-readable, e.g. `unconfirmed` or `trunk,canopy`.
  final String? detail;
}

/// One row of the tree's review history (`reviews`).
class ReviewEntry {
  const ReviewEntry({
    required this.state,
    required this.at,
    this.note,
    this.reviewerId,
    this.reviewerName,
  });

  /// `new`, `approved`, `sent_back` or `resubmitted`.
  final String state;
  final DateTime at;
  final String? note;

  /// Null when the system set the state (resubmitted on sync).
  final String? reviewerId;

  /// Null when the caller can't read the reviewer's profile.
  final String? reviewerName;
}

/// One Pl@ntNet check of the tree (`species_checks`).
class SpeciesCheck {
  const SpeciesCheck({
    required this.source,
    required this.organs,
    required this.matches,
    required this.at,
    this.byName,
  });

  /// `phone` or `dashboard`.
  final String source;
  final List<String> organs;

  /// Best first, at most 3.
  final List<SpeciesSuggestion> matches;
  final DateTime at;
  final String? byName;
}

/// Everything the review screen shows about one tree.
class TreeReview {
  const TreeReview({
    required this.row,
    required this.updatedAt,
    this.capturedAt,
    this.device,
    this.appVersion,
    this.gpsAccuracyM,
    this.health,
    this.risk,
    this.girthCm,
    this.canopyNsM,
    this.canopyEwM,
    this.defects = const [],
    this.leanDeg,
    this.leanToward,
    this.species,
    this.heightMethod,
    this.dbhMethod,
    this.photos = const [],
    this.qc = const [],
    this.reviews = const [],
    this.speciesChecks = const [],
  });

  /// The `tree_rows` row.
  final TreeRow row;

  /// `trees.updated_at`: the version a review must name.
  final DateTime updatedAt;
  final DateTime? capturedAt;
  final String? device;
  final String? appVersion;
  final double? gpsAccuracyM;

  /// `good`, `fair`, `poor`.
  final String? health;

  /// `low`, `moderate`, `high`.
  final String? risk;
  final double? girthCm;
  final double? canopyNsM;
  final double? canopyEwM;

  /// `Defect` names, e.g. `deadBranches`.
  final List<String> defects;
  final double? leanDeg;
  final String? leanToward;

  /// What the collector chose on the phone (from `trees.record`).
  final SpeciesChoice? species;
  final HeightMethod? heightMethod;
  final DbhMethod? dbhMethod;
  final List<TreePhoto> photos;
  final List<QcItem> qc;

  /// Oldest first.
  final List<ReviewEntry> reviews;

  /// Newest first.
  final List<SpeciesCheck> speciesChecks;

  /// The latest review row, or null for none.
  ReviewEntry? get latestReview => reviews.isEmpty ? null : reviews.last;
}

/// The photos a species re-check sends: the leaf and bark photos, in that
/// order, whichever exist.
List<TreePhoto> recheckPhotos(List<TreePhoto> photos) => [
  for (final kind in const ['leaf', 'bark'])
    ...photos.where((p) => p.kind == kind).take(1),
];

/// The `plantnet_identify` request body for [images] (JPEG bytes and the
/// organ each shows).
Map<String, Object?> plantnetBody(
  List<({Uint8List jpeg, String organ})> images,
) => {
  'images': [
    for (final i in images) {'data': base64Encode(i.jpeg), 'organ': i.organ},
  ],
};

/// The `species_checks.matches` value for [matches]: the top 3.
List<Map<String, Object?>> matchesJson(List<SpeciesSuggestion> matches) => [
  for (final m in matches.take(3))
    {'sci': m.scientificName, 'local': m.localName, 'score': m.score},
];

/// Parses a `species_checks.matches` value. Unknown entries are skipped.
List<SpeciesSuggestion> parseMatches(Object? json) => [
  if (json is List)
    for (final m in json)
      if (m case {'sci': final String sci, 'score': final num score})
        SpeciesSuggestion(
          scientificName: sci,
          localName: m['local'] as String?,
          score: score.toDouble(),
        ),
];

/// What the review screen reads and writes. Supabase implements it in
/// `supabase_review_api.dart`; tests use a fake. Row-level security
/// decides what comes back and what may be written.
abstract interface class ReviewApi {
  /// The tree with its photos, QC, reviews and species checks;
  /// `not_found` when row-level security hides it (or it doesn't exist).
  Future<Result<TreeReview, ApiFailure>> load(String treeId);

  /// A signed URL for a photo, valid for an hour.
  Future<Result<Uri, ApiFailure>> photoUrl(String path);

  Future<Result<Uint8List, ApiFailure>> photoBytes(String path);

  /// Writes a review in the caller's name for the tree version
  /// [treeUpdatedAt]. `stale_tree_version` when the tree changed since.
  Future<Result<void, ApiFailure>> decide(
    String treeId,
    ReviewDecision d, {
    required DateTime treeUpdatedAt,
    String? note,
  });

  /// Runs Pl@ntNet on the tree's leaf and bark photos and records the
  /// check. `invalid` when the tree has neither; `not_configured`,
  /// `bad_key` or `server` when Pl@ntNet can't run.
  Future<Result<SpeciesCheck, ApiFailure>> recheckSpecies(String treeId);

  /// Ids of the trees waiting for review in [scope], oldest synced first.
  Future<Result<List<String>, ApiFailure>> queue(ProjectScope scope);
}
