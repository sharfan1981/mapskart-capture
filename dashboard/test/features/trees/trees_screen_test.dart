import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth_api.dart';
import '../../helpers/fake_trees_api.dart';
import '../../helpers/pump_router_app.dart';

const _admin = Me(
  userId: 'u1',
  displayName: 'Farah Kamal',
  isSuperAdmin: false,
  mustChangePassword: false,
  memberships: [
    Membership(projectId: 'p1', projectName: 'Alpha', role: 'admin'),
  ],
);

FakeAuthApi _signedIn([Me me = _admin]) =>
    FakeAuthApi(account: me, factorId: 'f1')
      ..signedIn = true
      ..aal2 = true;

Future<void> _openRecords(
  WidgetTester tester,
  FakeTreesApi trees, {
  Size size = const Size(1440, 900),
}) async {
  await pumpRouterApp(tester, _signedIn(), trees: trees, size: size);
  // Overview (the home screen) read its own pins first.
  trees.pointQueries.clear();
  await goTo(tester, '/trees');
}

void main() {
  testWidgets('trees_query_pages_by_50', (tester) async {
    final trees = FakeTreesApi(trees: List.generate(120, fakeTree));
    await _openRecords(tester, trees);

    final first = trees.pageQueries.last;
    expect(first.pageSize, 50);
    expect(first.page, 1);
    expect(find.text('Page 1 of 3'), findsOneWidget);
    expect(find.text('T-00000'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nextPage')));
    await tester.pumpAndSettle();
    expect(trees.pageQueries.last.page, 2);
    expect(trees.pageQueries.last.pageSize, 50);
    expect(find.text('Page 2 of 3'), findsOneWidget);
    expect(find.text('T-00050'), findsOneWidget);
    expect(find.text('T-00000'), findsNothing);
    // Paging doesn't re-read the map.
    expect(trees.pointQueries, hasLength(1));
  });

  testWidgets('status_chip_filters_rows', (tester) async {
    final trees = FakeTreesApi();
    await _openRecords(tester, trees);
    expect(find.text('All 5'), findsOneWidget);
    expect(find.text('Sent back 1'), findsOneWidget);
    expect(find.text('New 2'), findsOneWidget);
    expect(find.text('QC flag 1'), findsOneWidget);
    expect(find.text('T-00001'), findsOneWidget);

    await tester.tap(find.byKey(const Key('chip-sent_back')));
    await tester.pumpAndSettle();
    expect(trees.pageQueries.last.status, TreeStatus.sentBack);
    expect(currentUri(tester).queryParameters['status'], 'sent_back');
    expect(find.text('T-00003'), findsWidgets);
    expect(find.text('T-00001'), findsNothing);

    await tester.tap(find.byKey(const Key('chip-qc_flag')));
    await tester.pumpAndSettle();
    expect(trees.pageQueries.last.status, TreeStatus.qcFlag);
    expect(find.text('T-00002'), findsWidgets);
    expect(find.text('T-00003'), findsNothing);
  });

  testWidgets('review_queue_opens_waiting_oldest_first', (tester) async {
    final trees = FakeTreesApi();
    await pumpRouterApp(tester, _signedIn(), trees: trees);
    // Waiting: tree 2 (QC flag), 4 (new), 5 (resubmitted).
    expect(find.text('3'), findsOneWidget);
    // The sidebar link (Overview has its own Review queue buttons).
    await tester.tap(find.text('Review queue').first);
    await tester.pumpAndSettle();
    final q = trees.pageQueries.last;
    expect(q.waiting, isTrue);
    expect(q.oldestFirst, isTrue);
    final tags = tester
        .widgetList<Text>(find.byKey(const Key('rowTag')))
        .map((t) => t.data)
        .toList();
    expect(tags, ['T-00005', 'T-00004', 'T-00002']);
  });

  testWidgets('map_caps_pins_at_2000', (tester) async {
    final trees = FakeTreesApi(trees: List.generate(2400, fakeTree));
    await _openRecords(tester, trees);
    final layer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    expect(layer.markers, hasLength(2000));
    expect(find.text('Showing 2,000 of 2,400 on the map'), findsOneWidget);
  });

  testWidgets('map_shows_no_note_under_cap', (tester) async {
    final trees = FakeTreesApi();
    await _openRecords(tester, trees);
    final layer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    expect(layer.markers, hasLength(5));
    expect(find.textContaining('on the map'), findsNothing);
  });

  testWidgets('basemap_menu_disables_keyed_maps', (tester) async {
    await _openRecords(tester, FakeTreesApi());
    await tester.tap(find.byKey(const Key('basemapButton')));
    await tester.pumpAndSettle();

    bool enabled(String id) =>
        tester.widget<ListTile>(find.byKey(Key('basemap-$id'))).enabled;
    expect(enabled('osm'), isTrue);
    expect(enabled('offlineGrid'), isTrue);
    for (final id in [
      'mapboxStreets',
      'mapboxSatellite',
      'googleRoadmap',
      'googleSatellite',
      'drone',
    ]) {
      expect(enabled(id), isFalse, reason: id);
    }
    expect(
      find.text('Needs the organisation key, coming in a later update'),
      findsNWidgets(5),
    );
    expect(find.text('Zone outlines'), findsOneWidget);
    expect(find.text('Tree tags'), findsOneWidget);
  });

  testWidgets('row_open_navigates_to_review', (tester) async {
    await _openRecords(tester, FakeTreesApi());
    await tester.tap(find.text('T-00004'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('openTree')), findsOneWidget);

    await tester.tap(find.byKey(const Key('openTree')));
    await tester.pumpAndSettle();
    expect(currentUri(tester).path, '/trees/tree-4');
    expect(find.byKey(const Key('treePlaceholder')), findsOneWidget);
  });

  testWidgets('pin_tap_selects_tree', (tester) async {
    await _openRecords(tester, FakeTreesApi());
    await tester.tap(find.bySemanticsLabel('T-00003, Sent back'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('openTree')), findsOneWidget);
    expect(find.textContaining('T-00003 · Samanea saman'), findsOneWidget);
  });

  testWidgets('records_fit_at_1024', (tester) async {
    await _openRecords(
      tester,
      FakeTreesApi(trees: List.generate(60, fakeTree)),
      size: const Size(1024, 768),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(MarkerLayer), findsOneWidget);
  });
}
