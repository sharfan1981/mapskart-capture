import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/core/router.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/overview/attention_list.dart';
import 'package:mapskart_dashboard/features/overview/day_chart.dart';
import 'package:mapskart_dashboard/features/overview/kpi_row.dart';
import 'package:mapskart_dashboard/features/overview/overview_api.dart';
import 'package:mapskart_dashboard/features/overview/overview_card.dart';
import 'package:mapskart_dashboard/features/overview/overview_providers.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/tree_map.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:mapskart_dashboard/features/trees/trees_providers.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Screen 1: Overview. The numbers come from one `dashboard_overview`
/// call; what they say depends on the role in the current scope.
class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return KeyedSubtree(
      key: const Key('overviewScreen'),
      child: switch (ref.watch(overviewProvider).value) {
        Ok(:final value) => _Loaded(overview: value),
        Err(:final failure) => _LoadError(
          failure: failure,
          onRetry: () => ref.invalidate(overviewProvider),
        ),
        null => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Loaded extends ConsumerWidget {
  const _Loaded({required this.overview});

  final Overview overview;

  /// Below this content width the panels stack.
  static const _sideBySide = 900.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final role = ref.watch(roleProvider);
    final scope = ref.watch(scopeProvider);
    final isUser = role == Role.user;
    final showProjects = !isUser && scope is AllProjects;
    final showCollectors = !isUser && !showProjects;
    final now = ref.watch(overviewNowProvider);

    Uri to(String path, {String? status}) =>
        Uri(path: path, queryParameters: {'p': scope.param, 'status': ?status});
    final queueStatus = isUser ? TreeStatus.sentBack.param : waitingParam;
    final queue = to(Routes.trees, status: queueStatus);
    final queueLabel = isUser ? l10n.navMyFixes : l10n.navReviewQueue;

    final attention = OverviewCard(
      title: isUser ? l10n.attentionTitleUser : l10n.attentionTitle,
      action: TextButton(
        key: const Key('attentionOpenQueue'),
        onPressed: () => context.go(queue.toString()),
        child: Text(queueLabel),
      ),
      child: AttentionList(
        rows: overview.attention,
        emptyText: isUser ? l10n.attentionEmptyUser : l10n.attentionEmpty,
        onOpen: (id) => context.go(to(Routes.tree(id)).toString()),
      ),
    );
    final chart = OverviewCard(
      title: l10n.chartTitle(switch ((isUser, scope)) {
        (true, _) => l10n.chartScopeMine,
        (_, AllProjects()) => l10n.chartScopeAll,
        _ => l10n.chartScopeProject,
      }),
      subtitle: l10n.chartSubtitle,
      child: overview.captured == 0
          ? SizedBox(
              height: DayChart.barAreaHeight + 24,
              child: Center(
                child: Text(
                  l10n.chartEmpty,
                  style: const TextStyle(color: PulseColors.inkMuted),
                ),
              ),
            )
          : DayChart(days: overview.perDay),
    );
    final map = OverviewCard(
      title: l10n.mapPreviewTitle,
      action: TextButton(
        key: const Key('openMap'),
        onPressed: () => context.go(to(Routes.trees).toString()),
        child: Text(l10n.mapOpen),
      ),
      child: const SizedBox(height: 300, child: _MapPreview()),
    );
    final table = showProjects
        ? OverviewCard(
            title: l10n.tableProjects,
            child: _StatTable(
              firstColumn: l10n.tableColProject,
              rows: [
                for (final p in overview.byProject)
                  _StatRow(
                    name: p.name,
                    detail: p.organisation == null
                        ? l10n.projectZonesOnly(p.zones)
                        : l10n.projectOrgZones(p.organisation!, p.zones),
                    trees: p.trees,
                    fixes: p.fixes,
                    lastSync: p.lastSync,
                  ),
              ],
              now: now,
            ),
          )
        : showCollectors
        ? OverviewCard(
            title: l10n.tableCollectors,
            child: _StatTable(
              firstColumn: l10n.tableColCollector,
              rows: [
                for (final c in overview.byCollector)
                  _StatRow(
                    name: c.name,
                    trees: c.trees,
                    fixes: c.fixes,
                    lastSync: c.lastSync,
                  ),
              ],
              now: now,
            ),
          )
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        PulseSpace.s8,
        PulseSpace.s6,
        PulseSpace.s8,
        PulseSpace.s8,
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= _sideBySide;
          Widget pair(Widget a, Widget? b, {required int aFlex}) {
            if (b == null) return a;
            if (!wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: PulseSpace.s4,
                children: [a, b],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: PulseSpace.s4,
              children: [
                Expanded(flex: aFlex, child: a),
                Expanded(flex: 5 - aFlex, child: b),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: PulseSpace.s5,
            children: [
              _Header(overview: overview, queueLabel: queueLabel, queue: queue),
              KpiRow(kpis: _kpis(l10n, overview, isUser: isUser)),
              pair(chart, attention, aFlex: 3),
              pair(map, table, aFlex: 2),
            ],
          );
        },
      ),
    );
  }
}

