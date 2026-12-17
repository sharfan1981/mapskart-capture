import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/review_screen.dart';
import 'package:mapskart_capture/features/reviews/review_store.dart';
import 'package:mapskart_capture/features/sync/sync_ledger.dart';
import 'package:mapskart_capture/features/sync/sync_service.dart';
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

class _SignedIn extends SessionNotifier {
  @override
  Session? build() => Session(
    userId: 'user-1',
    displayName: 'Ahmad Rahman',
    memberships: const [_p1],
    activeProjectId: _p1.projectId,
  );
}

/// A sync run that never ends.
class _Running extends SyncStatusNotifier {
  @override
  SyncState build() => const Running();
}

/// A sync service whose runs wait for [gate].
class _GatedSync implements SyncService {
  final gate = Completer<void>();

  @override
  Future<SyncState> run() async {
    await gate.future;
    return const Done(0);
  }
}

/// A 1×1 PNG, so the review thumbnails have something real to decode.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwAD'
  'hgGAWjR9awAAAABJRU5ErkJggg==',
);

const _deleteTree = 'Delete tree';
const _body =
    "This tree and its photos are removed from this phone. This can't be "
    'undone.';

late MemoryPhotoStorage _photos;

/// A router with a stub Home and the real Review step; returns the
/// container and the router.
Future<(ProviderContainer, GoRouter)> _pump(
  WidgetTester tester, {
  bool syncing = false,
  SyncService? sync,
}) async {
  tester.view
    ..physicalSize = const Size(390 * 3, 844 * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  _photos = MemoryPhotoStorage();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      clockProvider.overrideWithValue(FixedClock()),
      photoStorageProvider.overrideWithValue(_photos),
      sessionProvider.overrideWith(_SignedIn.new),
      if (syncing) syncStatusProvider.overrideWith(_Running.new),
      if (sync != null) syncServiceProvider.overrideWithValue(sync),
    ],
  );
  addTearDown(container.dispose);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (_, _) => const Scaffold(body: Text('home screen')),
      ),
      GoRoute(
        path: Routes.captureReview,
        builder: (_, _) => const ReviewScreen(),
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
  return (container, router);
}

/// Saves a complete tree [id] in the project, with its photo files stored.
Future<TreeRecord> _saved(
  ProviderContainer c,
  WidgetTester tester,
  String id, {
  String tag = 'T-AR-00001',
}) async {
  final record = TreeRecord.fromJson({
    ...completeTree(id: id, tag: tag).toJson(),
    'projectId': _p1.projectId,
    'collectorId': 'user-1',
  });
  final saved = await tester.runAsync(() async {
    for (final key in record.photos.values) {
      await _photos.save(_png, key);
    }
    return await c
        .read(treeRepositoryProvider)
        .put(record, status: RecordStatus.saved);
  });
  return (saved! as Ok<TreeRecord, PersistFailure>).value;
}

/// Opens [id] (or a new capture) on the Review step.
Future<void> _openReview(
  ProviderContainer c,
  GoRouter router,
  WidgetTester tester, [
  String? id,
]) async {
  final capture = c.read(captureProvider.notifier);
  if (id == null) {
    capture.startNew();
  } else {
    expect(capture.open(id), isTrue);
  }
  router.go(Routes.captureReview);
  await tester.pumpAndSettle();
}

