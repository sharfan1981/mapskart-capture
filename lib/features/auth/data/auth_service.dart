import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_capture/features/trees/data/legacy_adoption.dart';
import 'package:mapskart_capture/features/trees/data/tag_counter.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Codes: `missing_credentials`, `no_projects`, `too_short`, plus the
/// [ServerFailure] codes (`invalid_credentials`, `offline`, ...).
class AuthFailure extends Failure {
  const AuthFailure(super.code, {super.cause});
}

/// A signed-in user, their projects and the one they are working on.
class Session {
  const Session({
    required this.userId,
    required this.displayName,
    this.staffId,
    // Order as in the plan's interface.
    // ignore: always_put_required_named_parameters_first
    required this.memberships,
    this.activeProjectId,
    this.mustChangePassword = false,
  });

  factory Session.fromJson(Map<String, Object?> json) => Session(
    userId: json['userId']! as String,
    displayName: json['displayName']! as String,
    staffId: json['staffId'] as String?,
    memberships: [
      for (final m in json['memberships']! as List)
        _membershipFromJson((m as Map).cast<String, Object?>()),
    ],
    activeProjectId: json['activeProjectId'] as String?,
    mustChangePassword: json['mustChangePassword'] as bool? ?? false,
  );

  final String userId;
  final String displayName;
  final String? staffId;
  final List<Membership> memberships;
  final String? activeProjectId;
  final bool mustChangePassword;

  /// The membership for [activeProjectId]; null before a project is chosen.
  Membership? get active =>
      memberships.where((m) => m.projectId == activeProjectId).firstOrNull;

  String get projectName => active?.projectName ?? '';

  /// `admin` or `user`; empty before a project is chosen.
  String get role => active?.role ?? '';

  String get initials {
    final words = displayName
        .split(RegExp(r'[\s._@-]+'))
        .where((w) => w.isNotEmpty);
    return words.take(2).map((w) => w[0].toUpperCase()).join();
  }

  Session copyWith({
    String? activeProjectId,
    bool? mustChangePassword,
    List<Membership>? memberships,
  }) => Session(
    userId: userId,
    displayName: displayName,
    staffId: staffId,
    memberships: memberships ?? this.memberships,
    activeProjectId: activeProjectId ?? this.activeProjectId,
    mustChangePassword: mustChangePassword ?? this.mustChangePassword,
  );

  Map<String, Object?> toJson() => {
    'userId': userId,
    'displayName': displayName,
    'staffId': staffId,
    'memberships': [for (final m in memberships) _membershipToJson(m)],
    'activeProjectId': activeProjectId,
    'mustChangePassword': mustChangePassword,
  };
}

Map<String, Object?> _membershipToJson(Membership m) => {
  'projectId': m.projectId,
  'projectName': m.projectName,
  'role': m.role,
  'tagPrefix': m.tagPrefix,
  'collectorCode': m.collectorCode,
};

Membership _membershipFromJson(Map<String, Object?> j) => Membership(
  projectId: j['projectId']! as String,
  projectName: j['projectName']! as String,
  role: j['role']! as String,
  tagPrefix: j['tagPrefix']! as String,
  collectorCode: j['collectorCode']! as String,
);

/// Signs users in and keeps their server session.
abstract interface class AuthService {
  Future<Result<Session, AuthFailure>> signIn(
    String staffIdOrEmail,
    String password,
  );
  Future<Result<void, AuthFailure>> changePassword(String newPassword);
  Future<Result<List<Membership>, AuthFailure>> memberships();
  Future<void> signOut();
}

/// Real sign-in through [ServerApi].
class ServerAuthService implements AuthService {
  const ServerAuthService(this._api);
  final ServerApi _api;

  static AuthFailure _auth(ServerFailure f) =>
      AuthFailure(f.code, cause: f.cause);

  @override
  Future<Result<Session, AuthFailure>> signIn(
    String staffIdOrEmail,
    String password,
  ) async {
    if (staffIdOrEmail.trim().isEmpty || password.isEmpty) {
      return const Err(AuthFailure('missing_credentials'));
    }
    final signedIn = await _api.signIn(loginEmailFor(staffIdOrEmail), password);
    if (signedIn case Err(:final failure)) return Err(_auth(failure));

    final Profile p;
    switch (await _api.myProfile()) {
      case Ok(:final value):
        p = value;
      case Err(:final failure):
        return await _signOutWith(_auth(failure));
    }
    final List<Membership> ms;
    switch (await _api.myProjects()) {
      case Ok(:final value) when value.isNotEmpty:
        ms = value;
      case Ok():
        return await _signOutWith(const AuthFailure('no_projects'));
      case Err(:final failure):
        return await _signOutWith(_auth(failure));
    }
    return Ok(
      Session(
        userId: p.userId,
        displayName: p.displayName,
        staffId: p.staffId,
        memberships: ms,
        activeProjectId: ms.length == 1 ? ms.single.projectId : null,
        mustChangePassword: p.mustChangePassword,
      ),
    );
  }

  Future<Result<Session, AuthFailure>> _signOutWith(AuthFailure f) async {
    await _api.signOut();
    return Err(f);
  }

  @override
  Future<Result<void, AuthFailure>> changePassword(String newPassword) async =>
      switch (await _api.changePassword(newPassword)) {
        Ok() => const Ok(null),
        Err(:final failure) => Err(_auth(failure)),
      };

  @override
  Future<Result<List<Membership>, AuthFailure>> memberships() async =>
      switch (await _api.myProjects()) {
        Ok(:final value) => Ok(value),
        Err(:final failure) => Err(_auth(failure)),
      };

  @override
  Future<void> signOut() => _api.signOut();
}

