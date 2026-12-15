import 'dart:typed_data';

import 'package:mapskart_core/mapskart_core.dart' hide SpeciesCheck, TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/review/review_api.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/supabase_trees_api.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// [ReviewApi] on the tables, `tree_rows`, the `tree-photos` bucket and
/// the `plantnet_identify` Edge Function. Row-level security decides what
/// comes back and what may be written; the Pl@ntNet key stays on the
/// server.
class SupabaseReviewApi implements ReviewApi {
  SupabaseReviewApi(this._client);

  final SupabaseClient _client;

  static const _bucket = 'tree-photos';

  /// How long a signed photo URL works.
  static const signedUrlSeconds = 3600;

  /// Ids per request when reading the queue.
  static const _queuePage = 1000;

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  static const _treeColumns =
      'record, updated_at, captured_at, device, app_version, gps_accuracy_m, '
      'health, risk, girth_cm, canopy_ns_m, canopy_ew_m, defects, lean_deg, '
      'lean_toward';

  static const _person = 'display_name, staff_id';

  Future<Result<T, ApiFailure>> _guard<T>(Future<T> Function() run) async {
    try {
      return Ok(await run());
    } on _Fail catch (e) {
      return Err(ApiFailure(e.code, cause: e.cause));
    } on Object catch (e) {
      return Err(ApiFailure.fromError(e));
    }
  }

  @override
  Future<Result<TreeReview, ApiFailure>> load(String treeId) =>
      _guard(() async {
        // Not a uuid: no such tree (and no 22P02 from Postgres).
        if (!_uuid.hasMatch(treeId)) throw const _Fail('not_found');
        final row = await _client
            .from('tree_rows')
            .select(SupabaseTreesApi.rowColumns)
            .eq('id', treeId)
            .maybeSingle();
        if (row == null) throw const _Fail('not_found');
        final results = await Future.wait<Object?>([
          _client.from('trees').select(_treeColumns).eq('id', treeId).single(),
          _client
              .from('tree_photos')
              .select('kind, storage_path')
              .eq('tree_id', treeId),
          _client
              .from('qc_results')
              .select('check_name, severity, detail')
              .eq('tree_id', treeId)
              .order('id'),
          _client
              .from('reviews')
              .select('state, note, reviewer_id, at, profiles($_person)')
              .eq('tree_id', treeId)
              .order('at')
              .order('id'),
          _client
              .from('species_checks')
              .select('source, organs, matches, at, profiles($_person)')
              .eq('tree_id', treeId)
              .order('at', ascending: false)
              .order('id', ascending: false),
        ]);
        final tree = results[0]! as Map<String, dynamic>;
        List<Map<String, dynamic>> rows(int i) =>
            (results[i]! as List).cast<Map<String, dynamic>>();
        final record = _record(tree['record']);
        return TreeReview(
          row: SupabaseTreesApi.parseRow(row),
          updatedAt: DateTime.parse(tree['updated_at'] as String),
          capturedAt: _time(tree['captured_at']),
          device: tree['device'] as String?,
          appVersion: tree['app_version'] as String?,
          gpsAccuracyM: (tree['gps_accuracy_m'] as num?)?.toDouble(),
          health: tree['health'] as String?,
          risk: tree['risk'] as String?,
          girthCm: (tree['girth_cm'] as num?)?.toDouble(),
          canopyNsM: (tree['canopy_ns_m'] as num?)?.toDouble(),
          canopyEwM: (tree['canopy_ew_m'] as num?)?.toDouble(),
          defects: [
            for (final d in tree['defects'] as List? ?? const [])
              if (d is String) d,
          ],
          leanDeg: (tree['lean_deg'] as num?)?.toDouble(),
          leanToward: tree['lean_toward'] as String?,
          species: record?.species,
          heightMethod: record?.height.method,
          dbhMethod: record?.dbhMethod,
          photos: [
            for (final p in rows(1))
              TreePhoto(
                kind: p['kind'] as String,
                path: p['storage_path'] as String,
              ),
          ],
          qc: [
            for (final q in rows(2))
              QcItem(
                check: q['check_name'] as String,
                severity: q['severity'] as String,
                detail: q['detail'] as String?,
              ),
          ],
          reviews: [
            for (final r in rows(3))
              ReviewEntry(
                state: r['state'] as String,
                at: DateTime.parse(r['at'] as String),
                note: r['note'] as String?,
                reviewerId: r['reviewer_id'] as String?,
                reviewerName: _name(r['profiles']),
              ),
          ],
          speciesChecks: [for (final c in rows(4)) _check(c)],
        );
      });

  static TreeRecord? _record(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    try {
      return TreeRecord.fromJson(json);
    } on Object {
      // A record from an older or newer app: show what the columns hold.
      return null;
    }
  }

  static DateTime? _time(Object? v) => v is String ? DateTime.parse(v) : null;

