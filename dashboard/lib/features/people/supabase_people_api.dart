import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/app_base_url.dart';
import 'package:mapskart_dashboard/features/people/people_api.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// [PeopleApi] on `profiles`, `project_members`, `devices`, the
/// `org_candidates` RPC and the `admin_users` Edge Function (which makes
/// accounts and resets passwords with the service role, on the server).
/// Row-level security decides what comes back and what may be written.
class SupabasePeopleApi implements PeopleApi {
  SupabasePeopleApi(this._client);

  final SupabaseClient _client;

  static const _function = 'admin_users';

  /// Rows per request.
  static const _page = 1000;

  /// Ids per `in` filter, to keep the URL short.
  static const _idsPerRequest = 100;

  /// The `admin_users` conflict answers the screen explains.
  static const _conflicts = {
    'staff_id_taken',
    'email_taken',
    'already_member',
    'collector_code_conflict',
  };

  /// An `admin_users` error answer as an [ApiFailure]: the 409 conflict
  /// codes and `needs_aal2` as they are, else what [ApiFailure.fromError]
  /// makes of the status (502 `upstream` is `server`).
  static ApiFailure adminUsersFailure(FunctionException e) {
    final error = switch (e.details) {
      {'error': final String s} => s,
      _ => null,
    };
    return switch ((e.status, error)) {
      (409, final String c) when _conflicts.contains(c) => ApiFailure(
        c,
        cause: e,
      ),
      (409, _) => ApiFailure('server', cause: e),
      (403, 'needs_aal2') => ApiFailure('needs_aal2', cause: e),
      _ => ApiFailure.fromError(e),
    };
  }

  /// The `admin_users` answer for a reset whose password was set but whose
  /// "must change" flag wasn't (500 `flag_failed`).
  static bool isFlagFailed(FunctionException e) =>
      e.status == 500 &&
      switch (e.details) {
        {'error': 'flag_failed'} => true,
        _ => false,
      };

  Future<Result<T, ApiFailure>> _guard<T>(Future<T> Function() run) async {
    try {
      return Ok(await run());
    } on _Fail catch (e) {
      return Err(ApiFailure(e.code));
    } on FunctionException catch (e) {
      return Err(adminUsersFailure(e));
    } on Object catch (e) {
      return Err(ApiFailure.fromError(e));
    }
  }

  /// Every row of [query], a page at a time. [query] must order by a key.
  static Future<List<Map<String, dynamic>>> _paged(
    PostgrestTransformBuilder<PostgrestList> Function(int from, int to) query,
  ) async {
    final rows = <Map<String, dynamic>>[];
    while (true) {
      final page = await query(rows.length, rows.length + _page - 1);
      rows.addAll(page);
      if (page.length < _page) return rows;
    }
  }

  /// Every row of [table] whose [column] is one of [ids].
  Future<List<Map<String, dynamic>>> _byIds(
    String table,
    String columns,
    String column,
    List<String> ids,
    List<String> orderBy,
  ) async {
    final rows = <Map<String, dynamic>>[];
    for (var i = 0; i < ids.length; i += _idsPerRequest) {
      final chunk = ids.sublist(i, (i + _idsPerRequest).clamp(0, ids.length));
      rows.addAll(
        await _paged((from, to) {
          PostgrestTransformBuilder<PostgrestList> q = _client
              .from(table)
              .select(columns)
              .inFilter(column, chunk);
          for (final o in orderBy) {
            q = q.order(o, ascending: true);
          }
          return q.range(from, to);
        }),
      );
    }
    return rows;
  }

  @override
  Future<Result<List<Person>, ApiFailure>> list(ProjectScope scope) =>
      _guard(() async {
        final projectId = scope.projectId;
        final idRows = projectId == null
            ? await _paged(
                (from, to) => _client
                    .from('profiles')
                    .select('id')
                    .order('id')
                    .range(from, to),
              )
            : await _paged(
                (from, to) => _client
                    .from('project_members')
                    .select('id:user_id')
                    .eq('project_id', projectId)
                    .order('user_id')
                    .range(from, to),
              );
        final ids = [for (final r in idRows) r['id'] as String];
        if (ids.isEmpty) return const <Person>[];
        final results = await Future.wait([
          _byIds(
            'profiles',
            'id, display_name, staff_id, email, is_super_admin, '
                'must_change_password',
            'id',
            ids,
            const ['id'],
          ),
          _byIds(
            'project_members',
            'project_id, user_id, role, projects(name)',
            'user_id',
            ids,
            const ['user_id', 'project_id'],
          ),
          _byIds('devices', 'user_id, last_sync_at', 'user_id', ids, const [
            'user_id',
            'device_name',
          ]),
        ]);
        final roles = <String, List<ProjectRole>>{};
        for (final m in results[1]) {
          final role = MemberRole.fromParam(m['role'] as String?);
          if (role == null) continue;
          final project = m['projects'];
          (roles[m['user_id'] as String] ??= []).add((
            projectId: m['project_id'] as String,
            projectName: project is Map<String, dynamic>
                ? project['name'] as String? ?? ''
                : '',
            role: role,
          ));
        }
        final lastSync = <String, DateTime>{};
        for (final d in results[2]) {
          final at = d['last_sync_at'];
          if (at is! String) continue;
          final t = DateTime.parse(at);
          final id = d['user_id'] as String;
          final old = lastSync[id];
          if (old == null || t.isAfter(old)) lastSync[id] = t;
        }
        final people = [for (final p in results[0]) _person(p, roles, lastSync)]
          ..sort(byName);
        return people;
      });