/// Accepts any non-empty staff ID and password. NOT real authentication:
/// used by builds without a server configured.
class StubAuthService implements AuthService {
  const StubAuthService();

  static const membership = Membership(
    projectId: '00000000-0000-4000-8000-000000000001',
    projectName: 'POC Nilai',
    role: 'user',
    tagPrefix: 'T-',
    collectorCode: 'XX',
  );

  @override
  Future<Result<Session, AuthFailure>> signIn(
    String staffIdOrEmail,
    String password,
  ) async {
    final id = staffIdOrEmail.trim();
    if (id.isEmpty || password.isEmpty) {
      return const Err(AuthFailure('missing_credentials'));
    }
    final email = id.contains('@');
    return Ok(
      Session(
        userId: 'local',
        displayName: email ? id.split('@').first : id,
        staffId: email ? null : id,
        memberships: const [membership],
        activeProjectId: membership.projectId,
      ),
    );
  }

  @override
  Future<Result<void, AuthFailure>> changePassword(String newPassword) async =>
      const Ok(null);

  @override
  Future<Result<List<Membership>, AuthFailure>> memberships() async =>
      const Ok([membership]);

  @override
  Future<void> signOut() async {}
}

final authServiceProvider = Provider<AuthService>(
  (ref) => ref.watch(serverConfigProvider).isConfigured
      ? ServerAuthService(ref.watch(serverApiProvider))
      : const StubAuthService(),
);

/// Current session; null when signed out. Single write path for sign-in.
class SessionNotifier extends Notifier<Session?> {
  static const _key = 'session.v2';

  /// The stub-era session; unreadable now, so it is removed.
  static const _oldKey = 'session.v1';

  /// Set while a session is kept in memory only; the next cold start
  /// signs the server session out.
  static const _ephemeralKey = 'session.ephemeral';
  static const minPasswordLength = 8;

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);
  AuthService get _auth => ref.read(authServiceProvider);

  /// Whether changes to the session are written to prefs.
  bool _keep = false;

  @override
  Session? build() {
    if (_prefs.containsKey(_oldKey)) unawaited(_prefs.remove(_oldKey));
    if (_prefs.getBool(_ephemeralKey) ?? false) {
      unawaited(_prefs.remove(_ephemeralKey));
      unawaited(_auth.signOut());
      return null;
    }
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    final Session session;
    try {
      session = Session.fromJson(
        (jsonDecode(raw) as Map).cast<String, Object?>(),
      );
    } on Object {
      return null;
    }
    _keep = true;
    // No network call here: start works offline. Refresh in the background.
    unawaited(Future.microtask(refreshMemberships));
    return session;
  }

  /// The single write path once signed in. When [value] makes a project
  /// active, that project is prepared first (see [_activate]), so no draft
  /// can be numbered before old records are adopted.
  Future<void> _set(Session? value) async {
    final project = value?.active;
    if (project != null && project.projectId != state?.activeProjectId) {
      await _activate(project, value!.userId);
      if (!ref.mounted) return;
    }
    state = value;
    if (value != null && _keep) {
      await _prefs.setString(_key, jsonEncode(value.toJson()));
    }
  }

  /// Raises the tag counter to the server's high-water mark (kept as is
  /// when the server can't say), then adopts records made before sign-in.
  Future<void> _activate(Membership project, String collectorId) async {
    final tags = ref.read(tagCounterProvider);
    await refreshTagHighWater(
      tags,
      ref.read(serverApiProvider),
      project.projectId,
    );
    await adoptLegacyRecords(
      ref.read(treeRepositoryProvider),
      tags,
      project: project,
      collectorId: collectorId,
    );
  }

  Future<Result<Session, AuthFailure>> signIn(
    String staffIdOrEmail,
    String password, {
    required bool keepSignedIn,
  }) async {
    final result = await _auth.signIn(staffIdOrEmail, password);
    if (result case Ok(:final value)) {
      _keep = keepSignedIn;
      if (keepSignedIn) {
        await _prefs.remove(_ephemeralKey);
      } else {
        await _prefs.remove(_key);
        await _prefs.setBool(_ephemeralKey, true);
      }
      await _set(value);
    }
    return result;
  }

  Future<void> chooseProject(String projectId) async {
    final s = state;
    if (s == null || !s.memberships.any((m) => m.projectId == projectId)) {
      return;
    }
    await _set(s.copyWith(activeProjectId: projectId));
  }

  Future<Result<void, AuthFailure>> changePassword(String newPassword) async {
    if (newPassword.length < minPasswordLength) {
      return const Err(AuthFailure('too_short'));
    }
    final result = await _auth.changePassword(newPassword);
    if (result is Ok && state != null) {
      await _set(state!.copyWith(mustChangePassword: false));
    }
    return result;
  }

  /// Best effort: keeps the old list when the server can't be reached.
  Future<void> refreshMemberships() async {
    if (state == null) return;
    final result = await _auth.memberships();
    final s = ref.mounted ? state : null;
    if (s == null) return;
    if (result case Ok(value: final ms)) {
      final stillActive = ms.any((m) => m.projectId == s.activeProjectId);
      await _set(
        Session(
          userId: s.userId,
          displayName: s.displayName,
          staffId: s.staffId,
          memberships: ms,
          activeProjectId: stillActive
              ? s.activeProjectId
              : (ms.length == 1 ? ms.single.projectId : null),
          mustChangePassword: s.mustChangePassword,
        ),
      );
    }
  }

  Future<void> signOut() async {
    await _prefs.remove(_key);
    await _prefs.remove(_ephemeralKey);
    _keep = false;
    state = null;
    await _auth.signOut();
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, Session?>(
  SessionNotifier.new,
);
