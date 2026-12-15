import 'dart:async';

import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// [AuthApi] on Supabase Auth, `profiles` and the `my_projects()` RPC.
class SupabaseAuthApi implements AuthApi {
  SupabaseAuthApi(this._client, {String? Function()? redirectOrigin})
    : _redirectOrigin = redirectOrigin ?? _currentOrigin;

  final SupabaseClient _client;
  final String? Function() _redirectOrigin;

  static String? _currentOrigin() {
    final base = Uri.base;
    return base.scheme == 'http' || base.scheme == 'https' ? base.origin : null;
  }

  GoTrueClient get _auth => _client.auth;

  Future<Result<T, ApiFailure>> _guard<T>(Future<T> Function() run) async {
    try {
      return Ok(await run());
    } on Object catch (e) {
      return Err(ApiFailure.fromError(e));
    }
  }

  @override
  Future<Result<void, ApiFailure>> signIn(String email, String password) =>
      _guard(() => _auth.signInWithPassword(email: email, password: password));

  @override
  Future<void> signOut() async {
    // gotrue drops the local session before it calls the server, so a
    // network failure only means the server-side revoke didn't happen.
    // Never throw: the person must always get back to sign-in.
    try {
      await _auth.signOut();
    } on Object {
      try {
        await _auth.signOut();
      } on Object {
        // Nothing left to clear locally.
      }
    }
  }

  @override
  Future<Result<Me, ApiFailure>> me() async {
    final user = _auth.currentUser;
    if (user == null) return const Err(ApiFailure('unauthorized'));
    return await _guard(() => _read(user.id));
  }

  Future<Me> _read(String userId) async {
    final profile = await _client
        .from('profiles')
        .select('display_name, is_super_admin, must_change_password')
        .eq('id', userId)
        .single();
    final projects = await _client.rpc<List<dynamic>>('my_projects');
    return Me(
      userId: userId,
      displayName: (profile['display_name'] as String?) ?? '',
      isSuperAdmin: profile['is_super_admin'] == true,
      mustChangePassword: profile['must_change_password'] == true,
      memberships: [
        for (final p in projects.cast<Map<String, dynamic>>())
          Membership(
            projectId: p['project_id'] as String,
            projectName: p['name'] as String,
            role: p['role'] as String,
          ),
      ],
    );
  }

  @override
  Future<Result<void, ApiFailure>> changePassword(String password) =>
      _guard(() => _auth.updateUser(UserAttributes(password: password)));

  @override
  Future<Result<void, ApiFailure>> sendReset(String email) => _guard(
    () => _auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: switch (_redirectOrigin()) {
        final origin? => '$origin/#/set-password',
        null => null,
      },
    ),
  );

  @override
  Aal aal() {
    final r = _auth.mfa.getAuthenticatorAssuranceLevel();
    return (
      current: r.currentLevel?.name ?? 'aal1',
      next: r.nextLevel?.name ?? 'aal1',
    );
  }

  @override
  Future<Result<TotpEnrolment, ApiFailure>> enrolTotp() async {
    try {
      return await _enrolTotp();
    } on Object catch (e) {
      return Err(ApiFailure.fromError(e));
    }
  }

  Future<Result<TotpEnrolment, ApiFailure>> _enrolTotp() async {
    // An abandoned enrolment leaves an unverified factor that would block
    // a second enrol; clear those first.
    final factors = await _auth.mfa.listFactors();
    for (final f in factors.all) {
      if (f.factorType == FactorType.totp &&
          f.status == FactorStatus.unverified) {
        await _auth.mfa.unenroll(f.id);
      }
    }
    final r = await _auth.mfa.enroll(issuer: 'Mapskart Capture');
    final totp = r.totp;
    if (totp == null) return const Err(ApiFailure('server'));
    return Ok((factorId: r.id, uri: totp.uri, secret: totp.secret));
  }

  @override
  Future<Result<void, ApiFailure>> verifyTotp(String factorId, String code) =>
      _guard(
        () => _auth.mfa.challengeAndVerify(factorId: factorId, code: code),
      );

  @override
  Future<Result<String?, ApiFailure>> totpFactorId() => _guard(() async {
    // listFactors refreshes the session first, so it can fail offline.
    final factors = await _auth.mfa.listFactors();
    return factors.totp.isEmpty ? null : factors.totp.first.id;
  });

  @override
  Stream<AuthSignal> get authChanges => _auth.onAuthStateChange.expand(
    (s) => switch (s.event) {
      AuthChangeEvent.signedOut => [AuthSignal.signedOut],
      AuthChangeEvent.passwordRecovery => [AuthSignal.passwordRecovery],
      _ => const <AuthSignal>[],
    },
  );
}
