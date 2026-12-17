import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/settings/data/settings_repository.dart';
import 'package:mapskart_capture/features/sync/network_status.dart';
import 'package:mapskart_capture/features/sync/sync_service.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:material_ui/material_ui.dart';

/// Whether [next] holds a saved record, or a newer save of one, that
/// [previous] didn't: something was saved since.
bool savedSince(List<TreeRecord> previous, List<TreeRecord> next) {
  final seen = {for (final r in previous) (r.id, r.updatedAt)};
  return next.any((r) => !seen.contains((r.id, r.updatedAt)));
}

/// Starts a sync by itself when "Auto-sync" is on: after a record is
/// saved, when the app resumes, when the phone comes online, and when a
/// session makes a project active (sign-in, choosing a project, and cold
/// start with a kept session). A trigger during a run leads to one more run
/// after it (see [SyncStatusNotifier.run]). Does nothing in builds without
/// a server. Kept alive by the app widget watching it.
final autoSyncProvider = Provider<void>((ref) {
  if (!ref.watch(serverConfigProvider).isConfigured) return;

  void trigger() {
    if (!ref.read(settingsProvider).autoSync) return;
    if (ref.read(sessionProvider)?.active == null) return;
    unawaited(ref.read(syncStatusProvider.notifier).run());
  }

  // The session prepares a project (tags, adoption) before it becomes
  // active, so this runs after that. Deferred: on a cold start it fires
  // while this provider builds, which may not start a sync itself.
  ref.listen(sessionProvider.select((s) => (s?.userId, s?.activeProjectId)), (
    previous,
    next,
  ) {
    if (next.$2 == null || next == previous) return;
    unawaited(
      Future.microtask(() {
        if (ref.mounted) trigger();
      }),
    );
  }, fireImmediately: true);

  ref.listen(pendingSyncProvider, (previous, next) {
    if (savedSince(previous ?? const [], next)) trigger();
  });

  final lifecycle = AppLifecycleListener(onResume: trigger);
  ref.onDispose(lifecycle.dispose);

  final online = ref
      .watch(networkStatusProvider)
      .changes
      .where((k) => k != NetworkKind.none)
      .listen((_) => trigger());
  ref.onDispose(online.cancel);
});