  static Person _person(
    Map<String, dynamic> p,
    Map<String, List<ProjectRole>> roles,
    Map<String, DateTime> lastSync,
  ) {
    final id = p['id'] as String;
    final email = p['email'] as String?;
    final staffId = p['staff_id'] as String?;
    final name = p['display_name'] as String?;
    final last = lastSync[id];
    return Person(
      userId: id,
      displayName: name != null && name.isNotEmpty
          ? name
          : staffId ?? email ?? '',
      email: email,
      staffId: staffId,
      isSuperAdmin: p['is_super_admin'] == true,
      roles: [...?roles[id]]
        ..sort((a, b) => a.projectName.compareTo(b.projectName)),
      lastActive: last,
      invited: isInvited(
        email: email,
        lastActive: last,
        mustChangePassword: p['must_change_password'] == true,
      ),
    );
  }

  /// Orders people by name, ignoring case.
  static int byName(Person a, Person b) =>
      a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());

  Future<Map<String, dynamic>> _invoke(Map<String, Object?> body) async {
    final res = await _client.functions.invoke(_function, body: body);
    final data = res.data;
    if (data is! Map) throw const _Fail('server');
    return data.cast<String, dynamic>();
  }

  @override
  Future<Result<({String userId, String code}), ApiFailure>> createCollector(
    NewPerson person,
  ) => _guard(() async {
    final data = await _invoke({
      'action': 'create_collector',
      'project_id': person.projectId,
      'display_name': person.displayName,
      'role': person.role.param,
      'staff_id': ?person.staffId,
      'temp_password': ?person.tempPassword,
      'email': ?person.email,
      if (person.email != null) 'redirect_to': ?appBaseUrl(Uri.base),
    });
    final userId = data['user_id'];
    final code = data['collector_code'];
    if (userId is! String || code is! String) throw const _Fail('server');
    return (userId: userId, code: code);
  });

  @override
  Future<Result<String, ApiFailure>> addExisting(
    String projectId,
    String userId,
    MemberRole role,
  ) => _guard(() async {
    final data = await _invoke({
      'action': 'add_member',
      'project_id': projectId,
      'user_id': userId,
      'role': role.param,
    });
    final code = data['collector_code'];
    if (code is! String) throw const _Fail('server');
    return code;
  });

  @override
  Future<Result<List<OrgCandidate>, ApiFailure>> orgCandidates(
    String projectId,
  ) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'org_candidates',
      params: {'p_project': projectId},
    );
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        OrgCandidate(
          userId: r['user_id'] as String,
          displayName:
              r['display_name'] as String? ?? r['staff_id'] as String? ?? '',
          staffId: r['staff_id'] as String?,
        ),
    ];
  });

  @override
  Future<Result<void, ApiFailure>> setRole(
    String projectId,
    String userId,
    MemberRole role,
  ) => _guard(() async {
    final rows = await _client
        .from('project_members')
        .update({'role': role.param})
        .eq('project_id', projectId)
        .eq('user_id', userId)
        .select('user_id');
    // Row-level security filters the rows an update may touch: none
    // changed means it wasn't allowed (or the member is gone).
    if (rows.isEmpty) throw const _Fail('forbidden');
  });

  @override
  Future<Result<void, ApiFailure>> remove(String projectId, String userId) =>
      _guard(() async {
        final rows = await _client
            .from('project_members')
            .delete()
            .eq('project_id', projectId)
            .eq('user_id', userId)
            .select('user_id');
        if (rows.isEmpty) throw const _Fail('forbidden');
      });

  @override
  Future<Result<ResetOutcome, ApiFailure>> resetPassword(
    String userId,
    String tempPassword,
  ) => _guard(() async {
    try {
      await _invoke({
        'action': 'reset_password',
        'user_id': userId,
        'temp_password': tempPassword,
      });
    } on FunctionException catch (e) {
      if (isFlagFailed(e)) return ResetOutcome.flagNotSet;
      rethrow;
    }
    return ResetOutcome.done;
  });
}

/// A failure decided in this adapter, thrown inside
/// [SupabasePeopleApi._guard] and returned as an [ApiFailure].
class _Fail implements Exception {
  const _Fail(this.code);
  final String code;
}
