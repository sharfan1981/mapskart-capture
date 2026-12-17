import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/features/home/home_screen.dart';
import 'package:mapskart_capture/features/sync/sync_ledger.dart';
import 'package:mapskart_capture/features/trees/data/photo_storage_memory.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_capture/l10n/gen/app_localizations.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';

void main() {
  testWidgets('rejected_record_shows_reason', (tester) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final clock = FixedClock();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(clock),
        photoStorageProvider.overrideWithValue(MemoryPhotoStorage()),
      ],
    );
    addTearDown(container.dispose);
    final repo = container.read(treeRepositoryProvider);
    final ledger = container.read(syncLedgerProvider);

    final dup = (await repo.put(
      completeTree(id: 'dup', tag: 'OAK-7'),
      status: RecordStatus.saved,
    ) as Ok<TreeRecord, PersistFailure>).value;
    final bad = (await repo.put(
      completeTree(id: 'bad', tag: 'OAK-8'),
      status: RecordStatus.saved,
    ) as Ok<TreeRecord, PersistFailure>).value;
    await repo.put(
      completeTree(id: 'ok', tag: 'OAK-9'),
      status: RecordStatus.saved,
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tag already used. Pick another tag.'), findsNothing);

    // The row updates when the ledger changes.
    await tester.runAsync(() async {
      await ledger.markRejected('dup', 'duplicate_tag', dup.updatedAt);
      await ledger.markRejected('bad', 'not_owner', bad.updatedAt);
    });
    await tester.pumpAndSettle();
    expect(find.text('Tag already used. Pick another tag.'), findsOneWidget);
    expect(find.text('Belongs to another collector.'), findsOneWidget);
    expect(find.text('Not accepted by the server.'), findsNothing);

    // Once edited, the record will be retried: the reason goes away.
    clock.advance(const Duration(minutes: 1));
    await tester.runAsync(
      () => repo.put(repo.byId('dup')!, status: RecordStatus.saved),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tag already used. Pick another tag.'), findsNothing);
    expect(find.text('Belongs to another collector.'), findsOneWidget);
  });
}
