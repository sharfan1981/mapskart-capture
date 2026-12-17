import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/sync/sync_service.dart';
import 'package:mapskart_capture/features/trees/data/photo_storage_memory.dart';
import 'package:mapskart_capture/features/trees/data/tag_counter.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fixtures.dart';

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

/// [PrefsTreeStore] whose writes wait for [gate] while it is set.
class _GatedStore implements TreeStore {
  _GatedStore(this._inner);
  final TreeStore _inner;
  Completer<void>? gate;

  @override
  List<TreeRecord> readAll() => _inner.readAll();

  @override
  Future<Result<void, PersistFailure>> writeAll(List<TreeRecord> r) async {
    if (gate case final g?) await g.future;
    return await _inner.writeAll(r);
  }
}

/// Records, at the start of each run, whether tree `t1` was still stored;
/// waits for [gate] while it is set.
class _RecordingSync implements SyncService {
  _RecordingSync(this._repo);
  final TreeRepository _repo;
  final sawTree = <bool>[];
  Completer<void>? gate;

  @override
  Future<SyncState> run() async {
    sawTree.add(_repo.byId('t1') != null);
    if (gate case final g?) await g.future;
    return const Done(0);
  }
}

void main() {
  late ProviderContainer c;
  late _GatedStore store;
  late _RecordingSync sync;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    store = _GatedStore(PrefsTreeStore(prefs));
    final repo = TreeRepository(store, FixedClock(), TagCounter(prefs));
    sync = _RecordingSync(repo);
    c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(FixedClock()),
        photoStorageProvider.overrideWithValue(MemoryPhotoStorage()),
        sessionProvider.overrideWith(_SignedIn.new),
        treeRepositoryProvider.overrideWithValue(repo),
        syncServiceProvider.overrideWithValue(sync),
      ],
    );
    addTearDown(c.dispose);
    await repo.put(
      TreeRecord.fromJson({
        ...completeTree(id: 't1', tag: 'T-AR-00001').toJson(),
        'projectId': _p1.projectId,
        'collectorId': 'user-1',
      }),
      status: RecordStatus.saved,
    );
    expect(c.read(captureProvider.notifier).open('t1'), isTrue);
  });

  test('a_run_triggered_during_the_delete_write_waits_for_it', () async {
    final status = c.read(syncStatusProvider.notifier);
    store.gate = Completer<void>();
    final deleting = c.read(captureProvider.notifier).delete();

    // The delete is mid-write: the tree is still in memory, and a trigger
    // (resume, back online) must not start a run that would queue it.
    expect(c.read(treeRepositoryProvider).byId('t1'), isNotNull);
    expect(await status.run(), isNull);
    expect(sync.sawTree, isEmpty);

    store.gate!.complete();
    expect(await deleting, DeleteOutcome.deleted);
    await pumpEventQueue();

    // The trigger was not lost: it ran once the delete ended, without t1.
    expect(sync.sawTree, [false]);
    expect(c.read(syncStatusProvider), isA<Done>());
  });

  test('delete_is_refused_while_a_sync_runs', () async {
    final status = c.read(syncStatusProvider.notifier);
    sync.gate = Completer<void>();
    final running = status.run();
    await pumpEventQueue();
    expect(c.read(syncStatusProvider), isA<Running>());

    expect(
      await c.read(captureProvider.notifier).delete(),
      DeleteOutcome.refused,
    );
    expect(c.read(treeRepositoryProvider).byId('t1'), isNotNull);
    expect(c.read(captureProvider)?.id, 't1');

    sync.gate!.complete();
    await running;
  });
}
