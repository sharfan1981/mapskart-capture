import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/overview/overview_api.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth_api.dart';
import '../../helpers/fake_overview_api.dart';
import '../../helpers/fake_trees_api.dart';
import '../../helpers/pump_router_app.dart';

const _alpha = Membership(projectId: 'p1', projectName: 'Alpha', role: 'admin');
const _alphaUser = Membership(
  projectId: 'p1',
  projectName: 'Alpha',
  role: 'user',
);

Me _me({
  bool superAdmin = false,
  List<Membership> memberships = const [_alpha],
}) => Me(
  userId: 'u1',
  displayName: 'Farah Kamal',
  isSuperAdmin: superAdmin,
  mustChangePassword: false,
  memberships: memberships,
);

FakeAuthApi _signedIn(Me me) => FakeAuthApi(account: me, factorId: 'f1')
  ..signedIn = true
  ..aal2 = true;

Overview _adminOverview() => Overview(
  captured: 846,
  capturedWeek: 120,
  approved: 792,
  waiting: 51,
  qcFlagged: 3,
  sentBack: 3,
  pendingOnPhones: 14,
  perDay: fakeDays([41, 38, 52, 30, 8, 46, 60, 54, 49, 58, 35, 10, 51, 44]),
  byCollector: [
    CollectorStat(
      userId: 'c1',
      name: 'Aiman R.',
      trees: 142,
      fixes: 1,
      lastSync: DateTime.utc(2020),
    ),
    const CollectorStat(userId: 'c2', name: 'Siti N.', trees: 118, fixes: 2),
  ],
  byProject: const [
    ProjectStat(projectId: 'p1', name: 'Alpha', zones: 3, trees: 846, fixes: 3),
  ],
  attention: [fakeTree(7, qcFlags: 1), fakeTree(8)],
);

Future<void> _open(
  WidgetTester tester,
  Me me,
  FakeOverviewApi overview, [
  String location = '/',
]) async {
  await pumpRouterApp(
    tester,
    _signedIn(me),
    overview: overview,
    trees: FakeTreesApi(),
  );
  if (location != '/') await goTo(tester, location);
}

