import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';

class FailingStore implements TreeStore {
  @override
  List<TreeRecord> readAll() => const [];
  @override
  Future<Result<void, PersistFailure>> writeAll(List<TreeRecord> r) async =>
      const Err(PersistFailure('disk_full'));
}

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('records round-trip through storage as JSON', () async {
    final repo = TreeRepository(PrefsTreeStore(prefs), FixedClock());
    final result = await repo.put(completeTree(), status: RecordStatus.saved);
    expect(result, isA<Ok<TreeRecord, PersistFailure>>());

    final reloaded = TreeRepository(PrefsTreeStore(prefs), FixedClock());
    final r = reloaded.byId('a')!;
    expect(r.status, RecordStatus.saved);
    expect(r.synced, isFalse);
    expect(r.species?.scientificName, 'Pterocarpus indicus');
    expect(r.girthCm, 81);
    expect(r.gps?.accuracyMeters, 3.2);
    expect(r.defects, {Defect.touchesWires});
    expect(r.photos.length, 3);
  });

  test('newDraft numbers trees after the highest tag', () async {
    final repo = TreeRepository(PrefsTreeStore(prefs), FixedClock());
    await repo.put(emptyTree(tag: 'T-00128'), status: RecordStatus.draft);
    final draft = repo.newDraft(heightMethod: HeightMethod.laser);
    expect(draft.tag, 'T-00129');
    expect(draft.height.method, HeightMethod.laser);
    expect(repo.byId(draft.id), isNull, reason: 'drafts are not saved yet');
  });

  test('a failed write leaves memory and stream unchanged', () async {
    final repo = TreeRepository(FailingStore(), FixedClock());
    final emitted = <List<TreeRecord>>[];
    final sub = repo.watchAll().listen(emitted.add);
    final result = await repo.put(completeTree(), status: RecordStatus.saved);
    await Future<void>.delayed(Duration.zero);
    expect(result, isA<Err<TreeRecord, PersistFailure>>());
    expect(repo.all, isEmpty);
    expect(emitted, [isEmpty]);
    await sub.cancel();
  });

  test('markSynced flags only the given ids', () async {
    final repo = TreeRepository(PrefsTreeStore(prefs), FixedClock());
    await repo.put(completeTree(), status: RecordStatus.saved);
    await repo.put(
      completeTree(id: 'b', tag: 'T-00002'),
      status: RecordStatus.saved,
    );
    await repo.markSynced({'a'});
    expect(repo.byId('a')!.synced, isTrue);
    expect(repo.byId('b')!.synced, isFalse);
  });
}
