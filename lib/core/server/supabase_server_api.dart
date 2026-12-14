import 'dart:async';
import 'dart:convert';
// SocketException only; on web the network surfaces as ClientException.
import 'dart:io' show SocketException;
import 'dart:typed_data';

import 'package:http/http.dart' show ClientException;
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// [ServerApi] over Supabase. The only file that imports `supabase_flutter`.
class SupabaseServerApi implements ServerApi {
  SupabaseServerApi(this._client);

  /// The client set up by [initialize].
  factory SupabaseServerApi.fromInitialized() =>
      SupabaseServerApi(Supabase.instance.client);

  /// Sets up Supabase once at app start (restores a kept session).
  static Future<void> initialize(ServerConfig config) =>
      Supabase.initialize(url: config.url, publishableKey: config.anonKey);

  static const photoBucket = 'tree-photos';

  final SupabaseClient _client;

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  Future<Result<String, ServerFailure>> signIn(String email, String password) =>
      _guard(() async {
        final res = await _client.auth.signInWithPassword(
          email: email,
          password: password,
        );
        final user = res.user;
        if (user == null) throw const _Fail('invalid_credentials');
        return user.id;
      });

  @override
  Future<Result<void, ServerFailure>> changePassword(String newPassword) =>
      _guard(() async {
        _requireUser();
        await _client.auth.updateUser(UserAttributes(password: newPassword));
      });

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on Object {
      // The local session is cleared even when the server can't be reached.
    }
  }

  @override
  Future<Result<Profile, ServerFailure>> myProfile() => _guard(() async {
    final uid = _requireUser();
    final row = await _client
        .from('profiles')
        .select('id, display_name, staff_id, must_change_password')
        .eq('id', uid)
        .maybeSingle();
    if (row == null) throw const _Fail('server', 'no profile row for user');
    return profileFromRow(row);
  });

  @override
  Future<Result<List<Membership>, ServerFailure>> myProjects() =>
      _guard(() async {
        _requireUser();
        final rows = await _client.rpc<List<dynamic>>('my_projects');
        return [
          for (final r in rows.cast<Map<String, dynamic>>())
            Membership(
              projectId: r['project_id'] as String,
              projectName: r['name'] as String,
              role: r['role'] as String,
              tagPrefix: r['tag_prefix'] as String,
              collectorCode: r['collector_code'] as String,
            ),
        ];
      });

  @override
  Future<Result<int, ServerFailure>> myTagHighWater(String projectId) =>
      _guard(() async {
        _requireUser();
        final n = await _client.rpc<num?>(
          'my_tag_high_water',
          params: {'p_project': projectId},
        );
        return n?.toInt() ?? 0;
      });

  @override
  Future<Result<void, ServerFailure>> uploadPhoto(
    String path,
    Uint8List jpeg,
  ) => _guard(() async {
    _requireUser();
    await _client.storage
        .from(photoBucket)
        .uploadBinary(
          path,
          jpeg,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
          ),
        );
  });

  @override
  Future<Result<PushOutcome, ServerFailure>> syncPush(
    String projectId,
    List<Map<String, Object?>> items,
  ) => _guard(() async {
    _requireUser();
    final res = await _client.rpc<Map<String, dynamic>>(
      'sync_push',
      params: {'p_project': projectId, 'p_items': items},
    );
    final accepted = (res['accepted'] as List<dynamic>? ?? const [])
        .cast<String>()
        .toSet();
    final rejected = <String, String>{
      // An item with no id can't be matched to a record; that record is
      // not in `accepted` either, so it simply stays queued.
      for (final r
          in (res['rejected'] as List<dynamic>? ?? const [])
              .cast<Map<String, dynamic>>())
        if (r['id'] case final String id) id: r['code'] as String,
    };
    return PushOutcome(accepted: accepted, rejected: rejected);
  });

  @override
  Future<Result<List<ReviewUpdate>, ServerFailure>> myReviewsSince(
    DateTime? since,
  ) => _guard(() async {
    _requireUser();
    final rows = await _client.rpc<List<dynamic>>(
      'my_reviews_since',
      params: {'p_since': since?.toUtc().toIso8601String()},
    );
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        ReviewUpdate(
          treeId: r['tree_id'] as String,
          state: r['state'] as String,
          note: r['note'] as String?,
          at: DateTime.parse(r['at'] as String),
        ),
    ];
  });

  @override
  Future<Result<Map<String, Object?>, ServerFailure>> plantnetIdentify(
    List<({Uint8List jpeg, String organ})> images, {
    String? project,
  }) => _guard(() async {
    _requireUser();
    // No match is 200 {results: []}; see supabase/functions/plantnet_identify.
    final res = await _client.functions.invoke(
      'plantnet_identify',
      body: {
        'images': [
          for (final i in images)
            {'data': base64Encode(i.jpeg), 'organ': i.organ},
        ],
        'project': ?project,
      },
    );
    return (res.data as Map).cast<String, Object?>();
  });

  String _requireUser() =>
      currentUserId ?? (throw const _Fail('session_expired'));

  /// Runs [call], turning every exception into a [ServerFailure].
  Future<Result<T, ServerFailure>> _guard<T>(Future<T> Function() call) async {
    try {
      return Ok(await call());
    } on Object catch (e) {
      return Err(mapServerError(e));
    }
  }
}

