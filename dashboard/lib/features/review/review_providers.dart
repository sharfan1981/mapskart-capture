import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:mapskart_core/mapskart_core.dart' hide SpeciesCheck, TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/supabase/supabase_client_provider.dart';
import 'package:mapskart_dashboard/features/review/review_api.dart';
import 'package:mapskart_dashboard/features/review/supabase_review_api.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';

final reviewApiProvider = Provider<ReviewApi>(
  (ref) => SupabaseReviewApi(ref.watch(supabaseClientProvider)),
);

/// One tree's review page data. Read again each time the page opens.
final FutureProviderFamily<Result<TreeReview, ApiFailure>, String>
treeReviewProvider = FutureProvider.autoDispose
    .family<Result<TreeReview, ApiFailure>, String>((ref, treeId) {
      ref.watch(sessionUserIdProvider);
      return ref.watch(reviewApiProvider).load(treeId);
    });

/// The ids waiting for review in a scope, oldest synced first.
final FutureProviderFamily<Result<List<String>, ApiFailure>, ProjectScope>
reviewQueueProvider = FutureProvider.autoDispose
    .family<Result<List<String>, ApiFailure>, ProjectScope>((ref, scope) {
      ref.watch(sessionUserIdProvider);
      return ref.watch(reviewApiProvider).queue(scope);
    });

/// A signed URL for a photo path (valid an hour; read again when the page
/// opens).
final FutureProviderFamily<Result<Uri, ApiFailure>, String> photoUrlProvider =
    FutureProvider.autoDispose.family<Result<Uri, ApiFailure>, String>((
      ref,
      path,
    ) {
      ref.watch(sessionUserIdProvider);
      return ref.watch(reviewApiProvider).photoUrl(path);
    });
