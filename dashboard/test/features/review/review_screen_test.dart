import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_core/mapskart_core.dart' hide SpeciesCheck, TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/review/review_api.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth_api.dart';
import '../../helpers/fake_review_api.dart';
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

const _user = Me(
  userId: 'u2',
  displayName: 'Aiman Rahim',
  isSuperAdmin: false,
  mustChangePassword: false,
  memberships: [
    Membership(projectId: 'p1', projectName: 'Alpha', role: 'user'),
  ],
);

FakeAuthApi _signedIn([Me me = _admin]) =>
    FakeAuthApi(account: me, factorId: 'f1')
      ..signedIn = true
      ..aal2 = true;

/// Opens the review page of [treeId] in project p1.
Future<FakeReviewApi> _open(
  WidgetTester tester,
  String treeId, {
  FakeReviewApi? review,
  FakeTreesApi? trees,
  Me me = _admin,
  Size size = const Size(1440, 900),
}) async {
  final t = trees ?? FakeTreesApi();
  final r = review ?? FakeReviewApi.fromTrees(t.trees);
  await pumpRouterApp(tester, _signedIn(me), trees: t, review: r, size: size);
  await goTo(tester, '/trees/$treeId?p=p1');
  return r;
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

TreeRow _row(int i, {double heightM = 14.8}) {
  final t = fakeTree(i);
  return TreeRow(
    id: t.id,
    projectId: t.projectId,
    tag: t.tag,
    syncedAt: t.syncedAt,
    reviewState: t.reviewState,
    qcFlags: t.qcFlags,
    speciesScientific: t.speciesScientific,
    speciesLocal: t.speciesLocal,
    heightM: heightM,
    dbhCm: t.dbhCm,
    collectorName: t.collectorName,
    lat: t.lat,
    lng: t.lng,
    zoneName: t.zoneName,
  );
}

void main() {
  testWidgets('approve_sends_tree_updated_at', (tester) async {
    final review = await _open(tester, 'tree-4');
    final version = review.reviews['tree-4']!.updatedAt;
    expect(find.textContaining('T-00004 · Samanea saman'), findsOneWidget);

    await _tap(tester, const Key('chooseApprove'));
    await _tap(tester, const Key('confirmDecision'));

    expect(review.decisions, hasLength(1));
    final call = review.decisions.single;
    expect(call.treeId, 'tree-4');
    expect(call.decision, ReviewDecision.approve);
    expect(call.treeUpdatedAt, version);
    expect(call.note, isNull);
    expect(
      find.text('Approved · it now counts in reports and exports.'),
      findsOneWidget,
    );
  });

  testWidgets('send_back_requires_note', (tester) async {
    final review = await _open(tester, 'tree-4');
    await _tap(tester, const Key('chooseSendBack'));
    expect(find.text('Send back to Aiman'), findsOneWidget);
    await _tap(tester, const Key('confirmDecision'));
    expect(review.decisions, isEmpty);
    expect(find.text('Write what the collector should fix.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('decisionNote')), '   ');
    await _tap(tester, const Key('confirmDecision'));
    expect(review.decisions, isEmpty);

    await tester.enterText(
      find.byKey(const Key('decisionNote')),
      'Re-measure girth at 1.3 m',
    );
    await _tap(tester, const Key('confirmDecision'));
    expect(review.decisions, hasLength(1));
    expect(review.decisions.single.decision, ReviewDecision.sendBack);
    expect(review.decisions.single.note, 'Re-measure girth at 1.3 m');
    expect(find.textContaining('Sent back to Aiman'), findsOneWidget);
  });

  testWidgets('stale_review_reloads_tree', (tester) async {
    final trees = FakeTreesApi();
    final review = FakeReviewApi.fromTrees(trees.trees);
    final newVersion = DateTime.utc(2026, 12, 15, 7, 30);
    review
      ..decideFailure = const ApiFailure('stale_tree_version')
      ..changedTree = fakeReview(_row(4, heightM: 16.2), updatedAt: newVersion);
    await _open(tester, 'tree-4', trees: trees, review: review);
    expect(find.text('14.8 m'), findsWidgets);

    await _tap(tester, const Key('chooseApprove'));
    await _tap(tester, const Key('confirmDecision'));

    expect(find.text('This tree changed. It was reloaded.'), findsOneWidget);
    expect(find.text('16.2 m'), findsWidgets);
    expect(find.text('14.8 m'), findsNothing);
    // Not approved: the reviewer decides again on the new values.
    expect(find.byKey(const Key('chooseApprove')), findsOneWidget);
    expect(find.byKey(const Key('confirmDecision')), findsNothing);

    await _tap(tester, const Key('chooseApprove'));
    await _tap(tester, const Key('confirmDecision'));
    expect(review.decisions, hasLength(2));
    expect(review.decisions.last.treeUpdatedAt, newVersion);
    expect(
      find.text('Approved · it now counts in reports and exports.'),
      findsOneWidget,
    );
  });

  testWidgets('review_unknown_tree_shows_not_found', (tester) async {
    await _open(tester, 'tree-of-project-b');
    expect(find.text('Tree not found'), findsOneWidget);
    expect(find.byKey(const Key('decisionPanel')), findsNothing);
    expect(find.textContaining('Samanea'), findsNothing);
  });

  testWidgets('recheck_uses_leaf_and_bark', (tester) async {
    final review = await _open(tester, 'tree-4');
    expect(find.text('Check again with leaf + bark'), findsOneWidget);
    await _tap(tester, const Key('recheckSpecies'));
    expect(review.recheckOrgans, [
      ['leaf', 'bark'],
    ]);
    expect(find.text('Pterocarpus indicus'), findsOneWidget);
    expect(find.text('91%'), findsOneWidget);
  });

  testWidgets('recheck_shows_server_messages', (tester) async {
    final trees = FakeTreesApi();
    final review = FakeReviewApi.fromTrees(trees.trees)
      ..recheckFailure = const ApiFailure('not_configured');
    await _open(tester, 'tree-4', trees: trees, review: review);
    await _tap(tester, const Key('recheckSpecies'));
    expect(
      find.text("Species check isn't set up on the server"),
      findsOneWidget,
    );

    review.recheckFailure = const ApiFailure('bad_key');
    await _tap(tester, const Key('recheckSpecies'));
    expect(
      find.text("Couldn't run the species check. Try again."),
      findsOneWidget,
    );

    review
      ..recheckFailure = null
      ..recheckMatches = const [];
    await _tap(tester, const Key('recheckSpecies'));
    expect(
      tester.widget<Text>(find.byKey(const Key('speciesVerdict'))).data,
      'No match',
    );
    expect(find.byKey(const Key('recheckError')), findsNothing);
  });

  testWidgets('recheck_without_leaf_or_bark_disabled', (tester) async {
    final trees = FakeTreesApi();
    final review = FakeReviewApi(
      reviews: {
        'tree-4': fakeReview(
          fakeTree(4),
          photos: const [
            TreePhoto(kind: 'fullTree', path: 'p/fullTree.jpg'),
            TreePhoto(kind: 'trunk', path: 'p/trunk.jpg'),
          ],
        ),
      },
    );
    await _open(tester, 'tree-4', trees: trees, review: review);
    final button = tester.widget<OutlinedButton>(
      find.byKey(const Key('recheckSpecies')),
    );
    expect(button.onPressed, isNull);
    expect(find.text('Needs a leaf or bark photo'), findsOneWidget);
    expect(review.recheckOrgans, isEmpty);
  });

  testWidgets('picking_other_match_appends_species_to_note', (tester) async {
    final trees = FakeTreesApi();
    final review = FakeReviewApi(
      reviews: {
        'tree-4': fakeReview(
          fakeTree(4),
          speciesChecks: [
            SpeciesCheck(
              source: 'dashboard',
              organs: const ['leaf'],
              at: DateTime.utc(2026, 12, 14, 9),
              matches: const [
                SpeciesSuggestion(
                  scientificName: 'Samanea saman',
                  localName: 'Pukul lima',
                  score: 0.82,
                ),
                SpeciesSuggestion(
                  scientificName: 'Pterocarpus indicus',
                  localName: 'Angsana',
                  score: 0.09,
                ),
              ],
            ),
          ],
        ),
      },
    );
    await _open(tester, 'tree-4', trees: trees, review: review);
    expect(find.text('Collector chose'), findsOneWidget);

    await _tap(tester, const Key('chooseSendBack'));
    await tester.enterText(
      find.byKey(const Key('decisionNote')),
      'Re-measure girth.',
    );
    await _tap(tester, const Key('chooseApprove'));
    expect(find.byKey(const Key('decisionNote')), findsNothing);

    await _tap(tester, const Key('match-Pterocarpus indicus'));
    final note = tester.widget<TextField>(
      find.byKey(const Key('decisionNote')),
    );
    expect(
      note.controller!.text,
      'Re-measure girth.\n'
      'Species: please check against Pterocarpus indicus (Angsana).',
    );
    expect(
      find.text('Different from the collector: added to the send-back note.'),
      findsOneWidget,
    );

    // Back to the collector's choice: the species line goes.
    await _tap(tester, const Key('match-Samanea saman'));
    expect(note.controller!.text, 'Re-measure girth.');
  });

  testWidgets('user_cannot_see_decision_panel', (tester) async {
    final trees = FakeTreesApi();
    final review = FakeReviewApi(
      reviews: {
        'tree-3': fakeReview(
          fakeTree(3, reviewState: 'sent_back'),
          reviews: [
            ReviewEntry(
              state: 'sent_back',
              at: DateTime.utc(2026, 12, 14, 10),
              note: 'Re-measure girth at 1.3 m',
              reviewerId: 'u1',
            ),
          ],
        ),
      },
    );
    await _open(tester, 'tree-3', trees: trees, review: review, me: _user);
    expect(find.textContaining('T-00003'), findsWidgets);
    expect(find.byKey(const Key('decisionPanel')), findsNothing);
    expect(find.byKey(const Key('chooseApprove')), findsNothing);
    expect(find.byKey(const Key('recheckSpecies')), findsNothing);
    expect(find.byKey(const Key('latestNote')), findsOneWidget);
    expect(find.text('Re-measure girth at 1.3 m'), findsWidgets);
    expect(find.byKey(const Key('historyList')), findsOneWidget);
  });

  testWidgets('admin_of_other_project_cannot_decide', (tester) async {
    // Admin of p2 only, but the tree (somehow visible) is in p1.
    const otherAdmin = Me(
      userId: 'u3',
      displayName: 'Siti N',
      isSuperAdmin: false,
      mustChangePassword: false,
      memberships: [
        Membership(projectId: 'p1', projectName: 'Alpha', role: 'user'),
        Membership(projectId: 'p2', projectName: 'Beta', role: 'admin'),
      ],
    );
    await _open(tester, 'tree-4', me: otherAdmin);
    expect(find.byKey(const Key('decisionPanel')), findsNothing);
  });

  testWidgets('queue_position_and_next', (tester) async {
    // Waiting, oldest synced first: tree 5, 4, 2.
    final review = await _open(tester, 'tree-4');
    expect(find.text('2 of 3 in queue'), findsOneWidget);
    expect(find.byKey(const Key('nextInQueue')), findsNothing);

    await _tap(tester, const Key('chooseApprove'));
    await _tap(tester, const Key('confirmDecision'));
    await _tap(tester, const Key('nextInQueue'));

    expect(currentUri(tester).path, '/trees/tree-2');
    expect(currentUri(tester).queryParameters['p'], 'p1');
    expect(find.textContaining('T-00002 · Samanea saman'), findsOneWidget);
    // Tree 4 is approved now: 5 and 2 wait.
    expect(find.text('2 of 2 in queue'), findsOneWidget);
    expect(review.loads.last, 'tree-2');
  });

  testWidgets('review_fits_at_1024', (tester) async {
    await _open(tester, 'tree-4', size: const Size(1024, 768));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('decisionPanel')), findsOneWidget);
  });

  test('recheck_photos_pick_leaf_then_bark', () {
    expect(
      [for (final p in recheckPhotos(fakePhotos.reversed.toList())) p.kind],
      ['leaf', 'bark'],
    );
    expect(recheckPhotos(fakePhotos.take(3).toList()), isEmpty);
  });

  test('matches_json_keeps_top_3_and_round_trips', () {
    const four = [
      SpeciesSuggestion(scientificName: 'A a', score: 0.5, localName: 'A'),
      SpeciesSuggestion(scientificName: 'B b', score: 0.3),
      SpeciesSuggestion(scientificName: 'C c', score: 0.1),
      SpeciesSuggestion(scientificName: 'D d', score: 0.05),
    ];
    final json = matchesJson(four);
    expect(json, hasLength(3));
    final back = parseMatches(json);
    expect([for (final m in back) m.scientificName], ['A a', 'B b', 'C c']);
    expect(back.first.localName, 'A');
    expect(back.first.score, 0.5);
  });

  test('plantnet_body_has_images_only', () {
    final body = plantnetBody([
      (jpeg: Uint8List.fromList([1, 2, 3]), organ: 'leaf'),
    ]);
    expect(body, {
      'images': [
        {'data': 'AQID', 'organ': 'leaf'},
      ],
    });
  });
}
