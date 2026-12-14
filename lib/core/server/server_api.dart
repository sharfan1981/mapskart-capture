import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_capture/core/server/supabase_server_api.dart';
import 'package:mapskart_capture/core/server/unconfigured_server_api.dart';
import 'package:mapskart_core/mapskart_core.dart';

/// A failed server call. Codes: `offline`, `invalid_credentials`,
/// `session_expired`, `not_member`, `invalid`, `not_configured`, `server`;
/// from `plantnet_identify` also `quota`, `upstream` and `bad_key`.
class ServerFailure extends Failure {
  const ServerFailure(super.code, {super.cause});
}

/// One project the signed-in user belongs to (a row of `my_projects()`).
class Membership {
  const Membership({
    required this.projectId,
    required this.projectName,
    required this.role,
    required this.tagPrefix,
    required this.collectorCode,
  });

  final String projectId;
  final String projectName;

  /// `admin` or `user`.
  final String role;
  final String tagPrefix;
  final String collectorCode;
}

/// The signed-in user's own profile row.
class Profile {
  const Profile({
    required this.userId,
    required this.displayName,
    this.staffId,
    // Order as in the plan's interface.
    // ignore: always_put_required_named_parameters_first
    required this.mustChangePassword,
  });

  final String userId;
  final String displayName;
  final String? staffId;
  final bool mustChangePassword;
}

/// The server's answer to one `sync_push` call.
class PushOutcome {
  const PushOutcome({required this.accepted, required this.rejected});

  final Set<String> accepted;

  /// Record id → rejection code (`duplicate_tag`, `invalid`, ...).
  final Map<String, String> rejected;
}

/// An Admin's review state for one tree (a row of `my_reviews_since()`).
class ReviewUpdate {
  const ReviewUpdate({
    required this.treeId,
    required this.state,
    this.note,
    // Order as in the plan's interface.
    // ignore: always_put_required_named_parameters_first
    required this.at,
  });

  final String treeId;
  final String state;
  final String? note;
  final DateTime at;
}

/// Every call the app makes to the Mapskart server goes through here.
abstract interface class ServerApi {
  /// Null when there is no session.
  String? get currentUserId;

  /// Returns the signed-in user's id.
  Future<Result<String, ServerFailure>> signIn(String email, String password);
  Future<Result<void, ServerFailure>> changePassword(String newPassword);
  Future<void> signOut();
  Future<Result<Profile, ServerFailure>> myProfile();
  Future<Result<List<Membership>, ServerFailure>> myProjects();
  Future<Result<int, ServerFailure>> myTagHighWater(String projectId);

  /// Stores [jpeg] at [path] in the `tree-photos` bucket, overwriting.
  Future<Result<void, ServerFailure>> uploadPhoto(String path, Uint8List jpeg);
  Future<Result<PushOutcome, ServerFailure>> syncPush(
    String projectId,
    List<Map<String, Object?>> items,
  );

  /// All reviews when [since] is null.
  Future<Result<List<ReviewUpdate>, ServerFailure>> myReviewsSince(
    DateTime? since,
  );

  /// Raw Pl@ntNet JSON from the `plantnet_identify` Edge Function, for
  /// the Pl@ntNet [project] (the server's default when null). "No match"
  /// is an answer with empty `results`, not a failure; a function that
  /// isn't deployed (404) is `not_configured`.
  Future<Result<Map<String, Object?>, ServerFailure>> plantnetIdentify(
    List<({Uint8List jpeg, String organ})> images, {
    String? project,
  });
}

/// Supabase when the build is configured, else [UnconfiguredServerApi].
/// `main` initialises Supabase before this is first read.
final serverApiProvider = Provider<ServerApi>((ref) {
  final config = ref.watch(serverConfigProvider);
  return config.isConfigured
      ? SupabaseServerApi.fromInitialized()
      : const UnconfiguredServerApi();
});
