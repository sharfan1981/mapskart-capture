import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/core/router.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/auth/auth_widgets.dart';
import 'package:mapskart_dashboard/features/auth/mfa_screen.dart';
import 'package:mapskart_dashboard/features/auth/new_password_form.dart';
import 'package:material_ui/material_ui.dart';

/// Where the reset email's link lands (`/#/set-password`). The link gives a
/// recovery session; saving updates the password and continues into the
/// dashboard by the usual stages.
///
/// The recovery session is aal1. GoTrue refuses a password change at aal1
/// for someone with a verified 2-step factor (Admins, Super Admins), so
/// for them the screen asks for the 6-digit code inline, then saves.
class SetPasswordScreen extends ConsumerStatefulWidget {
  const SetPasswordScreen({super.key});

  @override
  ConsumerState<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends ConsumerState<SetPasswordScreen> {
  /// The new password, held while the 6-digit code is asked for.
  String? _pending;
  String? _error;

  AuthController get _auth => ref.read(authControllerProvider.notifier);

  Future<Result<void, ApiFailure>> _save(String password) async {
    if (_auth.needsCodeToChangePassword) {
      setState(() {
        _pending = password;
        _error = null;
      });
      return const Ok(null);
    }
    final result = await _auth.changePassword(password);
    if (!mounted) return result;
    switch (result) {
      case Ok():
        context.go(Routes.home);
      case Err(failure: ApiFailure(code: 'needs_aal2')):
        setState(() {
          _pending = password;
          _error = null;
        });
        return const Ok(null);
      case Err():
    }
    return result;
  }

  Future<void> _afterCode() async {
    final password = _pending;
    if (password == null) return;
    final result = await _auth.changePassword(password);
    if (!mounted) return;
    final l10n = context.l10n;
    switch (result) {
      case Ok():
        context.go(Routes.home);
      case Err(:final failure):
        setState(() {
          _pending = null;
          _error = _failureText(l10n, failure);
        });
    }
  }

  // No session means the link was used up or has expired.
  static String _failureText(AppLocalizations l10n, ApiFailure failure) =>
      authFailureText(l10n, failure, wrongLogin: l10n.setPasswordLinkExpired);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pending = _pending != null;
    return AuthShell(
      children: [
        AuthHeading(
          title: l10n.setPasswordTitle,
          body: pending ? l10n.setPasswordCodeBody : l10n.setPasswordBody,
        ),
        if (pending)
          CodeEntry(key: const Key('setPasswordCode'), onVerified: _afterCode)
        else ...[
          if (_error case final e?) AuthError(e),
          NewPasswordForm(onSubmit: _save, failureText: _failureText),
        ],
        TextButton(
          onPressed: () => context.go(Routes.signIn),
          child: Text(l10n.backToSignIn),
        ),
      ],
    );
  }
}
