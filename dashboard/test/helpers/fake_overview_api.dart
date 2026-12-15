import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/overview/overview_api.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';

/// 14 days ending 2026-12-15, with [counts] (oldest first) or zeros.
List<DayCount> fakeDays([List<int>? counts]) {
  final n = counts ?? List.filled(14, 0);
  return [
    for (var i = 0; i < 14; i++)
      DayCount(
        day: DateTime.utc(2026, 12, 2 + i).toIso8601String().substring(0, 10),
        n: n[i],
      ),
  ];
}

/// An [OverviewApi] that serves [overview] (or [failure]) and records
/// every call.
class FakeOverviewApi implements OverviewApi {
  FakeOverviewApi({Overview? overview, this.failure})
    : overview = overview ?? _empty;

  static final _empty = Overview(
    captured: 0,
    capturedWeek: 0,
    approved: 0,
    waiting: 0,
    qcFlagged: 0,
    sentBack: 0,
    pendingOnPhones: 0,
    perDay: fakeDays(),
  );

  Overview overview;
  ApiFailure? failure;
  final List<(ProjectScope, Role)> calls = [];

  @override
  Future<Result<Overview, ApiFailure>> load(
    ProjectScope scope,
    Role role,
  ) async {
    calls.add((scope, role));
    return switch (failure) {
      final f? => Err(f),
      null => Ok(overview),
    };
  }
}
