import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/auth/auth_widgets.dart';
import 'package:mapskart_dashboard/features/auth/mfa_screen.dart';
import 'package:material_ui/material_ui.dart';

/// The account couldn't be read (offline, server). Retry, or sign out.
class LoadFailedScreen extends ConsumerWidget {
  const LoadFailedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final stage = ref.watch(authControllerProvider).value;
    final failure = stage is LoadFailed ? stage.failure : null;
    return AuthShell(
      children: [
        AuthHeading(
          title: l10n.loadFailedTitle,
          body: failure == null
              ? l10n.errGeneric
              : authFailureText(l10n, failure, wrongLogin: l10n.errGeneric),
        ),
        AuthButton(
          key: const Key('retry'),
          label: l10n.loadFailedRetry,
          onPressed: () => ref.read(authControllerProvider.notifier).refresh(),
        ),
        const UseDifferentAccount(),
      ],
    );
  }
}
