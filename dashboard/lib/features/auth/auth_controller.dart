import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/supabase/supabase_client_provider.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/auth/supabase_auth_api.dart';

/// Where the person is in getting into the dashboard.
sealed class AuthStage {
  const AuthStage();
}

class SignedOut extends AuthStage {
  const SignedOut({this.explicit = false});

  /// True when the person chose to sign out (not a session that ran
  /// out): the page they were on is not kept for whoever signs in next.
  final bool explicit;
}

class MustChangePassword extends AuthStage {
  const MustChangePassword();
}

class NeedsMfaEnrol extends AuthStage {
  const NeedsMfaEnrol();
}

class NeedsMfa extends AuthStage {
  const NeedsMfa();
}

class NoAccess extends AuthStage {
  const NoAccess();
}

/// The account couldn't be read; the screen offers a retry.
class LoadFailed extends AuthStage {
  const LoadFailed(this.failure);
  final ApiFailure failure;
}

class Ready extends AuthStage {
  const Ready(this.me);
  final Me me;
}

final authApiProvider = Provider<AuthApi>(
  (ref) => SupabaseAuthApi(ref.watch(supabaseClientProvider)),
);

final authControllerProvider = AsyncNotifierProvider<AuthController, AuthStage>(
  AuthController.new,
);

/// Works out the [AuthStage] from the server and moves it on after sign-in,
/// password change and 2-step. The router redirects by it. The database
/// still enforces 2-step on Admin writes; this gate is for the screens.
class AuthController extends AsyncNotifier<AuthStage> {
  AuthApi get _api => ref.read(authApiProvider);

  @override
  Future<AuthStage> build() {
    final sub = _api.authChanges.listen((_) => unawaited(refresh()));
    ref.onDispose(sub.cancel);
    return _resolve();
  }

  Future<AuthStage> _resolve() async {
    try {
      return await _resolveStage();
    } on Object catch (e) {
      return LoadFailed(ApiFailure.fromError(e));
    }
  }

  Future<AuthStage> _resolveStage() async {
    final Me me;
    switch (await _api.me()) {
      case Ok(:final value):
        me = value;
      case Err(:final failure):
        return failure.code == 'unauthorized'
            ? const SignedOut()
            : LoadFailed(failure);
    }
    // Admins do 2-step first: GoTrue may need aal2 to change the password
    // of a user who has a verified factor.
    if (me.needsTwoStep && _api.aal().current != 'aal2') {
      return switch (await _api.totpFactorId()) {
        Ok(value: null) => const NeedsMfaEnrol(),
        Ok() => const NeedsMfa(),
        Err(:final failure) => LoadFailed(failure),
      };
    }
    if (me.mustChangePassword) return const MustChangePassword();
    if (!me.hasAccess) return const NoAccess();
    return Ready(me);
  }

  /// Re-reads the server and sets the stage. Never throws.
  Future<void> refresh() async {
    state = AsyncData(await _resolve());
  }

  /// [login] is an email or a staff ID. If the sign-in works but the
  /// account can't be read, the session is dropped and the failure returned,
  /// so the sign-in screen can show it.
  Future<Result<void, ApiFailure>> signIn(String login, String password) async {
    final r = await _api.signIn(loginEmailFor(login), password);
    if (r is Err) return r;
    final stage = await _resolve();
    if (stage is LoadFailed) {
      try {
        await _api.signOut();
      } on Object {
        // Offline: the failure below is what the person needs to see.
      }
      state = const AsyncData(SignedOut());
      return Err(stage.failure);
    }
    state = AsyncData(stage);
    return const Ok(null);
  }

  /// The person chose to sign out (the shell, or "Use a different
  /// account"): the page they were on is dropped.
  Future<void> signOut() async {
    try {
      await _api.signOut();
    } on Object {
      // Whatever went wrong, the person ends up signed out.
    }
    state = const AsyncData(SignedOut(explicit: true));
  }

  /// True when the session must reach aal2 before the password can
  /// change: the person has a verified 2-step factor and hasn't entered a
  /// code yet (as after a reset link, which signs in at aal1).
  bool get needsCodeToChangePassword {
    final aal = _api.aal();
    return aal.next == 'aal2' && aal.current != 'aal2';
  }

  Future<Result<void, ApiFailure>> changePassword(String password) async {
    final r = await _api.changePassword(password);
    if (r is Ok) await refresh();
    return r;
  }

  /// Checks the 6-digit [code] for the enrolled factor, or for
  /// [factorId] when enrolling.
  Future<Result<void, ApiFailure>> verifyCode(
    String code, {
    String? factorId,
  }) async {
    final String id;
    if (factorId != null) {
      id = factorId;
    } else {
      switch (await _api.totpFactorId()) {
        case Ok(value: final found?):
          id = found;
        case Ok():
          return const Err(ApiFailure('invalid'));
        case Err(:final failure):
          return Err(failure);
      }
    }
    final r = await _api.verifyTotp(id, code);
    if (r is Ok) await refresh();
    return r;
  }
}