  /// A person's name from an embedded `profiles` row; null when row-level
  /// security hides it.
  static String? _name(Object? profile) {
    if (profile is! Map<String, dynamic>) return null;
    for (final key in ['display_name', 'staff_id']) {
      if (profile[key] case final String s when s.isNotEmpty) return s;
    }
    return null;
  }

  static SpeciesCheck _check(Map<String, dynamic> c) => SpeciesCheck(
    source: c['source'] as String,
    organs: [
      for (final o in c['organs'] as List? ?? const [])
        if (o is String) o,
    ],
    matches: parseMatches(c['matches']),
    at: DateTime.parse(c['at'] as String),
    byName: _name(c['profiles']),
  );

  @override
  Future<Result<Uri, ApiFailure>> photoUrl(String path) => _guard(() async {
    final url = await _client.storage
        .from(_bucket)
        .createSignedUrl(path, signedUrlSeconds);
    return Uri.parse(url);
  });

  @override
  Future<Result<Uint8List, ApiFailure>> photoBytes(String path) =>
      _guard(() => _client.storage.from(_bucket).download(path));

  @override
  Future<Result<void, ApiFailure>> decide(
    String treeId,
    ReviewDecision d, {
    required DateTime treeUpdatedAt,
    String? note,
  }) => _guard(() async {
    final me = _client.auth.currentUser?.id;
    if (me == null) throw const _Fail('unauthorized');
    await _client.from('reviews').insert({
      'tree_id': treeId,
      'state': d.state,
      'note': note,
      'reviewer_id': me,
      'tree_updated_at': treeUpdatedAt.toUtc().toIso8601String(),
    });
  });

  @override
  Future<Result<SpeciesCheck, ApiFailure>> recheckSpecies(String treeId) =>
      _guard(() async {
        final me = _client.auth.currentUser?.id;
        if (me == null) throw const _Fail('unauthorized');
        final rows = await _client
            .from('tree_photos')
            .select('kind, storage_path')
            .eq('tree_id', treeId)
            .inFilter('kind', const ['leaf', 'bark']);
        final photos = recheckPhotos([
          for (final p in rows)
            TreePhoto(
              kind: p['kind'] as String,
              path: p['storage_path'] as String,
            ),
        ]);
        if (photos.isEmpty) throw const _Fail('invalid');
        final images = [
          for (final p in photos)
            (
              jpeg: await _client.storage.from(_bucket).download(p.path),
              organ: p.kind,
            ),
        ];
        final Map<String, Object?> answer;
        try {
          final res = await _client.functions.invoke(
            'plantnet_identify',
            body: plantnetBody(images),
          );
          answer = (res.data as Map).cast<String, Object?>();
        } on FunctionException catch (e) {
          throw _Fail(plantnetFailure(e).code, e);
        }
        final matches = parsePlantNetResults(answer);
        final saved = await _client
            .from('species_checks')
            .insert({
              'tree_id': treeId,
              'source': 'dashboard',
              'organs': [for (final p in photos) p.kind],
              'matches': matchesJson(matches),
              'by': me,
            })
            .select('source, organs, matches, at, profiles($_person)')
            .single();
        return _check(saved);
      });

  /// A `plantnet_identify` error answer as an [ApiFailure]: `not_configured`
  /// (no key on the server, or the function isn't deployed), `bad_key`,
  /// else what [ApiFailure.fromError] makes of it. No quota code: the
  /// dashboard shows no quota.
  static ApiFailure plantnetFailure(FunctionException e) => switch (e) {
    FunctionException(status: 503) ||
    FunctionException(status: 404) => ApiFailure('not_configured', cause: e),
    FunctionException(status: 502, details: {'error': 'bad_key'}) => ApiFailure(
      'bad_key',
      cause: e,
    ),
    FunctionException(status: 400) => ApiFailure('invalid', cause: e),
    FunctionException(status: 401) => ApiFailure('unauthorized', cause: e),
    _ => ApiFailure('server', cause: e),
  };

  @override
  Future<Result<List<String>, ApiFailure>> queue(ProjectScope scope) =>
      _guard(() async {
        final ids = <String>[];
        while (true) {
          var q = _client.from('tree_rows').select('id').inFilter(
            'review_state',
            const ['new', 'resubmitted'],
          );
          if (scope.projectId case final id?) q = q.eq('project_id', id);
          final rows = await q
              .order('synced_at')
              .order('id')
              .range(ids.length, ids.length + _queuePage - 1);
          ids.addAll([for (final r in rows) r['id'] as String]);
          if (rows.length < _queuePage) return ids;
        }
      });
}

/// A failure decided in this adapter, thrown inside
/// [SupabaseReviewApi._guard] and returned as an [ApiFailure].
class _Fail implements Exception {
  const _Fail(this.code, [this.cause]);
  final String code;
  final Object? cause;
}
