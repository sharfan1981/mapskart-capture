import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';

/// Trees captured on one day (Asia/Kuala_Lumpur).
class DayCount {
  const DayCount({required this.day, required this.n});

  /// `YYYY-MM-DD`.
  final String day;
  final int n;
}

/// One collector's row in "Collectors this week".
class CollectorStat {
  const CollectorStat({
    required this.name,
    required this.trees,
    required this.fixes,
    this.userId,
    this.lastSync,
  });

  final String? userId;
  final String name;
  final int trees;

  /// Trees currently sent back.
  final int fixes;
  final DateTime? lastSync;
}

/// One project's row in "Projects".
class ProjectStat {
  const ProjectStat({
    required this.projectId,
    required this.name,
    required this.zones,
    required this.trees,
    required this.fixes,
    this.organisation,
    this.lastSync,
  });

  final String projectId;
  final String name;
  final String? organisation;
  final int zones;
  final int trees;
  final int fixes;
  final DateTime? lastSync;
}

/// What `dashboard_overview` returns, plus the attention list.
class Overview {
  const Overview({
    required this.captured,
    required this.capturedWeek,
    required this.approved,
    required this.waiting,
    required this.qcFlagged,
    required this.sentBack,
    required this.pendingOnPhones,
    required this.perDay,
    this.byCollector = const [],
    this.byProject = const [],
    this.attention = const [],
  });

  final int captured;
  final int capturedWeek;
  final int approved;

  /// New and resubmitted trees.
  final int waiting;

  /// Waiting trees with a warn or fail QC result.
  final int qcFlagged;
  final int sentBack;

  /// Records still on phones (devices' pending counts).
  final int pendingOnPhones;

  /// The last 14 days, oldest first; today is last.
  final List<DayCount> perDay;
  final List<CollectorStat> byCollector;
  final List<ProjectStat> byProject;

  /// The newest trees that need a look, at most [OverviewApi.attentionCount].
  final List<TreeRow> attention;

  /// Approved as a share of captured, 0 to 100.
  double get approvedPercent => captured == 0 ? 0 : approved * 100 / captured;
}

/// What Overview reads from the server. Supabase implements it in
/// `supabase_overview_api.dart`; tests use a fake. Row-level security
/// scopes every number to what the caller may see.
abstract interface class OverviewApi {
  static const attentionCount = 4;

  /// The numbers for [scope] in one `dashboard_overview` call, plus the
  /// attention list for [role]: the newest waiting trees (QC flagged
  /// first) for an Admin or Super Admin, the caller's sent-back trees for
  /// a User.
  Future<Result<Overview, ApiFailure>> load(ProjectScope scope, Role role);
}
