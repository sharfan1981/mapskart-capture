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
  const SignedOut();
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
    // A failed read (offline, server) falls back to the sign-in screen;
    // the kept session is untouched and signing in again picks it up.
    final Me me;
    switch (await _api.me()) {
      case Ok(:final value):
        me = value;
      case Err():
        return const SignedOut();
    }
    if (me.mustChangePassword) return const MustChangePassword();
    if (!me.hasAccess) return const NoAccess();
    if (me.needsTwoStep && _api.aal().current != 'aal2') {
      return await _api.totpFactorId() == null
          ? const NeedsMfaEnrol()
          : const NeedsMfa();
    }
    return Ready(me);
  }

  /// Re-reads the server and sets the stage.
  Future<void> refresh() async {
    state = AsyncData(await _resolve());
  }

  /// [login] is an email or a staff ID.
  Future<Result<void, ApiFailure>> signIn(String login, String password) async {
    final r = await _api.signIn(loginEmailFor(login), password);
    if (r is Ok) await refresh();
    return r;
  }

  Future<void> signOut() async {
    await _api.signOut();
    state = const AsyncData(SignedOut());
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
    final id = factorId ?? await _api.totpFactorId();
    if (id == null) return const Err(ApiFailure('invalid'));
    final r = await _api.verifyTotp(id, code);
    if (r is Ok) await refresh();
    return r;
  }
}
