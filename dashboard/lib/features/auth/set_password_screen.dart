import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/core/router.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/auth/auth_widgets.dart';
import 'package:mapskart_dashboard/features/auth/new_password_form.dart';
import 'package:material_ui/material_ui.dart';

/// Where the reset email's link lands (`/#/set-password`). The link gives a
/// recovery session; saving updates the password and continues into the
/// dashboard by the usual stages.
class SetPasswordScreen extends ConsumerWidget {
  const SetPasswordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return AuthShell(
      children: [
        AuthHeading(title: l10n.setPasswordTitle, body: l10n.setPasswordBody),
        NewPasswordForm(
          onSubmit: (password) async {
            final result = await ref
                .read(authControllerProvider.notifier)
                .changePassword(password);
            if (result is Ok && context.mounted) context.go(Routes.home);
            return result;
          },
          // No session means the link was used up or has expired.
          failureText: (l10n, failure) => authFailureText(
            l10n,
            failure,
            wrongLogin: l10n.setPasswordLinkExpired,
          ),
        ),
        TextButton(
          onPressed: () => context.go(Routes.signIn),
          child: Text(l10n.backToSignIn),
        ),
      ],
    );
  }
}