List<Kpi> _kpis(AppLocalizations l10n, Overview o, {required bool isUser}) {
  final percent = o.approvedPercent.toStringAsFixed(1);
  if (isUser) {
    return [
      Kpi(
        id: 'captured',
        label: l10n.kpiMyCaptured,
        value: _n(o.captured),
        note: l10n.kpiNoteWeekUser(o.capturedWeek),
      ),
      Kpi(
        id: 'approved',
        label: l10n.statusApproved,
        value: _n(o.approved),
        note: l10n.kpiNoteApprovedUser,
        color: PulseColors.pulseGreen,
      ),
      Kpi(
        id: 'sentBack',
        label: l10n.kpiMySentBack,
        value: _n(o.sentBack),
        note: l10n.kpiNoteOpenOnPhone,
        color: PulseColors.warning,
      ),
      Kpi(
        id: 'notSynced',
        label: l10n.kpiMyWaiting,
        value: _n(o.pendingOnPhones),
        note: o.pendingOnPhones == 0
            ? l10n.kpiNoteAllSynced
            : l10n.kpiNoteSyncSoon,
        color: o.pendingOnPhones == 0
            ? PulseColors.pulseGreen
            : PulseColors.warning,
      ),
    ];
  }
  return [
    Kpi(
      id: 'captured',
      label: l10n.kpiCaptured,
      value: _n(o.captured),
      note: l10n.kpiNoteWeekAdmin(o.capturedWeek),
    ),
    Kpi(
      id: 'approved',
      label: l10n.statusApproved,
      value: _n(o.approved),
      note: l10n.kpiNotePercent(percent),
      color: PulseColors.pulseGreen,
    ),
    Kpi(
      id: 'waiting',
      label: l10n.kpiWaiting,
      value: _n(o.waiting),
      note: l10n.kpiNoteFlagged(o.qcFlagged),
      color: PulseColors.warning,
    ),
    Kpi(
      id: 'notSynced',
      label: l10n.kpiNotSynced,
      value: _n(o.pendingOnPhones),
      note: l10n.kpiNoteOnPhones,
    ),
  ];
}

String _n(int n) => NumberFormat.decimalPattern().format(n);

class _Header extends ConsumerWidget {
  const _Header({
    required this.overview,
    required this.queueLabel,
    required this.queue,
  });

