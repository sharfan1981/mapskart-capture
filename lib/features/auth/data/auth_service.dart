import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthFailure extends Failure {
  const AuthFailure(super.code, {super.cause});
}

/// A signed-in collector and the project they are working on.
class Session {
  const Session({
    required this.staffId,
    required this.displayName,
    required this.role,
    required this.projectName,
  });

  factory Session.fromJson(Map<String, Object?> json) => Session(
    staffId: json['staffId']! as String,
    displayName: json['displayName']! as String,
    role: json['role']! as String,
    projectName: json['projectName']! as String,
  );

  final String staffId;
  final String displayName;
  final String role;
  final String projectName;

  String get initials {
    final words = displayName
        .split(RegExp(r'[\s._@-]+'))
        .where((w) => w.isNotEmpty);
    return words.take(2).map((w) => w[0].toUpperCase()).join();
  }

  Map<String, Object?> toJson() => {
    'staffId': staffId,
    'displayName': displayName,
    'role': role,
    'projectName': projectName,
  };
}

/// Signs collectors in. Replace [StubAuthService] with the Mapskart API.
abstract interface class AuthService {
  Future<Result<Session, AuthFailure>> signIn(String staffId, String password);
}

/// Accepts any non-empty staff ID and password. NOT real authentication:
/// it exists so the field flow can be used before the API is ready.
class StubAuthService implements AuthService {
  const StubAuthService();

  @override
  Future<Result<Session, AuthFailure>> signIn(
    String staffId,
    String password,
  ) async {
    final id = staffId.trim();
    if (id.isEmpty || password.isEmpty) {
      return const Err(AuthFailure('missing_credentials'));
    }
    final name = id.contains('@') ? id.split('@').first : id;
    return Ok(
      Session(
        staffId: id,
        displayName: name,
        role: 'Landscape data collector',
        projectName: 'POC Nilai',
      ),
    );
  }
}

final authServiceProvider = Provider<AuthService>(
  (ref) => const StubAuthService(),
);

/// Current session; null when signed out. Single write path for sign-in.
class SessionNotifier extends Notifier<Session?> {
  static const _key = 'session.v1';
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  Session? build() {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      return Session.fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
    } on FormatException {
      return null;
    }
  }

  Future<Result<Session, AuthFailure>> signIn(
    String staffId,
    String password, {
    required bool keepSignedIn,
  }) async {
    final result = await ref
        .read(authServiceProvider)
        .signIn(staffId, password);
    if (result case Ok(:final value)) {
      if (keepSignedIn) {
        await _prefs.setString(_key, jsonEncode(value.toJson()));
      } else {
        await _prefs.remove(_key);
      }
      state = value;
    }
    return result;
  }

  Future<void> signOut() async {
    await _prefs.remove(_key);
    state = null;
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, Session?>(
  SessionNotifier.new,
);
