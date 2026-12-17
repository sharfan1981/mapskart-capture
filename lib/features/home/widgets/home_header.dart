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
    final (icon, label, color) = _pill(
      l10n,
      ref.watch(syncStatusProvider),
      pending,
    );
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
                Icon(icon, size: 14, color: color),
                Text(
                  label,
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

/// The sync pill: a state worth showing wins over the pending count.
(IconData, String, Color) _pill(
  AppLocalizations l10n,
  SyncState state,
  int pending,
) => switch (state) {
  Running() => (Icons.sync, l10n.pillSyncing, PulseColors.inkMuted),
  WaitingForWifi() => (
    Icons.wifi_off_outlined,
    l10n.pillWaitingForWifi,
    PulseColors.warning,
  ),
  Offline() => (
    Icons.cloud_off_outlined,
    l10n.pillOffline,
    PulseColors.warning,
  ),
  SignInAgain() => (
    Icons.lock_outline,
    l10n.pillSignInAgain,
    PulseColors.danger,
  ),
  NeedsAttention(:final count) => (
    Icons.error_outline,
    l10n.pillNeedsAttention(count),
    PulseColors.danger,
  ),
  Idle() || Done() || SyncFailed() =>
    pending == 0
        ? (Icons.cloud_done_outlined, l10n.allSynced, PulseColors.pulseGreen)
        : (
            Icons.cloud_upload_outlined,
            l10n.toSync(pending),
            PulseColors.warning,
          ),
};