  final Overview overview;
  final String queueLabel;
  final Uri queue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final role = ref.watch(roleProvider);
    final scope = ref.watch(scopeProvider);
    final me = ref.watch(meProvider);
    final projectName = () {
      for (final m in me?.memberships ?? const <Membership>[]) {
        if (m.projectId == scope.projectId) return m.projectName;
      }
      return overview.byProject.firstOrNull?.name ?? '';
    }();
    final (title, subtitle) = switch ((role, scope)) {
      (Role.user, _) => (
        l10n.overviewTitleUser(projectName),
        l10n.overviewSubUser(overview.sentBack),
      ),
      (_, AllProjects()) => (
        l10n.scopeAllProjects,
        l10n.overviewSubAll(overview.byProject.length, overview.captured),
      ),
      _ => (
        projectName,
        l10n.overviewSubAdmin(
          overview.byProject.firstOrNull?.zones ?? 0,
          overview.byCollector.length,
        ),
      ),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 14,
                  color: PulseColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
        FilledButton(
          key: const Key('overviewCta'),
          onPressed: () => context.go(queue.toString()),
          child: Text(role == Role.user ? l10n.overviewCtaMyFixes : queueLabel),
        ),
      ],
    );
  }
}

class _MapPreview extends ConsumerWidget {
  const _MapPreview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final points = switch (ref.watch(overviewPointsProvider).value) {
      Ok(:final value) => value,
      _ => const <TreePoint>[],
    };
    final projectId = ref.watch(scopeProvider).projectId;
    final zones = projectId == null
        ? const <ZoneShape>[]
        : switch (ref.watch(zonesProvider(projectId)).value) {
            Ok(:final value) => value,
            _ => const <ZoneShape>[],
          };
    return ClipRRect(
      borderRadius: BorderRadius.circular(PulseRadius.md),
      child: TreeMap(points: points, zones: zones, compact: true),
    );
  }
}

class _StatRow {
  const _StatRow({
    required this.name,
    required this.trees,
    required this.fixes,
    required this.lastSync,
    this.detail,
  });

  final String name;
  final String? detail;
  final int trees;
  final int fixes;
  final DateTime? lastSync;
}

/// Name, trees, trees to fix and last sync, one row each.
class _StatTable extends StatelessWidget {
  const _StatTable({
    required this.firstColumn,
    required this.rows,
    required this.now,
  });

  final String firstColumn;
  final List<_StatRow> rows;
  final DateTime now;

  static const _flex = [5, 2, 2, 3];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const head = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: PulseColors.inkMuted,
    );
    Widget cell(int i, Widget child) => Expanded(flex: _flex[i], child: child);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: PulseSpace.s2),
          child: Row(
            children: [
              cell(0, Text(firstColumn, style: head)),
              cell(1, Text(l10n.tableColTrees, style: head)),
              cell(2, Text(l10n.tableColFixes, style: head)),
              cell(3, Text(l10n.tableColSynced, style: head)),
            ],
          ),
        ),
        for (final r in rows)
          Container(
            padding: const EdgeInsets.symmetric(vertical: PulseSpace.s3),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: PulseColors.line)),
            ),
            child: Row(
              children: [
                cell(
                  0,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (r.detail case final d?)
                        Text(
                          d,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: PulseColors.inkMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                cell(1, Text(_n(r.trees))),
                cell(
                  2,
                  Text(
                    _n(r.fixes),
                    style: TextStyle(
                      color: r.fixes > 0
                          ? PulseColors.warning
                          : PulseColors.inkMuted,
                    ),
                  ),
                ),
                cell(
                  3,
                  Text(
                    syncedAgo(l10n, r.lastSync, now),
                    style: const TextStyle(color: PulseColors.inkMuted),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// "5 min ago", "3 days ago"; "Never" for a null [t].
String syncedAgo(AppLocalizations l10n, DateTime? t, DateTime now) {
  if (t == null) return l10n.syncNever;
  final d = now.difference(t);
  if (d.inMinutes < 1) return l10n.syncJustNow;
  if (d.inHours < 1) return l10n.syncMinutes(d.inMinutes);
  if (d.inDays < 1) return l10n.syncHours(d.inHours);
  return l10n.syncDays(d.inDays);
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
