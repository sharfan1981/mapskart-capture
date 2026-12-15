import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/auth/auth_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Signed in, but not on any project and not a Super Admin.
class NoAccessScreen extends ConsumerWidget {
  const NoAccessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return AuthShell(
      children: [
        AuthHeading(title: l10n.noAccessTitle, body: l10n.noAccessBody),
        AuthButton(
          label: l10n.signOut,
          onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
        ),
      ],
    );
  }
}
