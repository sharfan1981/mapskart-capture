import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/core/router.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/tree_map.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:mapskart_dashboard/features/trees/trees_providers.dart';
import 'package:mapskart_dashboard/features/trees/trees_table.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Screen 3: Tree records + map. The status filter lives in the URL
/// (`?status=`), so the Review queue and My fixes links land here
/// filtered.
class TreesScreen extends ConsumerWidget {
  const TreesScreen({super.key});

  /// Below this content width the map goes under the table.
  static const _sideBySide = 900.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final status = ref.watch(statusFilterProvider);
    final scope = ref.watch(scopeProvider);
    final total = switch (ref.watch(treePageProvider).value) {
      Ok(:final value) => value.total,
      _ => null,
    };
    final scopeName = _scopeName(ref, scope, l10n);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        PulseSpace.s8,
        PulseSpace.s6,
        PulseSpace.s8,
        PulseSpace.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: PulseSpace.s4,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                status.waiting ? l10n.navReviewQueue : l10n.recordsTitle,
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 28,
                ),
              ),
              Text(
                status.waiting
                    ? l10n.reviewQueueSubtitle(scopeName)
                    : total == null
                    ? scopeName
                    : l10n.recordsSubtitle(scopeName, total),
                style: const TextStyle(
                  fontSize: 14,
                  color: PulseColors.inkMuted,
                ),
              ),
            ],
          ),
          const _Filters(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                const table = _TablePane();
                const map = _MapPane();
                if (box.maxWidth >= _sideBySide) {
                  return const Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: PulseSpace.s4,
                    children: [
                      Expanded(flex: 3, child: table),
                      Expanded(flex: 2, child: map),
                    ],
                  );
                }
                return const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: PulseSpace.s4,
                  children: [
                    Expanded(flex: 3, child: table),
                    Expanded(flex: 2, child: map),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static String _scopeName(
    WidgetRef ref,
    ProjectScope scope,
    AppLocalizations l10n,
  ) {
    final id = scope.projectId;
    if (id == null) return l10n.scopeAllProjects;
    final choices = ref.watch(scopeChoicesProvider).value ?? const [];
    for (final p in choices) {
      if (p.id == id) return p.name;
    }
    return '';
  }
}

/// The status chips with counts, then the zone, collector and period
/// dropdowns.
class _Filters extends ConsumerWidget {
  const _Filters();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scope = ref.watch(scopeProvider);
    final role = ref.watch(roleProvider);
    final status = ref.watch(statusFilterProvider);
    final filters = ref.watch(treeFiltersProvider);
    final notifier = ref.read(treeFiltersProvider.notifier);
    final counts = switch (ref.watch(statusCountsProvider).value) {
      Ok(:final value) => value,
      _ => const <TreeStatus, int>{},
    };
    final all = counts.values.fold(0, (a, b) => a + b);

    void pickStatus(TreeStatus? s) {
      final uri = ref.read(locationProvider);
      context.go(withQuery(uri, {'status': s?.param}).toString());
    }

    final projectId = scope.projectId;
    final zones = projectId == null
        ? const <ZoneShape>[]
        : switch (ref.watch(zonesProvider(projectId)).value) {
            Ok(:final value) => value,
            _ => const <ZoneShape>[],
          };
    final collectors = projectId == null || role == Role.user
        ? const <Collector>[]
        : switch (ref.watch(collectorsProvider(projectId)).value) {
            Ok(:final value) => value,
            _ => const <Collector>[],
          };