Finder _in(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

void main() {
  testWidgets('admin_kpis_show_counts_and_percent', (tester) async {
    final api = FakeOverviewApi(overview: _adminOverview());
    await _open(tester, _me(), api);

    expect(find.text('Alpha'), findsWidgets);
    expect(_in('kpi-captured', '846'), findsOneWidget);
    expect(_in('kpi-captured', '+120 this week'), findsOneWidget);
    expect(_in('kpi-approved', '792'), findsOneWidget);
    expect(_in('kpi-approved', '93.6% of captured'), findsOneWidget);
    expect(_in('kpi-waiting', '51'), findsOneWidget);
    expect(_in('kpi-waiting', '3 flagged by QC'), findsOneWidget);
    expect(_in('kpi-notSynced', '14'), findsOneWidget);
    expect(find.text('Records not synced'), findsOneWidget);
    // One server call for the numbers, scoped to the project and role.
    expect(api.calls, hasLength(1));
    expect(api.calls.single.$2.name, 'admin');
    // The attention list and the collectors table.
    expect(find.textContaining('T-00007', findRichText: true), findsOneWidget);
    expect(find.text('Collectors'), findsOneWidget);
    expect(find.text('Aiman R.'), findsOneWidget);
    expect(find.text('Projects'), findsNothing);
  });

  testWidgets('user_sees_my_work_kpis', (tester) async {
    final api = FakeOverviewApi(
      overview: Overview(
        captured: 142,
        capturedWeek: 142,
        approved: 131,
        waiting: 9,
        qcFlagged: 0,
        sentBack: 2,
        pendingOnPhones: 0,
        perDay: fakeDays(),
        attention: [fakeTree(3, reviewState: 'sent_back')],
      ),
    );
    await _open(tester, _me(memberships: const [_alphaUser]), api);

    expect(find.text('My work · Alpha'), findsOneWidget);
    expect(_in('kpi-captured', '142'), findsOneWidget);
    expect(find.text('Trees I captured'), findsOneWidget);
    expect(_in('kpi-approved', '131'), findsOneWidget);
    expect(_in('kpi-sentBack', '2'), findsOneWidget);
    expect(find.text('Sent back to fix'), findsOneWidget);
    expect(_in('kpi-notSynced', '0'), findsOneWidget);
    expect(find.text('Waiting on my phone'), findsOneWidget);
    expect(find.text('Waiting for review'), findsNothing);
    expect(find.text('Open my fixes'), findsWidgets);
    // No zones table for a User.
    expect(find.text('Collectors'), findsNothing);
    expect(find.text('Projects'), findsNothing);
    expect(find.textContaining('T-00003', findRichText: true), findsOneWidget);

    await tester.tap(find.byKey(const Key('overviewCta')));
    await tester.pumpAndSettle();
    expect(currentUri(tester).path, '/trees');
    expect(currentUri(tester).queryParameters['status'], 'sent_back');
    expect(currentUri(tester).queryParameters['p'], 'p1');
  });

  testWidgets('all_scope_shows_projects_table', (tester) async {
    final api = FakeOverviewApi(
      overview: Overview(
        captured: 5,
        capturedWeek: 1,
        approved: 2,
        waiting: 3,
        qcFlagged: 1,
        sentBack: 0,
        pendingOnPhones: 0,
        perDay: fakeDays(),
        byProject: [
          ProjectStat(
            projectId: 'p1',
            name: 'POC Nilai',
            organisation: 'Mapskart',
            zones: 3,
            trees: 846,
            fixes: 3,
            lastSync: DateTime.utc(2020),
          ),
          const ProjectStat(
            projectId: 'p2',
            name: 'UPM Campus',
            zones: 2,
            trees: 0,
            fixes: 0,
          ),
        ],
      ),
    );
    await _open(tester, _me(superAdmin: true, memberships: const []), api);

    expect(api.calls.single.$1.projectId, isNull);
    expect(find.text('All projects'), findsWidgets);
    expect(find.text('Projects'), findsOneWidget);
    expect(find.text('POC Nilai'), findsOneWidget);
    expect(find.text('Mapskart · 3 zones'), findsOneWidget);
    expect(find.text('UPM Campus'), findsOneWidget);
    expect(find.text('Never'), findsOneWidget);
    expect(find.text('Collectors'), findsNothing);

    await tester.tap(find.byKey(const Key('overviewCta')));
    await tester.pumpAndSettle();
    expect(currentUri(tester).queryParameters['status'], 'waiting');
    expect(currentUri(tester).queryParameters['p'], 'all');
  });

  testWidgets('chart_has_14_bars_today_highlighted', (tester) async {
    await _open(tester, _me(), FakeOverviewApi(overview: _adminOverview()));

    Color colourOf(int i) {
      final box = tester.widget<Container>(find.byKey(Key('bar-$i')));
      return (box.decoration! as BoxDecoration).color!;
    }

    expect(find.byKey(const Key('dayChart')), findsOneWidget);
    for (var i = 0; i < 14; i++) {
      expect(find.byKey(Key('bar-$i')), findsOneWidget, reason: 'bar $i');
    }
    expect(find.byKey(const Key('bar-14')), findsNothing);
    expect(colourOf(13), PulseColors.pulseGreen);
    for (var i = 0; i < 13; i++) {
      expect(colourOf(i), PulseColors.fieldGreen, reason: 'bar $i');
    }
  });

  testWidgets('empty_project_shows_zero_state', (tester) async {
    await _open(tester, _me(), FakeOverviewApi());

    expect(_in('kpi-captured', '0'), findsOneWidget);
    expect(_in('kpi-approved', '0.0% of captured'), findsOneWidget);
    expect(find.text('No trees captured yet.'), findsOneWidget);
    expect(find.byKey(const Key('dayChart')), findsNothing);
    expect(find.text('Nothing needs attention right now.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('map_preview_opens_records', (tester) async {
    await _open(tester, _me(), FakeOverviewApi(overview: _adminOverview()));
    expect(find.byType(FlutterMap), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('openMap')));
    await tester.tap(find.byKey(const Key('openMap')));
    await tester.pumpAndSettle();
    expect(currentUri(tester).path, '/trees');
    expect(currentUri(tester).queryParameters['p'], 'p1');
  });

  testWidgets('load_failure_offers_retry', (tester) async {
    final api = FakeOverviewApi(failure: const ApiFailure('offline'));
    await _open(tester, _me(), api);
    expect(find.textContaining("Can't reach the server"), findsOneWidget);

    api
      ..failure = null
      ..overview = _adminOverview();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(_in('kpi-captured', '846'), findsOneWidget);
  });

  testWidgets('fits_1024_wide_without_overflow', (tester) async {
    await pumpRouterApp(
      tester,
      _signedIn(_me()),
      overview: FakeOverviewApi(overview: _adminOverview()),
      size: const Size(1024, 768),
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('dayChart')), findsOneWidget);
  });
}
