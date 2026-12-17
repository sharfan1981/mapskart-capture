import 'dart:typed_data';

import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_core/mapskart_core.dart';

/// In-memory [ServerApi] for tests.
///
/// - Set the public fields to choose canned answers.
/// - Every call is logged in [calls] as `(method, args)`.
/// - [failNext] makes the next call of one method fail once.
class FakeServerApi implements ServerApi {
  /// The session's user id; [signIn] sets it to [signInUserId] on success,
  /// [signOut] clears it.
  @override
  String? currentUserId;

  /// Accepted (email, password) pairs. Empty means any pair is accepted.
  Map<String, String> passwords = {};
  String signInUserId = 'user-1';

  Profile profile = const Profile(
    userId: 'user-1',
    displayName: 'Ahmad Rahman',
    staffId: 'AR123',
    mustChangePassword: false,
  );
  List<Membership> projects = const [
    Membership(
      projectId: '11111111-1111-4111-8111-111111111111',
      projectName: 'POC Nilai',
      role: 'user',
      tagPrefix: 'T-',
      collectorCode: 'AR',
    ),
  ];

  /// Project id → highest tag number on the server (0 when absent).
  Map<String, int> tagHighWater = {};

  /// Storage path → uploaded bytes.
  final Map<String, Uint8List> uploadedPhotos = {};

  /// Ids in this map are rejected with the code; every other item id is
  /// accepted. Used when [pushOutcome] is null.
  Map<String, String> rejectOnPush = {};

  /// When set, returned as-is from [syncPush].
  PushOutcome? pushOutcome;
  List<ReviewUpdate> reviews = [];
  Map<String, Object?> plantnetResult = {'results': <Object?>[]};

  final List<(String method, List<Object?> args)> calls = [];
  final Map<String, ServerFailure> _failNext = {};

  /// Makes the next call of [method] (e.g. `'syncPush'`) return [f].
  void failNext(String method, ServerFailure f) => _failNext[method] = f;

  /// Names of the methods called, in order.
  List<String> get methodsCalled => [for (final c in calls) c.$1];

  Result<T, ServerFailure> _answer<T>(
    String method,
    List<Object?> args,
    T Function() value,
  ) {
    calls.add((method, args));
    final f = _failNext.remove(method);
    return f == null ? Ok(value()) : Err(f);
  }

  @override
  Future<Result<String, ServerFailure>> signIn(
    String email,
    String password,
  ) async {
    calls.add(('signIn', [email, password]));
    final f = _failNext.remove('signIn');
    if (f != null) return Err(f);
    if (passwords.isNotEmpty && passwords[email] != password) {
      return const Err(ServerFailure('invalid_credentials'));
    }
    currentUserId = signInUserId;
    return Ok(signInUserId);
  }

  @override
  Future<Result<void, ServerFailure>> changePassword(
    String newPassword,
  ) async => _answer('changePassword', [newPassword], () {
    profile = Profile(
      userId: profile.userId,
      displayName: profile.displayName,
      staffId: profile.staffId,
      mustChangePassword: false,
    );
  });

  @override
  Future<void> signOut() async {
    calls.add(('signOut', const []));
    currentUserId = null;
  }

  @override
  Future<Result<Profile, ServerFailure>> myProfile() async =>
      _answer('myProfile', const [], () => profile);

  @override
  Future<Result<List<Membership>, ServerFailure>> myProjects() async =>
      _answer('myProjects', const [], () => projects);

  @override
  Future<Result<int, ServerFailure>> myTagHighWater(String projectId) async =>
      _answer('myTagHighWater', [
        projectId,
      ], () => tagHighWater[projectId] ?? 0);

  @override
  Future<Result<void, ServerFailure>> uploadPhoto(
    String path,
    Uint8List jpeg,
  ) async => _answer('uploadPhoto', [path, jpeg], () {
    uploadedPhotos[path] = jpeg;
  });

  @override
  Future<Result<PushOutcome, ServerFailure>> syncPush(
    String projectId,
    List<Map<String, Object?>> items,
  ) async => _answer('syncPush', [projectId, items], () {
    if (pushOutcome case final outcome?) return outcome;
    final ids = [
      for (final i in items) ((i['record']! as Map)['id']! as String),
    ];
    return PushOutcome(
      accepted: {
        for (final id in ids)
          if (!rejectOnPush.containsKey(id)) id,
      },
      rejected: {for (final id in ids) id: ?rejectOnPush[id]},
    );
  });

  @override
  Future<Result<List<ReviewUpdate>, ServerFailure>> myReviewsSince(
    DateTime? since,
  ) async => _answer('myReviewsSince', [since], () => reviews);

  @override
  Future<Result<Map<String, Object?>, ServerFailure>> plantnetIdentify(
    List<({Uint8List jpeg, String organ})> images, {
    String? project,
  }) async =>
      _answer('plantnetIdentify', [images, project], () => plantnetResult);
}
