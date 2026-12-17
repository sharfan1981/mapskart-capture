import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/supabase/supabase_client_provider.dart';
import 'package:mapskart_dashboard/features/overview/overview_api.dart';
import 'package:mapskart_dashboard/features/overview/supabase_overview_api.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:mapskart_dashboard/features/trees/trees_providers.dart';

final overviewApiProvider = Provider<OverviewApi>(
  (ref) => SupabaseOverviewApi(ref.watch(supabaseClientProvider)),
);

/// The current time, for "synced 5 min ago". Tests override it.
final overviewNowProvider = Provider<DateTime>((ref) => DateTime.now());

/// The Overview numbers for the current scope and role: one server call.
final overviewProvider = FutureProvider<Result<Overview, ApiFailure>>((ref) {
  ref.watch(sessionUserIdProvider);
  return ref
      .watch(overviewApiProvider)
      .load(ref.watch(scopeProvider), ref.watch(roleProvider));
});

/// The pins of the map preview: every located tree in scope, no filters.
final overviewPointsProvider =
    FutureProvider<Result<List<TreePoint>, ApiFailure>>((ref) {
      ref.watch(sessionUserIdProvider);
      return ref
          .watch(treesApiProvider)
          .mapPoints(TreeQuery(scope: ref.watch(scopeProvider)));
    });
