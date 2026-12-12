import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/app_logo.dart';
import 'package:mapskart_capture/features/sync/sync_service.dart';
import 'package:material_ui/material_ui.dart';

/// Logo, app name, sync status pill and Settings.
class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pending = ref.watch(pendingSyncProvider).length;
    final color = pending == 0 ? PulseColors.pulseGreen : PulseColors.warning;
    return Row(
      spacing: 8,
      children: [
        const AppLogo(size: 36),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  l10n.appName,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                l10n.treeInventory,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: PulseColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: PulseColors.line),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              spacing: 6,
              children: [
                Icon(
                  pending == 0
                      ? Icons.cloud_done_outlined
                      : Icons.cloud_upload_outlined,
                  size: 14,
                  color: color,
                ),
                Text(
                  pending == 0 ? l10n.allSynced : l10n.toSync(pending),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.settings,
          onPressed: () => context.go(Routes.settings),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    );
  }
}