/// Parses a `profiles` row. `display_name` is nullable (accounts made by
/// hand), so it falls back to the staff ID, then to an empty string.
Profile profileFromRow(Map<String, dynamic> row) => Profile(
  userId: row['id'] as String,
  displayName:
      row['display_name'] as String? ?? row['staff_id'] as String? ?? '',
  staffId: row['staff_id'] as String?,
  mustChangePassword: row['must_change_password'] as bool,
);

/// Gotrue error codes that mean the session can't be refreshed.
const _expiredAuthCodes = {
  'refresh_token_not_found',
  'refresh_token_already_used',
  'session_not_found',
  'session_expired',
  'bad_jwt',
};

/// Maps an exception from the Supabase client to a [ServerFailure].
ServerFailure mapServerError(Object e) => switch (e) {
  _Fail(:final code, :final cause) => ServerFailure(code, cause: cause),
  SocketException() ||
  ClientException() ||
  TimeoutException() ||
  AuthRetryableFetchException() => ServerFailure('offline', cause: e),
  AuthSessionMissingException() => ServerFailure('session_expired', cause: e),
  AuthException(:final code) when _expiredAuthCodes.contains(code) =>
    ServerFailure('session_expired', cause: e),
  AuthException(statusCode: '401') => ServerFailure(
    'session_expired',
    cause: e,
  ),
  AuthException(statusCode: '400') => ServerFailure(
    'invalid_credentials',
    cause: e,
  ),
  PostgrestException(code: '42501') => ServerFailure('not_member', cause: e),
  PostgrestException(code: '22023') => ServerFailure('invalid', cause: e),
  // PGRST301/302/303: missing, invalid or expired JWT (HTTP 401).
  PostgrestException(:final code?)
      when code == '401' || code.startsWith('PGRST30') =>
    ServerFailure('session_expired', cause: e),
  StorageException(statusCode: '401') ||
  FunctionException(status: 401) => ServerFailure('session_expired', cause: e),
  // `plantnet_identify` answers (see supabase/functions/plantnet_identify).
  FunctionsFetchException() => ServerFailure('offline', cause: e),
  FunctionException(status: 400) => ServerFailure('invalid', cause: e),
  FunctionException(status: 429) => ServerFailure('quota', cause: e),
  // Pl@ntNet refused the server's key.
  FunctionException(status: 502, details: {'error': 'bad_key'}) =>
    ServerFailure('bad_key', cause: e),
  FunctionException(status: 502) => ServerFailure('upstream', cause: e),
  FunctionException(status: 503, details: {'error': 'not_configured'}) =>
    ServerFailure('not_configured', cause: e),
  // Supabase's answer when the function isn't deployed. Never "no match":
  // the function answers that as 200 {results: []}.
  FunctionException(status: 404) => ServerFailure('not_configured', cause: e),
  _ => ServerFailure('server', cause: e),
};

/// A failure decided in this adapter, thrown inside [SupabaseServerApi._guard].
class _Fail implements Exception {
  const _Fail(this.code, [this.cause]);
  final String code;
  final String? cause;
}
