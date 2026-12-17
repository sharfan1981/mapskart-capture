import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/overview/overview_api.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/supabase_trees_api.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// [OverviewApi] on the `dashboard_overview` RPC and the `tree_rows` view.
/// Both run as the caller (security invoker), so row-level security
/// decides what comes back.
class SupabaseOverviewApi implements OverviewApi {
  SupabaseOverviewApi(this._client);

  final SupabaseClient _client;

  static const _waitingStates = ['new', 'resubmitted'];

  @override
  Future<Result<Overview, ApiFailure>> load(
    ProjectScope scope,
    Role role,
  ) async {
    try {
      final (json, attention) = await (
        _client.rpc<dynamic>(
          'dashboard_overview',
          params: {'p_project': scope.projectId},
        ),
        _attention(scope, role),
      ).wait;
      if (json is! Map<String, dynamic>) {
        return const Err(ApiFailure('server'));
      }
      return Ok(parseOverview(json, attention));
    } on Object catch (e) {
      return Err(ApiFailure.fromError(e));
    }
  }

  PostgrestFilterBuilder<List<Map<String, dynamic>>> _rows(ProjectScope scope) {
    final b = _client.from('tree_rows').select(SupabaseTreesApi.rowColumns);
    return switch (scope.projectId) {
      final id? => b.eq('project_id', id),
      null => b,
    };
  }

  Future<List<TreeRow>> _attention(ProjectScope scope, Role role) async {
    const n = OverviewApi.attentionCount;
    if (role == Role.user) {
      // RLS gives a User their own trees only.
      final rows = await _rows(scope)
          .eq('review_state', 'sent_back')
          .order('synced_at', ascending: false)
          .order('id')
          .limit(n);
      return [for (final r in rows) SupabaseTreesApi.parseRow(r)];
    }
    final flagged = await _rows(scope)
        .inFilter('review_state', _waitingStates)
        .gt('qc_flags', 0)
        .order('synced_at', ascending: false)
        .order('id')
        .limit(n);
    final out = [for (final r in flagged) SupabaseTreesApi.parseRow(r)];
    if (out.length >= n) return out;
    final rest = await _rows(scope)
        .inFilter('review_state', _waitingStates)
        .eq('qc_flags', 0)
        .order('synced_at', ascending: false)
        .order('id')
        .limit(n - out.length);
    return [...out, for (final r in rest) SupabaseTreesApi.parseRow(r)];
  }

  /// The [Overview] for the RPC's [json] and the [attention] rows.
  static Overview parseOverview(
    Map<String, dynamic> json,
    List<TreeRow> attention,
  ) {
    int num0(Object? v) => (v as num?)?.toInt() ?? 0;
    DateTime? time(Object? v) => v is String ? DateTime.tryParse(v) : null;
    List<Map<String, dynamic>> list(Object? v) => [
      if (v is List) ...v.whereType<Map<String, dynamic>>(),
    ];
    return Overview(
      captured: num0(json['captured']),
      capturedWeek: num0(json['captured_week']),
      approved: num0(json['approved']),
      waiting: num0(json['waiting']),
      qcFlagged: num0(json['qc_flagged']),
      sentBack: num0(json['sent_back']),
      pendingOnPhones: num0(json['pending_on_phones']),
      perDay: [
        for (final d in list(json['per_day']))
          DayCount(day: d['day'] as String, n: num0(d['n'])),
      ],
      byCollector: [
        for (final c in list(json['by_collector']))
          CollectorStat(
            userId: c['user_id'] as String?,
            name: c['name'] as String? ?? '',
            trees: num0(c['trees']),
            fixes: num0(c['fixes']),
            lastSync: time(c['last_sync']),
          ),
      ],
      byProject: [
        for (final p in list(json['by_project']))
          ProjectStat(
            projectId: p['project_id'] as String,
            name: p['name'] as String? ?? '',
            organisation: p['organisation'] as String?,
            zones: num0(p['zones']),
            trees: num0(p['trees']),
            fixes: num0(p['fixes']),
            lastSync: time(p['last_sync']),
          ),
      ],
      attention: attention,
    );
  }
}