Finder _deleteButton() => find.ancestor(
  of: find.text(_deleteTree),
  matching: find.byType(TextButton),
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Taps the dialog's Delete and lets the deletion's storage writes, which
/// need real async, finish.
Future<void> _confirmDelete(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextButton, 'Delete'));
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('new_capture_shows_delete_and_discards_it', (tester) async {
    final (c, router) = await _pump(tester);
    await _openReview(c, router, tester);
    final draft = c.read(captureProvider)!;
    const key = 'new-leaf-1';
    await tester.runAsync(() => _photos.save(_png, key));
    c
        .read(captureProvider.notifier)
        .edit((r) => r.copyWith(photos: {PhotoKind.leaf: key}));
    await tester.pumpAndSettle();
    expect(c.read(treeRepositoryProvider).byId(draft.id), isNull);

    await _tap(tester, _deleteButton());
    expect(find.text('Delete ${draft.tag}?'), findsOneWidget);
    await _confirmDelete(tester);

    expect(find.text('home screen'), findsOneWidget);
    expect(find.text('Tree deleted'), findsOneWidget);
    expect(c.read(captureProvider), isNull);
    expect(c.read(treeRepositoryProvider).all, isEmpty);
    expect(await tester.runAsync(() => _photos.load(key)), isNull);
  });

  testWidgets('cancel_keeps_the_tree', (tester) async {
    final (c, router) = await _pump(tester);
    final saved = await _saved(c, tester, 'keep');
    await _openReview(c, router, tester, saved.id);

    await _tap(tester, _deleteButton());
    expect(find.text('Delete T-AR-00001?'), findsOneWidget);
    expect(find.text(_body), findsOneWidget);
    await _tap(tester, find.widgetWithText(TextButton, 'Cancel'));

    expect(find.text('Delete T-AR-00001?'), findsNothing);
    expect(find.text('home screen'), findsNothing);
    expect(c.read(captureProvider)?.id, saved.id);
    expect(c.read(treeRepositoryProvider).byId(saved.id), isNotNull);
    expect(
      await tester.runAsync(() => _photos.load(saved.photos.values.first)),
      isNotNull,
    );
  });

  testWidgets('delete_removes_record_photos_and_ledger_entry', (tester) async {
    final (c, router) = await _pump(tester);
    final saved = await _saved(c, tester, 'gone');
    final other = await _saved(c, tester, 'other', tag: 'T-AR-00002');
    final ledger = c.read(syncLedgerProvider);
    await tester.runAsync(() async {
      // Partly uploaded, then refused: still never accepted.
      await ledger.markPhotoUploaded(
        saved.id,
        PhotoKind.trunk,
        saved.photos[PhotoKind.trunk]!,
      );
      await ledger.markRejected(saved.id, 'invalid', saved.updatedAt);
    });
    await _openReview(c, router, tester, saved.id);

    await _tap(tester, _deleteButton());
    await _confirmDelete(tester);

    expect(find.text('home screen'), findsOneWidget);
    expect(find.text('Tree deleted'), findsOneWidget);
    final repo = c.read(treeRepositoryProvider);
    expect(repo.byId(saved.id), isNull);
    expect(repo.byId(other.id), isNotNull);
    for (final key in saved.photos.values) {
      expect(await tester.runAsync(() => _photos.load(key)), isNull);
    }
    for (final key in other.photos.values) {
      expect(await tester.runAsync(() => _photos.load(key)), isNotNull);
    }
    expect(ledger.rejection(saved.id), isNull);
    expect(
      ledger.photoUploaded(
        saved.id,
        PhotoKind.trunk,
        saved.photos[PhotoKind.trunk]!,
      ),
      isFalse,
    );
    // The number is not reused.
    c.read(captureProvider.notifier).startNew();
    expect(c.read(captureProvider)!.tag, 'T-AR-00003');
  });

  testWidgets('hidden_once_the_server_accepted_it', (tester) async {
    final (c, router) = await _pump(tester);
    final saved = await _saved(c, tester, 'accepted');
    // Accepted, then edited: no longer synced, but the server has it.
    final repo = c.read(treeRepositoryProvider);
    await tester.runAsync(() async {
      await c.read(syncLedgerProvider).markAccepted(saved.id);
      await repo.markSynced({saved.id});
      await repo.put(
        repo.byId(saved.id)!.copyWith(girthCm: 90),
        status: RecordStatus.saved,
      );
    });
    expect(repo.byId(saved.id)!.synced, isFalse);
    await _openReview(c, router, tester, saved.id);
    expect(find.text(_deleteTree), findsNothing);
  });

  testWidgets('hidden_for_a_synced_tree_without_a_ledger_mark', (tester) async {
    final (c, router) = await _pump(tester);
    final saved = await _saved(c, tester, 'old');
    await tester.runAsync(
      () => c.read(treeRepositoryProvider).markSynced({saved.id}),
    );
    await _openReview(c, router, tester, saved.id);
    expect(find.text(_deleteTree), findsNothing);
  });

  testWidgets('hidden_for_a_sent_back_tree', (tester) async {
    final (c, router) = await _pump(tester);
    final saved = await _saved(c, tester, 'back');
    await tester.runAsync(
      () => c.read(reviewStoreProvider).merge([
        ReviewUpdate(
          treeId: saved.id,
          state: 'sent_back',
          note: 'Retake the trunk photo',
          at: saved.updatedAt.toUtc().add(const Duration(minutes: 30)),
        ),
      ]),
    );
    await _openReview(c, router, tester, saved.id);
    expect(find.text(_deleteTree), findsNothing);
  });

  testWidgets('disappears_when_a_sync_accepts_it_on_screen', (tester) async {
    final (c, router) = await _pump(tester);
    final saved = await _saved(c, tester, 'racing');
    await _openReview(c, router, tester, saved.id);
    expect(find.text(_deleteTree), findsOneWidget);

    await tester.runAsync(
      () => c.read(syncLedgerProvider).markAccepted(saved.id),
    );
    await tester.pumpAndSettle();
    expect(find.text(_deleteTree), findsNothing);
  });

  testWidgets('a_sync_started_while_confirming_blocks_the_delete', (
    tester,
  ) async {
    final sync = _GatedSync();
    final (c, router) = await _pump(tester, sync: sync);
    final saved = await _saved(c, tester, 'confirming');
    await _openReview(c, router, tester, saved.id);

    await _tap(tester, _deleteButton());
    expect(find.byType(AlertDialog), findsOneWidget);
    // Auto-sync fires (resume, back online) while the dialog is open.
    unawaited(c.read(syncStatusProvider.notifier).run());
    await tester.pump();
    await _confirmDelete(tester);

    expect(find.text('home screen'), findsNothing);
    expect(find.text('Tree deleted'), findsNothing);
    expect(find.text('Syncing…'), findsOneWidget);
    expect(c.read(treeRepositoryProvider).byId(saved.id), isNotNull);
    expect(c.read(captureProvider)?.id, saved.id);

    sync.gate.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('disabled_while_syncing', (tester) async {
    final (c, router) = await _pump(tester, syncing: true);
    final saved = await _saved(c, tester, 'busy');
    await _openReview(c, router, tester, saved.id);

    expect(find.text(_deleteTree), findsNothing);
    final button = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('Syncing…'),
        matching: find.byType(TextButton),
      ),
    );
    expect(button.onPressed, isNull);
    await _tap(tester, find.text('Syncing…'));
    expect(find.byType(AlertDialog), findsNothing);
    expect(c.read(treeRepositoryProvider).byId(saved.id), isNotNull);
  });
}
