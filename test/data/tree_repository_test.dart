import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/features/trees/data/tag_counter.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';

class FailingStore implements TreeStore {
  @override
  List<TreeRecord> readAll() => const [];
  @override
  Future<Result<void, PersistFailure>> writeAll(List<TreeRecord> r) async =>
      const Err(PersistFailure('disk_full'));
}

const _ar = Membership(
  projectId: '11111111-1111-4111-8111-111111111111',
  projectName: 'POC Nilai',
  role: 'user',
  tagPrefix: 'T-',
  collectorCode: 'AR',
);
const _other = Membership(
  projectId: '22222222-2222-4222-8222-222222222222',
  projectName: 'Putrajaya Park',
  role: 'user',
  tagPrefix: 'T-',
  collectorCode: 'AR',
);
final _uuidV4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

class _EmptyStore implements TreeStore {
  @override
  List<TreeRecord> readAll() => const [];
  @override
  Future<Result<void, PersistFailure>> writeAll(List<TreeRecord> r) async =>
      const Ok(null);
}

void main() {
  late SharedPreferences prefs;
  late TagCounter tags;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    tags = TagCounter(prefs);
  });

  TreeRepository repoOver(TreeStore store) =>
      TreeRepository(store, FixedClock(), tags);

  TreeRecord draftIn(TreeRepository repo, [Membership project = _ar]) =>
      repo.newDraft(
        heightMethod: HeightMethod.laser,
        project: project,
        collectorId: 'user-1',
      );

  /// A saved record in [project] with [tag].
  TreeRecord inProject(String id, String tag, Membership project) =>
      TreeRecord.fromJson({
        ...emptyTree(id: id, tag: tag).toJson(),
        'projectId': project.projectId,
        'collectorId': 'user-1',
      });

  test('records round-trip through storage as JSON', () async {
    final repo = repoOver(PrefsTreeStore(prefs));
    final result = await repo.put(completeTree(), status: RecordStatus.saved);
    expect(result, isA<Ok<TreeRecord, PersistFailure>>());

    final reloaded = repoOver(PrefsTreeStore(prefs));
    final r = reloaded.byId('a')!;
    expect(r.status, RecordStatus.saved);
    expect(r.synced, isFalse);
    expect(r.species?.scientificName, 'Pterocarpus indicus');
    expect(r.girthCm, 81);
    expect(r.gps?.accuracyMeters, 3.2);
    expect(r.defects, {Defect.touchesWires});
    expect(r.photos.length, 3);
  });

  test('new_draft_has_uuid_and_stamps', () {
    final repo = repoOver(PrefsTreeStore(prefs));
    final draft = draftIn(repo);
    expect(draft.id, matches(_uuidV4));
    expect(draft.projectId, _ar.projectId);
    expect(draft.collectorId, 'user-1');
    expect(draft.tag, 'T-AR-00001');
    expect(draft.height.method, HeightMethod.laser);
    expect(repo.byId(draft.id), isNull, reason: 'drafts are not saved yet');
    expect(draftIn(repo).id, isNot(draft.id));
  });

  test('newDraft numbers trees after the highest tag in the series', () async {
    final repo = repoOver(PrefsTreeStore(prefs));
    await repo.put(
      inProject('a', 'T-AR-00128', _ar),
      status: RecordStatus.draft,
    );
    expect(draftIn(repo).tag, 'T-AR-00129');
  });

  test('next_tag_uses_server_high_water', () async {
    await tags.raiseTo(_ar.projectId, 41);
    final repo = repoOver(PrefsTreeStore(prefs));
    expect(draftIn(repo).tag, 'T-AR-00042');
  });

  test('next_tag_ignores_other_projects_and_typed_tags', () async {
    final repo = repoOver(PrefsTreeStore(prefs));
    await repo.put(
      inProject('a', 'T-AR-00003', _ar),
      status: RecordStatus.saved,
    );
    // Same series, other project.
    await repo.put(
      inProject('b', 'T-AR-00090', _other),
      status: RecordStatus.saved,
    );
    // Typed tags in this project.
    await repo.put(
      inProject('c', 'OAK-00070', _ar),
      status: RecordStatus.saved,
    );
    await repo.put(inProject('d', 'T-AR-60x', _ar), status: RecordStatus.saved);
    // Old-style tag with no project.
    await repo.put(
      emptyTree(id: 'e', tag: 'T-00050'),
      status: RecordStatus.saved,
    );
    await tags.raiseTo(_other.projectId, 99);
    expect(draftIn(repo).tag, 'T-AR-00004');
    expect(draftIn(repo, _other).tag, 'T-AR-00100');
  });

  test('abandoned_draft_does_not_burn_a_number', () async {
    final repo = repoOver(PrefsTreeStore(prefs));
    final abandoned = draftIn(repo);
    expect(abandoned.tag, 'T-AR-00001');
    expect(tags.highWater(_ar.projectId), 0);
    final kept = draftIn(repo);
    expect(kept.tag, 'T-AR-00001');
    await repo.put(kept, status: RecordStatus.draft);
    expect(tags.highWater(_ar.projectId), 1);
    expect(draftIn(repo).tag, 'T-AR-00002');
  });

  test('saving_raises_the_counter_for_the_generated_tag', () async {
    final repo = repoOver(PrefsTreeStore(prefs));
    await tags.raiseTo(_ar.projectId, 9);
    final draft = draftIn(repo);
    expect(draft.tag, 'T-AR-00010');
    await repo.put(draft, status: RecordStatus.saved);
    expect(tags.highWater(_ar.projectId), 10);
    // Counter survives the record being gone from local storage.
    final fresh = repoOver(_EmptyStore());
    expect(draftIn(fresh).tag, 'T-AR-00011');
  });

  test('a failed save does not raise the counter', () async {
    final repo = repoOver(FailingStore());
    await repo.put(draftIn(repo), status: RecordStatus.draft);
    expect(tags.highWater(_ar.projectId), 0);
  });

  test('replaceAll writes and emits the new list', () async {
    final repo = repoOver(PrefsTreeStore(prefs));
    await repo.put(emptyTree(), status: RecordStatus.saved);
    final emitted = <List<TreeRecord>>[];
    final sub = repo.watchAll().listen(emitted.add);
    await Future<void>.delayed(Duration.zero);
    final result = await repo.replaceAll([inProject('x', 'T-AR-00001', _ar)]);
    await Future<void>.delayed(Duration.zero);
    expect(result, isA<Ok<void, PersistFailure>>());
    expect(repo.byId('a'), isNull);
    expect(repo.byId('x')?.projectId, _ar.projectId);
    expect(emitted.last.single.id, 'x');
    expect(repoOver(PrefsTreeStore(prefs)).byId('x'), isNotNull);
    await sub.cancel();
  });

  test('a failed replaceAll keeps the old records', () async {
    final repo = repoOver(FailingStore());
    final result = await repo.replaceAll([emptyTree(id: 'x')]);
    expect(result, isA<Err<void, PersistFailure>>());
    expect(repo.all, isEmpty);
  });

  test('a failed write leaves memory and stream unchanged', () async {
    final repo = repoOver(FailingStore());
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
    final repo = repoOver(PrefsTreeStore(prefs));
    await repo.put(completeTree(), status: RecordStatus.saved);
    await repo.put(
      completeTree(id: 'b', tag: 'T-XX-00002'),
      status: RecordStatus.saved,
    );
    await repo.markSynced({'a'});
    expect(repo.byId('a')!.synced, isTrue);
    expect(repo.byId('b')!.synced, isFalse);
  });

  test('delete_removes_record_and_keeps_counter', () async {
    final repo = repoOver(PrefsTreeStore(prefs));
    final first = draftIn(repo);
    expect(first.tag, 'T-AR-00001');
    await repo.put(first, status: RecordStatus.saved);
    await repo.put(completeTree(id: 'b'), status: RecordStatus.saved);
    final emitted = <List<TreeRecord>>[];
    final sub = repo.watchAll().listen(emitted.add);

    final result = await repo.delete(first.id);
    await Future<void>.delayed(Duration.zero);

    expect(result, isA<Ok<void, PersistFailure>>());
    expect(repo.byId(first.id), isNull);
    expect(repo.byId('b'), isNotNull);
    expect(repoOver(PrefsTreeStore(prefs)).byId(first.id), isNull);
    expect(emitted.last.map((r) => r.id), ['b']);
    // The deleted tree's number is not reused.
    expect(tags.highWater(_ar.projectId), 1);
    expect(draftIn(repo).tag, 'T-AR-00002');
    // Deleting an id that isn't stored changes nothing.
    expect(await repo.delete('missing'), isA<Ok<void, PersistFailure>>());
    await sub.cancel();
  });

  test('a failed delete keeps the record', () async {
    final store = _FlakyStore();
    final repo = repoOver(store);
    await repo.put(completeTree(), status: RecordStatus.saved);
    store.fail = true;
    final result = await repo.delete('a');
    expect(result, isA<Err<void, PersistFailure>>());
    expect(repo.byId('a'), isNotNull);
  });
}

class _FlakyStore implements TreeStore {
  bool fail = false;
  @override
  List<TreeRecord> readAll() => const [];
  @override
  Future<Result<void, PersistFailure>> writeAll(List<TreeRecord> r) async =>
      fail ? const Err(PersistFailure('disk_full')) : const Ok(null);
}