    return Wrap(
      spacing: PulseSpace.s2,
      runSpacing: PulseSpace.s2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _Chip(
          key: const Key('chip-all'),
          label: l10n.chipAll(all),
          pressed: status.status == null && !status.waiting,
          onTap: () => pickStatus(null),
        ),
        for (final s in TreeStatus.values)
          _Chip(
            key: Key('chip-${s.param}'),
            label: l10n.chipStatus(s.label(l10n), counts[s] ?? 0),
            pressed: status.status == s,
            onTap: () => pickStatus(s),
          ),
        if (zones.isNotEmpty)
          _Dropdown<String?>(
            label: l10n.filterZone,
            value: filters.zoneId,
            items: [
              (null, l10n.allZones),
              for (final z in zones) (z.id, z.name),
            ],
            onChanged: notifier.setZone,
          ),
        if (collectors.isNotEmpty)
          _Dropdown<String?>(
            label: l10n.filterCollector,
            value: filters.collectorId,
            items: [
              (null, l10n.allCollectors),
              for (final c in collectors) (c.id, c.name),
            ],
            onChanged: notifier.setCollector,
          ),
        _Dropdown<Period>(
          label: l10n.filterPeriod,
          value: filters.period,
          items: [
            (Period.allTime, l10n.periodAllTime),
            (Period.last14Days, l10n.periodLast14Days),
            (Period.last30Days, l10n.periodLast30Days),
          ],
          onChanged: (p) => notifier.setPeriod(p ?? Period.allTime),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.pressed,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool pressed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: pressed,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          backgroundColor: pressed ? PulseColors.pulseGreen : null,
          foregroundColor: pressed ? PulseColors.onGreen : PulseColors.ink,
          side: BorderSide(
            color: pressed ? PulseColors.pulseGreen : PulseColors.line,
          ),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      ),
    );
  }
}

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: PulseColors.surfaceRaised,
          border: Border.all(color: PulseColors.line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            onChanged: onChanged,
            dropdownColor: PulseColors.surfaceRaised,
            style: const TextStyle(
              fontSize: 13,
              color: PulseColors.ink,
              fontFamily: kPulseFontFamily,
            ),
            items: [
              for (final (v, text) in items)
                DropdownMenuItem<T>(value: v, child: Text(text)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TablePane extends ConsumerWidget {
  const _TablePane();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(treePageProvider);
    final pageNumber = ref.watch(treePageNumberProvider);
    return switch (async.value) {
      Ok(:final value) => TreesTable(
        page: value,
        pageNumber: pageNumber,
        pageSize: ref.watch(treeFilterQueryProvider).pageSize,
        selectedId: ref.watch(selectedTreeProvider),
        onSelect: (id) => ref.read(selectedTreeProvider.notifier).selected = id,
        onPage: ref.read(treePageNumberProvider.notifier).go,
      ),
      Err(:final failure) => _LoadError(
        failure: failure,
        onRetry: () => ref.invalidate(treePageProvider),
      ),
      null => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _MapPane extends ConsumerWidget {
  const _MapPane();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final points = switch (ref.watch(treePointsProvider).value) {
      Ok(:final value) => value,
      _ => const <TreePoint>[],
    };
    final page = switch (ref.watch(treePageProvider).value) {
      Ok(:final value) => value,
      _ => null,
    };
    final projectId = ref.watch(scopeProvider).projectId;
    final zones = projectId == null
        ? const <ZoneShape>[]
        : switch (ref.watch(zonesProvider(projectId)).value) {
            Ok(:final value) => value,
            _ => const <ZoneShape>[],
          };
    final selectedId = ref.watch(selectedTreeProvider);
    TreeRow? row;
    TreePoint? point;
    if (selectedId != null) {
      row = page?.rows.where((r) => r.id == selectedId).firstOrNull;
      point = points.where((p) => p.id == selectedId).firstOrNull;
    }
    return TreeMap(
      points: points,
      zones: zones,
      total: page?.total,
      selectedId: selectedId,
      onSelect: (id) => ref.read(selectedTreeProvider.notifier).selected = id,
      footer: row == null && point == null
          ? null
          : _SelectedTree(id: selectedId!, row: row, point: point),
    );
  }
}

/// The card at the bottom of the map for the picked tree.
class _SelectedTree extends ConsumerWidget {
  const _SelectedTree({required this.id, this.row, this.point});

  final String id;
  final TreeRow? row;
  final TreePoint? point;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final row = this.row;
    final tag = row?.tag ?? point!.tag;
    final status = row?.status ?? point!.status;
    final species = row?.speciesScientific ?? row?.speciesLocal;
    String fmt(double? v, String Function(String) unit, int digits) =>
        v == null ? l10n.noValue : unit(v.toStringAsFixed(digits));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PulseColors.surfaceRaised.withValues(alpha: 0.96),
        border: Border.all(color: PulseColors.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          spacing: PulseSpace.s3,
          children: [
            Expanded(
              child: SelectionArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: tag,
                        children: [
                          if (species != null) ...[
                            const TextSpan(text: ' · '),
                            TextSpan(
                              text: species,
                              style: const TextStyle(
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (row != null)
                      Text(
                        l10n.treeMeasures(
                          fmt(row.heightM, l10n.heightValue, 1),
                          fmt(row.dbhCm, l10n.dbhValue, 0),
                          row.collectorName ?? l10n.noValue,
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          color: PulseColors.inkMuted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    Text(
                      status.label(l10n),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: status.color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            FilledButton(
              key: const Key('openTree'),
              onPressed: () {
                final scope = ref.read(scopeProvider);
                context.go(
                  Uri(
                    path: Routes.tree(id),
                    queryParameters: {'p': scope.param},
                  ).toString(),
                );
              },
              style: FilledButton.styleFrom(
                minimumSize: const Size(kMinTouchTarget, kMinTouchTarget),
                backgroundColor: PulseColors.pulseGreen,
                foregroundColor: PulseColors.onGreen,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(PulseRadius.md),
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Text(l10n.treeOpen),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.failure, required this.onRetry});
  final ApiFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: PulseSpace.s3,
        children: [
          Text(
            failure.code == 'offline' ? l10n.errOffline : l10n.errGeneric,
            textAlign: TextAlign.center,
          ),
          OutlinedButton(onPressed: onRetry, child: Text(l10n.loadRetry)),
        ],
      ),
    );
  }
}
