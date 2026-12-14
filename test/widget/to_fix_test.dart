import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/home/home_screen.dart';
import 'package:mapskart_capture/features/home/home_summary.dart';
import 'package:mapskart_capture/features/map/widgets/tree_sheet.dart';
import 'package:mapskart_capture/features/reviews/review_store.dart';
import 'package:mapskart_capture/features/trees/data/photo_storage_memory.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_capture/l10n/gen/app_localizations.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';

const _p1 = Membership(
  projectId: '11111111-1111-4111-8111-111111111111',
  projectName: 'POC Nilai',
  role: 'user',
  tagPrefix: 'T-',
  collectorCode: 'AR',
);
const _p2 = Membership(
  projectId: '22222222-2222-4222-8222-222222222222',
  projectName: 'Putrajaya Park',
  role: 'user',
  tagPrefix: 'PJ-',
  collectorCode: 'AR',
);

class _SignedIn extends SessionNotifier {
  @override
  Session? build() => Session(
    userId: 'user-1',
    displayName: 'Ahmad Rahman',
    memberships: const [_p1, _p2],
    activeProjectId: _p1.projectId,
  );
}

/// Home with a fake review route; returns the container.
Future<ProviderContainer> _pumpHome(
  WidgetTester tester,
  FixedClock clock, {
  Widget home = const HomeScreen(),
}) async {
  tester.view
    ..physicalSize = const Size(390 * 3, 844 * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      clockProvider.overrideWithValue(clock),
      photoStorageProvider.overrideWithValue(MemoryPhotoStorage()),
      sessionProvider.overrideWith(_SignedIn.new),
    ],
  );
  addTearDown(container.dispose);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(
        path: Routes.captureReview,
        builder: (_, _) => const Scaffold(body: Text('review screen')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<TreeRecord> _save(
  ProviderContainer c,
  WidgetTester tester,
  String id,
  String tag, {
  Membership project = _p1,
}) async {
  final repo = c.read(treeRepositoryProvider);
  final saved = await tester.runAsync(
    () => repo.put(
      TreeRecord.fromJson({
        ...completeTree(id: id, tag: tag).toJson(),
        'projectId': project.projectId,
      }),
      status: RecordStatus.saved,
    ),
  );
  return (saved! as Ok<TreeRecord, PersistFailure>).value;
}

Future<void> _review(
  ProviderContainer c,
  WidgetTester tester,
  List<ReviewUpdate> updates,
) async {
  await tester.runAsync(() => c.read(reviewStoreProvider).merge(updates));
  await tester.pumpAndSettle();
}

DateTime _after(TreeRecord r, int minutes) =>
    r.updatedAt.toUtc().add(Duration(minutes: minutes));

void main() {
  testWidgets('sent_back_record_shows_with_note', (tester) async {
    final c = await _pumpHome(tester, FixedClock());
    final back = await _save(c, tester, 'back', 'T-AR-00001');
    final ok = await _save(c, tester, 'ok', 'T-AR-00002');
    final other = await _save(c, tester, 'other', 'PJ-AR-00001', project: _p2);
    await tester.pumpAndSettle();
    expect(find.text('To fix'), findsNothing);

    await _review(c, tester, [
      ReviewUpdate(
        treeId: back.id,
        state: 'sent_back',
        note: 'Retake the trunk photo',
        at: _after(back, 30),
      ),
      ReviewUpdate(treeId: ok.id, state: 'approved', at: _after(ok, 30)),
      // Another project's record is not listed.
      ReviewUpdate(
        treeId: other.id,
        state: 'sent_back',
        note: 'Wrong park',
        at: _after(other, 30),
      ),
    ]);

    expect(find.text('To fix'), findsOneWidget);
    expect(find.text('Retake the trunk photo'), findsOneWidget);
    expect(find.text('Wrong park'), findsNothing);
    expect(find.textContaining('Sent back Dec 13'), findsOneWidget);
    // The chips in the list.
    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('Sent back'), findsNWidgets(2));

    // Tapping the To fix item opens the record, no question asked.
    await tester.tap(find.text('Retake the trunk photo'));
    await tester.pumpAndSettle();
    expect(find.text('review screen'), findsOneWidget);
  });

  testWidgets('edited_after_send_back_leaves_list', (tester) async {
    final clock = FixedClock();
    final c = await _pumpHome(tester, clock);
    final back = await _save(c, tester, 'back', 'T-AR-00001');
    await _review(c, tester, [
      ReviewUpdate(
        treeId: back.id,
        state: 'sent_back',
        note: 'Retake the trunk photo',
        at: _after(back, 30),
      ),
    ]);
    expect(find.text('Retake the trunk photo'), findsOneWidget);

    // Edited and saved after the review: off the list, chip says edited.
    clock.advance(const Duration(hours: 1));
    final repo = c.read(treeRepositoryProvider);
    await tester.runAsync(
      () => repo.put(repo.byId('back')!, status: RecordStatus.saved),
    );
    await tester.pumpAndSettle();
    expect(find.text('To fix'), findsNothing);
    expect(find.text('Retake the trunk photo'), findsNothing);
    expect(find.text('Sent back · edited'), findsOneWidget);

    // The server reports it resubmitted.
    await _review(c, tester, [
      ReviewUpdate(
        treeId: back.id,
        state: 'resubmitted',
        at: _after(back, 120),
      ),
    ]);
    expect(find.text('Resubmitted'), findsOneWidget);
    expect(find.text('Sent back · edited'), findsNothing);
  });

  testWidgets('approved_record_asks_before_editing', (tester) async {
    final c = await _pumpHome(tester, FixedClock());
    final ok = await _save(c, tester, 'ok', 'T-AR-00002');
    await _review(c, tester, [
      ReviewUpdate(treeId: ok.id, state: 'approved', at: _after(ok, 30)),
    ]);

    await tester.tap(find.textContaining('T-AR-00002'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This record is approved. Saving changes sends it back to review.',
      ),
      findsOneWidget,
    );

    // Cancel stays on Home.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('review screen'), findsNothing);
    expect(find.textContaining('T-AR-00002'), findsOneWidget);

    // Edit anyway opens the review screen.
    await tester.tap(find.textContaining('T-AR-00002'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit anyway'));
    await tester.pumpAndSettle();
    expect(find.text('review screen'), findsOneWidget);
  });

  testWidgets('map_sheet_asks_before_editing_approved', (tester) async {
    final c = await _pumpHome(
      tester,
      FixedClock(),
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Consumer(
            builder: (_, ref, _) =>
                TreeSheet(view: ref.watch(treeViewsProvider).firstOrNull),
          ),
        ),
      ),
    );
    final ok = await _save(c, tester, 'ok', 'T-AR-00002');
    await _review(c, tester, [
      ReviewUpdate(treeId: ok.id, state: 'approved', at: _after(ok, 30)),
    ]);

    await tester.tap(find.text('Open record'));
    await tester.pumpAndSettle();
    expect(find.text('Edit an approved record?'), findsOneWidget);

    // Cancel keeps the sheet.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('review screen'), findsNothing);
    expect(find.text('Open record'), findsOneWidget);

    // Edit anyway opens the record.
    await tester.tap(find.text('Open record'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit anyway'));
    await tester.pumpAndSettle();
    expect(find.text('review screen'), findsOneWidget);
  });
}
