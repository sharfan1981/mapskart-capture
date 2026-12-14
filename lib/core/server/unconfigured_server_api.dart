import 'dart:typed_data';

import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_core/mapskart_core.dart';

/// No server in this build: every call says so honestly.
class UnconfiguredServerApi implements ServerApi {
  const UnconfiguredServerApi();

  static const _err = Err<Never, ServerFailure>(
    ServerFailure('not_configured'),
  );

  @override
  String? get currentUserId => null;

  @override
  Future<Result<String, ServerFailure>> signIn(
    String email,
    String password,
  ) async => _err;

  @override
  Future<Result<void, ServerFailure>> changePassword(
    String newPassword,
  ) async => _err;

  @override
  Future<void> signOut() async {}

  @override
  Future<Result<Profile, ServerFailure>> myProfile() async => _err;

  @override
  Future<Result<List<Membership>, ServerFailure>> myProjects() async => _err;

  @override
  Future<Result<int, ServerFailure>> myTagHighWater(String projectId) async =>
      _err;

  @override
  Future<Result<void, ServerFailure>> uploadPhoto(
    String path,
    Uint8List jpeg,
  ) async => _err;

  @override
  Future<Result<PushOutcome, ServerFailure>> syncPush(
    String projectId,
    List<Map<String, Object?>> items,
  ) async => _err;

  @override
  Future<Result<List<ReviewUpdate>, ServerFailure>> myReviewsSince(
    DateTime? since,
  ) async => _err;

  @override
  Future<Result<Map<String, Object?>, ServerFailure>> plantnetIdentify(
    List<({Uint8List jpeg, String organ})> images, {
    String? project,
  }) async => _err;
}
