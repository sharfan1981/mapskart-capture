import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_card.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/auth/presentation/role_label.dart';
import 'package:material_ui/material_ui.dart';

/// Pick the project to work on: after sign-in with several projects, and
/// from Settings → Switch project.
class ChooseProjectScreen extends ConsumerWidget {
  const ChooseProjectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final notifier = ref.read(sessionProvider.notifier);
    final canGoBack = session.activeProjectId != null;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 12, 20, 24),
          children: [
            Row(
              children: [
                if (canGoBack)
                  IconButton(
                    tooltip: l10n.back,
                    onPressed: () => context.go(Routes.settings),
                    icon: const Icon(Icons.chevron_left, size: 28),
                  )
                else
                  const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.chooseProjectTitle,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Text(
                    session.memberships.isEmpty
                        ? l10n.chooseProjectEmpty
                        : l10n.chooseProjectSubtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: PulseColors.inkMuted,
                    ),
                  ),
                  for (final m in session.memberships)
                    _ProjectTile(
                      membership: m,
                      selected: m.projectId == session.activeProjectId,
                      onTap: () async {
                        await notifier.chooseProject(m.projectId);
                        if (context.mounted) context.go(Routes.home);
                      },
                    ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: notifier.signOut,
                    child: Text(l10n.signOut),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectTile extends StatelessWidget {
  const _ProjectTile({
    required this.membership,
    required this.selected,
    required this.onTap,
  });

  final Membership membership;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PulseRadius.lg),
        child: PulseCard(
          borderColor: selected ? PulseColors.pulseGreen : PulseColors.line,
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      membership.projectName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      roleLabel(context.l10n, membership.role),
                      style: const TextStyle(
                        fontSize: 12,
                        color: PulseColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.check_circle : Icons.chevron_right,
                color: selected ? PulseColors.pulseGreen : PulseColors.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
