import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The latest review of each of the collector's trees, as pulled from the
/// server, and the newest review time seen (the watermark). Kept in prefs
/// per user (`reviews.v1.<userId>`, `reviews.watermark.<userId>`), so a
/// second collector on the same phone starts fresh. The old unkeyed
/// `reviews.v1` / `reviews.watermark` are left in place, unread.
///
/// With no `userId` (signed out) the store is empty and keeps nothing.
///
/// Shape of the reviews entry: `{treeId: {state, note, at}}`, `at` in UTC
/// ISO.
class ReviewStore {
  ReviewStore(this._prefs, {String? userId})
    : _key = userId == null ? null : 'reviews.v1.$userId',
      _watermarkKey = userId == null ? null : 'reviews.watermark.$userId',
      _reviews = userId == null ? {} : _read(_prefs, 'reviews.v1.$userId'),
      _watermark = userId == null
          ? null
          : DateTime.tryParse(
              _prefs.getString('reviews.watermark.$userId') ?? '',
            );

  final String? _key;
  final String? _watermarkKey;

  final SharedPreferences _prefs;
  final Map<String, ReviewUpdate> _reviews;
  DateTime? _watermark;

  static Map<String, ReviewUpdate> _read(SharedPreferences prefs, String key) {
    final raw = prefs.getString(key);
    if (raw == null) return {};
    try {
      return {
        for (final MapEntry(:key, :value) in (jsonDecode(raw) as Map).entries)
          key as String: ReviewUpdate(
            treeId: key,
            state: (value as Map)['state']! as String,
            note: value['note'] as String?,
            at: DateTime.parse(value['at']! as String),
          ),
      };
    } on Object {
      // Losing the cache only costs one full pull; records are untouched.
      return {};
    }
  }

  final _changes = StreamController<void>.broadcast();

  /// Fires after every change.
  Stream<void> get changes => _changes.stream;

  /// Every tree's latest review, by tree id.
  Map<String, ReviewUpdate> get all => Map.unmodifiable(_reviews);

  ReviewUpdate? latest(String treeId) => _reviews[treeId];

  /// The newest review `at` seen; null before the first pull.
  DateTime? get watermark => _watermark;

  /// Keeps the newest `at` per tree; the watermark becomes the newest `at`
  /// seen. Rows already known (from the pull's overlap) change nothing.
  Future<void> merge(List<ReviewUpdate> updates) async {
    var changed = false;
    for (final u in updates) {
      final known = _reviews[u.treeId];
      if (known == null || u.at.isAfter(known.at)) {
        _reviews[u.treeId] = u;
        changed = true;
      }
      if (_watermark == null || u.at.isAfter(_watermark!)) {
        _watermark = u.at;
        changed = true;
      }
    }
    if (!changed) return;
    final key = _key;
    final watermarkKey = _watermarkKey;
    if (key == null || watermarkKey == null) {
      _changes.add(null);
      return;
    }
    await _prefs.setString(
      key,
      jsonEncode({
        for (final u in _reviews.values)
          u.treeId: {
            'state': u.state,
            'note': u.note,
            'at': u.at.toUtc().toIso8601String(),
          },
      }),
    );
    if (_watermark case final w?) {
      await _prefs.setString(watermarkKey, w.toUtc().toIso8601String());
    }
    _changes.add(null);
  }
}

/// How far back each pull reaches before the watermark, so a review saved
/// while the previous pull ran is not missed.
const reviewPullOverlap = Duration(minutes: 5);

/// Pulls reviews newer than the watermark (less [reviewPullOverlap]) into
/// [store]. Never throws: a failed pull is silent and the next sync tries
/// again.
Future<void> pullReviews(
  ServerApi api,
  ReviewStore store, {
  Duration timeout = const Duration(seconds: 60),
  bool Function()? stillCurrent,
}) async {
  final since = store.watermark?.subtract(reviewPullOverlap);
  try {
    final pulled = await api.myReviewsSince(since).timeout(timeout);
    // Another user signed in meanwhile: these aren't [store]'s reviews.
    if (stillCurrent != null && !stillCurrent()) return;
    if (pulled case Ok(:final value)) await store.merge(value);
  } on Object {
    // Silent: the next sync pulls again from the same watermark.
  }
}

/// The signed-in user's reviews; an empty store when signed out.
final reviewStoreProvider = Provider<ReviewStore>(
  (ref) => ReviewStore(
    ref.watch(sharedPreferencesProvider),
    userId: ref.watch(sessionProvider.select((s) => s?.userId)),
  ),
);

/// Every tree's latest review, updated after each pull. Listens to the
/// store at once, so a merge right after the first value is not missed.
final reviewsProvider = StreamProvider<Map<String, ReviewUpdate>>((ref) {
  final store = ref.watch(reviewStoreProvider);
  return Stream.multi((out) {
    out.add(store.all);
    final changes = store.changes.listen((_) => out.add(store.all));
    out.onCancel = changes.cancel;
  });
});

/// What the state chip on a record shows.
enum ReviewChip { approved, sentBack, sentBackEdited, resubmitted }

/// The chip for [r] given its latest [review]; null when it has none (or
/// the state is unknown to this app version).
ReviewChip? reviewChipOf(TreeRecord r, ReviewUpdate? review) =>
    switch (review?.state) {
      'approved' => ReviewChip.approved,
      'sent_back' when r.updatedAt.isAfter(review!.at) =>
        ReviewChip.sentBackEdited,
      'sent_back' => ReviewChip.sentBack,
      'resubmitted' => ReviewChip.resubmitted,
      _ => null,
    };

/// Records of the active project an Admin sent back and that are not yet
/// edited since (their `updatedAt` is not after the review's `at`).
/// Newest first.
final toFixProvider = Provider<List<TreeRecord>>((ref) {
  final project = ref.watch(sessionProvider.select((s) => s?.activeProjectId));
  if (project == null) return const [];
  final trees = ref.watch(treesProvider).value ?? const [];
  final reviews = ref.watch(reviewsProvider).value ?? const {};
  return [
    for (final r in trees)
      if (r.projectId == project &&
          reviewChipOf(r, reviews[r.id]) == ReviewChip.sentBack)
        r,
  ];
});
