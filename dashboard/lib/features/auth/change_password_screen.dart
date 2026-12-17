import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/auth/auth_widgets.dart';
import 'package:mapskart_dashboard/features/auth/mfa_screen.dart';
import 'package:mapskart_dashboard/features/auth/new_password_form.dart';
import 'package:material_ui/material_ui.dart';

/// Shown after sign-in when an Admin set the password
/// (`must_change_password`).
class ChangePasswordScreen extends ConsumerWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return AuthShell(
      children: [
        AuthHeading(
          title: l10n.changePasswordTitle,
          body: l10n.changePasswordBody,
        ),
        NewPasswordForm(
          onSubmit: ref.read(authControllerProvider.notifier).changePassword,
          failureText: (l10n, failure) =>
              authFailureText(l10n, failure, wrongLogin: l10n.errGeneric),
        ),
        const UseDifferentAccount(),
      ],
    );
  }
}
