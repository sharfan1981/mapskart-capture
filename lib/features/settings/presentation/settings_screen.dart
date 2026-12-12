import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/show_message.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/map/data/map_keys.dart';
import 'package:mapskart_capture/features/map/domain/base_map.dart';
import 'package:mapskart_capture/features/map/widgets/base_map_labels.dart';
import 'package:mapskart_capture/features/settings/data/app_settings.dart';
import 'package:mapskart_capture/features/settings/data/settings_repository.dart';
import 'package:mapskart_capture/features/settings/presentation/settings_widgets.dart';
import 'package:mapskart_capture/features/sync/sync_service.dart';
import 'package:mapskart_capture/features/trees/domain/species_catalog.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:material_ui/material_ui.dart';

/// Screen 7: profile, sync, field defaults and quality checks.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _sync(BuildContext context, WidgetRef ref) async {
    final result = await syncNow(ref);
    if (!context.mounted) return;
    final l10n = context.l10n;
    showMessage(context, switch (result) {
      Ok(:final value) => l10n.syncDone(value),
      Err(failure: SyncFailure(code: 'not_configured')) =>
        l10n.syncNotConfigured,
      Err(:final failure) => l10n.syncFailed(failure.code),
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final s = ref.watch(settingsProvider);
    final session = ref.watch(sessionProvider);
    final pending = ref.watch(pendingSyncProvider).length;
    final settings = ref.read(settingsProvider.notifier);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 12, 20, 24),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: l10n.back,
                  onPressed: () => context.go(Routes.home),
                  icon: const Icon(Icons.chevron_left, size: 28),
                ),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.settings,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 20,
                children: [
                  if (session != null) ProfileCard(session: session),
                  SettingsGroup(
                    title: l10n.dataAndSync,
                    children: [
                      SwitchRow(
                        label: l10n.autoSync,
                        value: s.autoSync,
                        onChanged: (v) =>
                            settings.update((x) => x.copyWith(autoSync: v)),
                      ),
                      SwitchRow(
                        label: l10n.wifiOnly,
                        value: s.photosOnWifiOnly,
                        onChanged: (v) => settings.update(
                          (x) => x.copyWith(photosOnWifiOnly: v),
                        ),
                      ),
                      ActionRow(
                        label: l10n.treesWaiting(pending),
                        detail: pending == 0
                            ? l10n.syncStatusClear
                            : l10n.syncStatusPending,
                        action: l10n.syncNow,
                        onPressed: () => _sync(context, ref),
                      ),
                    ],
                  ),
                  _FieldDefaults(settings: s),
                  const _MapSettings(),
                  SettingsGroup(
                    title: l10n.qualityChecks,
                    children: [
                      SwitchRow(
                        label: l10n.blockSave,
                        detail: l10n.draftsStillAllowed,
                        value: s.blockSaveUntilPass,
                        onChanged: (v) => settings.update(
                          (x) => x.copyWith(blockSaveUntilPass: v),
                        ),
                      ),
                      ActionRow(
                        label: l10n.offlineSpeciesList,
                        detail: l10n.speciesListInfo(
                          speciesCatalog.length,
                          DateFormat.yMMMd().format(speciesCatalogRevised),
                        ),
                        action: l10n.update,
                        onPressed: () =>
                            showMessage(context, l10n.speciesListBundled),
                      ),
                    ],
                  ),
                  _SignOut(
                    onPressed: () =>
                        ref.read(sessionProvider.notifier).signOut(),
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

class _FieldDefaults extends ConsumerWidget {
  const _FieldDefaults({required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final notifier = ref.read(settingsProvider.notifier);
    return SettingsGroup(
      title: l10n.fieldDefaults,
      children: [
        ChoiceRow<HeightMethod>(
          label: l10n.heightMethod,
          value: settings.defaultHeightMethod,
          options: HeightMethod.values,
          labelOf: l10n.heightMethodLabel,
          onChanged: (m) =>
              notifier.update((x) => x.copyWith(defaultHeightMethod: m)),
        ),
        ChoiceRow<double>(
          label: l10n.dbhMeasuredAt,
          value: settings.dbhHeightMeters,
          options: AppSettings.dbhHeightOptions,
          labelOf: (v) => l10n.valueM(v.toString()),
          onChanged: (v) =>
              notifier.update((x) => x.copyWith(dbhHeightMeters: v)),
        ),
        ChoiceRow<double>(
          label: l10n.requiredGpsAccuracy,
          value: settings.requiredGpsAccuracyMeters,
          options: AppSettings.gpsAccuracyOptions,
          labelOf: (v) => l10n.accuracyValue(formatWhole(v)),
          onChanged: (v) =>
              notifier.update((x) => x.copyWith(requiredGpsAccuracyMeters: v)),
        ),
      ],
    );
  }
}

class _MapSettings extends ConsumerWidget {
  const _MapSettings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final keys = ref.watch(mapKeysProvider);
    final current = ref.watch(settingsProvider.select((s) => s.baseMap));
    return SettingsGroup(
      title: l10n.mapGroup,
      children: [
        ChoiceRow<BaseMap>(
          label: l10n.baseMap,
          value: keys.supports(current) ? current : BaseMap.osm,
          options: [
            for (final m in BaseMap.values)
              if (keys.supports(m)) m,
          ],
          labelOf: l10n.baseMapLabel,
          onChanged: (m) => ref
              .read(settingsProvider.notifier)
              .update((x) => x.copyWith(baseMap: m)),
        ),
      ],
    );
  }
}

class _SignOut extends StatelessWidget {
  const _SignOut({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      spacing: 8,
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: PulseColors.danger,
              side: const BorderSide(color: PulseColors.line),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(PulseRadius.md),
              ),
            ),
            child: Text(
              l10n.signOut,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        Text(
          l10n.versionLine,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
        ),
      ],
    );
  }
}
