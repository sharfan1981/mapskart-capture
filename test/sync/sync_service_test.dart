import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/features/reviews/review_store.dart';
import 'package:mapskart_capture/features/settings/data/app_settings.dart';
import 'package:mapskart_capture/features/sync/auto_sync.dart';
import 'package:mapskart_capture/features/sync/network_status.dart';
import 'package:mapskart_capture/features/sync/sync_ledger.dart';
import 'package:mapskart_capture/features/sync/sync_payload.dart';
import 'package:mapskart_capture/features/sync/sync_service.dart';
import 'package:mapskart_capture/features/trees/data/photo_storage_memory.dart';
import 'package:mapskart_capture/features/trees/data/tag_counter.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';
import '../helpers/fake_server_api.dart';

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
  tagPrefix: 'PJ-',
  collectorCode: 'AR',
);

String _id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

class FakeNetwork implements NetworkStatus {
  NetworkKind kind = NetworkKind.wifi;
  final _changes = StreamController<NetworkKind>.broadcast();

  @override
  Future<NetworkKind> current() async => kind;

  @override
  Stream<NetworkKind> get changes => _changes.stream;
}

/// Holds every `syncPush` until [gate] completes.
class _GatedApi extends FakeServerApi {
  final gate = Completer<void>();

  @override
  Future<Result<PushOutcome, ServerFailure>> syncPush(
    String projectId,
    List<Map<String, Object?>> items,
  ) async {
    await gate.future;
    return await super.syncPush(projectId, items);
  }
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

/// Runs [onCall] with the method name inside every upload, push and
/// review fetch, before answering.
class _CallHookApi extends FakeServerApi {
  void Function(String method)? onCall;

  @override
  Future<Result<void, ServerFailure>> uploadPhoto(
    String path,
    Uint8List jpeg,
  ) async {
    onCall?.call('uploadPhoto');
    return await super.uploadPhoto(path, jpeg);
  }

  @override
  Future<Result<PushOutcome, ServerFailure>> syncPush(
    String projectId,
    List<Map<String, Object?>> items,
  ) async {
    onCall?.call('syncPush');
    return await super.syncPush(projectId, items);
  }

  @override
  Future<Result<List<ReviewUpdate>, ServerFailure>> myReviewsSince(
    DateTime? since,
  ) async {
    onCall?.call('myReviewsSince');
    return await super.myReviewsSince(since);
  }
}

/// Awaits [onCall] with the method name inside every upload and push,
/// before answering.
class _AwaitHookApi extends FakeServerApi {
  Future<void> Function(String method)? onCall;

  @override
  Future<Result<void, ServerFailure>> uploadPhoto(
    String path,
    Uint8List jpeg,
  ) async {
    await onCall?.call('uploadPhoto');
    return await super.uploadPhoto(path, jpeg);
  }

  @override
  Future<Result<PushOutcome, ServerFailure>> syncPush(
    String projectId,
    List<Map<String, Object?>> items,
  ) async {
    await onCall?.call('syncPush');
    return await super.syncPush(projectId, items);
  }
}

/// Runs [onHighWater] inside `myTagHighWater`, i.e. during a renumber.
class _HookedApi extends FakeServerApi {
  void Function()? onHighWater;

  @override
  Future<Result<int, ServerFailure>> myTagHighWater(String projectId) async {
    onHighWater?.call();
    return await super.myTagHighWater(projectId);
  }
}

void main() {
  late SharedPreferences prefs;
  late FakeServerApi api;
  late FixedClock clock;
  late TagCounter tags;
  late TreeRepository repo;
  late MemoryPhotoStorage photos;
  late SyncLedger ledger;
  late FakeNetwork network;
  late AppSettings settings;

  /// The signed-in user, as the service reads it.
  late String? currentUser;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    api = FakeServerApi();
    clock = FixedClock();
    tags = TagCounter(prefs);
    repo = TreeRepository(PrefsTreeStore(prefs), clock, tags);
    photos = MemoryPhotoStorage();
    ledger = SyncLedger(prefs);
    network = FakeNetwork();
    settings = const AppSettings();
    currentUser = 'user-1';
  });

  ServerSyncService service([FakeServerApi? with_]) => ServerSyncService(
    api: with_ ?? api,
    repo: repo,
    ledger: ledger,
    tags: tags,
    photos: photos,
    network: network,
    installId: 'install-1',
    project: () => _ar,
    user: () => currentUser,
    settings: () => settings,
  );

  /// A saved, unsynced record numbered [n], with [photoCount] stored photos.
  Future<TreeRecord> build(
    int n, {
    Membership? project = _ar,
    int photoCount = 2,
    String? tag,
    RecordStatus status = RecordStatus.saved,
    String collector = 'user-1',
  }) async {
    final id = _id(n);
    final keys = {
      for (final k in [PhotoKind.fullTree, PhotoKind.trunk].take(photoCount))
        k: '$id-${k.name}',
    };
    for (final key in keys.values) {
      await photos.save(Uint8List.fromList([n % 256, 1, 2]), key);
    }
    return TreeRecord.fromJson({
      ...emptyTree(
        id: id,
        tag: tag ?? TagCounter.format(project ?? _ar, n),
      ).toJson(),
      'status': status.name,
      'synced': false,
      'projectId': project?.projectId,
      'collectorId': collector,
    }).copyWith(photos: keys);
  }

  Future<void> seed(List<TreeRecord> records) async {
    await repo.replaceAll([...repo.all, ...records]);
  }

  /// Ids of the records in every `syncPush` call to [of], call by call.
  List<List<String>> pushedIdsOf(FakeServerApi of) => [
    for (final c in of.calls)
      if (c.$1 == 'syncPush')
        [
          for (final item in c.$2[1]! as List<Map<String, Object?>>)
            (item['record']! as Map)['id']! as String,
        ],
  ];

  /// Ids of the records in every `syncPush` call, call by call.
  List<List<String>> pushedIds() => [
    for (final c in api.calls)
      if (c.$1 == 'syncPush')
        [
          for (final item in c.$2[1]! as List<Map<String, Object?>>)
            (item['record']! as Map)['id']! as String,
        ],
  ];

  test('run_marks_already_synced_records_accepted', () async {
    final r = (await build(1)).copyWith(synced: true);
    await seed([r]);
    expect(ledger.accepted(r.id), isFalse);

    // Nothing to push: the run still backfills the mark.
    await service().run();
    expect(ledger.accepted(r.id), isTrue);

    // A later edit unsyncs the tree, but the server still has it.
    final edited = await repo.put(
      repo.byId(r.id)!.copyWith(girthCm: 99),
      status: RecordStatus.saved,
    );
    expect((edited as Ok<TreeRecord, PersistFailure>).value.synced, isFalse);
    expect(serverHasTree(repo.byId(r.id)!, ledger, ReviewStore(prefs)), isTrue);
  });

  test('uploads_photos_then_pushes_and_marks_synced', () async {
    await seed([await build(1)]);

    final state = await service().run();

    expect(api.methodsCalled, ['uploadPhoto', 'uploadPhoto', 'syncPush']);
    expect(repo.byId(_id(1))!.synced, isTrue);
    expect(state, isA<Done>().having((s) => s.count, 'count', 1));
    expect(
      api.uploadedPhotos.keys,
      unorderedEquals([
        photoPath(_ar.projectId, _id(1), PhotoKind.fullTree),
        photoPath(_ar.projectId, _id(1), PhotoKind.trunk),
      ]),
    );
    final push = api.calls.last.$2;
    expect(push[0], _ar.projectId);
    final item = (push[1]! as List<Map<String, Object?>>).single;
    expect(
      item['photos'],
      unorderedEquals([
        {
          'kind': 'fullTree',
          'path': photoPath(_ar.projectId, _id(1), PhotoKind.fullTree),
          'width': null,
          'height': null,
        },
        {
          'kind': 'trunk',
          'path': photoPath(_ar.projectId, _id(1), PhotoKind.trunk),
          'width': null,
          'height': null,
        },
      ]),
    );
    expect((item['device']! as Map)['name'], 'install-1');
    // Accepted: the ledger still knows the server has the photos.
    expect(
      ledger.photoUploaded(_id(1), PhotoKind.trunk, '${_id(1)}-trunk'),
      isTrue,
    );
    expect(ledger.accepted(_id(1)), isTrue);
  });

  test('rejected_record_is_not_marked_accepted', () async {
    await seed([await build(1)]);
    api.rejectOnPush = {_id(1): 'invalid'};
    await service().run();
    expect(ledger.accepted(_id(1)), isFalse);
  });

  test('leaf_photo_is_uploaded_and_listed', () async {
    final r = await build(1, photoCount: 0);
    final key = '${_id(1)}-leaf-1';
    await photos.save(Uint8List.fromList([7, 7]), key);
    await seed([
      r.copyWith(photos: {PhotoKind.leaf: key}),
    ]);

    await service().run();

    expect(api.uploadedPhotos.keys, [
      photoPath(_ar.projectId, _id(1), PhotoKind.leaf),
    ]);
    final item = (api.calls.last.$2[1]! as List<Map<String, Object?>>).single;
    expect(
      [for (final p in item['photos']! as List) (p as Map)['kind']],
      ['leaf'],
    );
  });

  test('sent_back_record_resends_only_changed_photos', () async {
    await seed([await build(1)]);
    api.rejectOnPush = {_id(1): 'invalid'};
    await service().run();
    api.rejectOnPush = {};
    clock.advance(const Duration(minutes: 1));
    await repo.put(repo.byId(_id(1))!, status: RecordStatus.saved);
    await service().run();
    expect(repo.byId(_id(1))!.synced, isTrue);
    expect(ledger.rejection(_id(1)), isNull);

    // An Admin sends it back; the collector fixes a field and saves.
    api.calls.clear();
    clock.advance(const Duration(minutes: 1));
    await repo.put(
      repo.byId(_id(1))!.copyWith(girthCm: 120),
      status: RecordStatus.saved,
    );
    expect(repo.byId(_id(1))!.synced, isFalse);
    await service().run();
    expect(api.methodsCalled, ['syncPush'], reason: 'photos unchanged');

    // A retaken photo has a new key: only that one goes again.
    api.calls.clear();
    await photos.save(Uint8List.fromList([9, 9]), 'retaken-trunk');
    clock.advance(const Duration(minutes: 1));
    final r = repo.byId(_id(1))!;
    await repo.put(
      r.copyWith(photos: {...r.photos, PhotoKind.trunk: 'retaken-trunk'}),
      status: RecordStatus.saved,
    );
    await service().run();
    expect(api.methodsCalled, ['uploadPhoto', 'syncPush']);
    expect(api.calls.first.$2[0], endsWith('/trunk.jpg'));
  });

  test('photo_failure_keeps_record_pending', () async {
    await seed([await build(1), await build(2)]);
    api.failNext('uploadPhoto', const ServerFailure('server'));

    final state = await service().run();

    expect(pushedIds(), [
      [_id(2)],
    ]);
    expect(repo.byId(_id(1))!.synced, isFalse);
    expect(repo.byId(_id(2))!.synced, isTrue);
    expect(state, isA<SyncFailed>().having((s) => s.code, 'code', 'server'));
  });

  test('offline_photo_upload_ends_the_run', () async {
    await seed([await build(1), await build(2), await build(3)]);
    api.failNext('uploadPhoto', const ServerFailure('offline'));

    final state = await service().run();

    // One failed upload, then nothing: every other call would wait for
    // its own timeout.
    expect(api.methodsCalled, ['uploadPhoto']);
    expect(repo.all.where((r) => r.synced), isEmpty);
    expect(state, isA<Offline>());
  });

  test('push_failure_keeps_record_pending', () async {
    await seed([await build(1)]);
    api.failNext('syncPush', const ServerFailure('offline'));

    final state = await service().run();

    expect(api.methodsCalled, ['uploadPhoto', 'uploadPhoto', 'syncPush']);
    expect(repo.byId(_id(1))!.synced, isFalse);
    expect(state, isA<Offline>());
    // The confirmed uploads are remembered.
    expect(
      ledger.photoUploaded(_id(1), PhotoKind.trunk, '${_id(1)}-trunk'),
      isTrue,
    );
  });

  test('uploaded_photos_not_resent', () async {
    await seed([await build(1)]);
    api.failNext('syncPush', const ServerFailure('server'));
    await service().run();
    expect(repo.byId(_id(1))!.synced, isFalse);
    api.calls.clear();

    final state = await service().run();

    expect(api.methodsCalled.where((m) => m == 'uploadPhoto'), isEmpty);
    expect(api.methodsCalled, ['syncPush']);
    final item = (api.calls.single.$2[1]! as List<Map<String, Object?>>).single;
    expect(item['photos'], hasLength(2));
    expect(repo.byId(_id(1))!.synced, isTrue);
    expect(state, isA<Done>());
  });

  test('rejected_item_keeps_others_synced', () async {
    // A typed tag (not in the collector's series) waits for an edit.
    await seed([await build(1), await build(2, tag: 'OAK-7'), await build(3)]);
    api.rejectOnPush = {_id(2): 'duplicate_tag'};

    final state = await service().run();

    expect(repo.byId(_id(1))!.synced, isTrue);
    expect(repo.byId(_id(3))!.synced, isTrue);
    expect(repo.byId(_id(2))!.synced, isFalse);
    expect(repo.byId(_id(2))!.tag, 'OAK-7');
    expect(ledger.rejection(_id(2)), 'duplicate_tag');
    expect(state, isA<NeedsAttention>().having((s) => s.count, 'count', 1));
  });

  test('rejected_item_not_retried_until_edited', () async {
    await seed([await build(1)]);
    api.rejectOnPush = {_id(1): 'invalid'};
    await service().run();
    expect(ledger.rejection(_id(1)), 'invalid');
    api
      ..calls.clear()
      ..rejectOnPush = {};

    final again = await service().run();
    expect(api.methodsCalled, isEmpty);
    expect(again, isA<NeedsAttention>().having((s) => s.count, 'count', 1));
    expect(repo.byId(_id(1))!.synced, isFalse);

    clock.advance(const Duration(minutes: 1));
    await repo.put(repo.byId(_id(1))!, status: RecordStatus.saved);
    final edited = await service().run();

    expect(pushedIds(), [
      [_id(1)],
    ]);
    expect(api.methodsCalled, ['syncPush']);
    expect(repo.byId(_id(1))!.synced, isTrue);
    expect(ledger.rejection(_id(1)), isNull);
    expect(edited, isA<Done>());
  });

  test('duplicate_generated_tag_is_renumbered', () async {
    await tags.raiseTo(_ar.projectId, 9);
    await seed([await build(5)]);
    expect(repo.byId(_id(5))!.tag, 'T-AR-00005');
    api.rejectOnPush = {_id(5): 'duplicate_tag'};

    await service().run();

    final r = repo.byId(_id(5))!;
    expect(r.tag, 'T-AR-00010');
    expect(r.synced, isFalse);
    expect(r.status, RecordStatus.saved);
    expect(r.photos, hasLength(2));
    expect(tags.highWater(_ar.projectId), 10);
    expect(ledger.rejection(_id(5)), isNull);

    api
      ..calls.clear()
      ..rejectOnPush = {};
    final state = await service().run();

    expect(api.methodsCalled, ['syncPush']);
    final item = (api.calls.single.$2[1]! as List<Map<String, Object?>>).single;
    expect((item['record']! as Map)['tag'], 'T-AR-00010');
    expect(repo.byId(_id(5))!.synced, isTrue);
    expect(state, isA<Done>());
  });

  test('batches_of_200', () async {
    await seed([for (var n = 1; n <= 450; n++) await build(n, photoCount: 0)]);

    final state = await service().run();

    expect(api.methodsCalled, ['syncPush', 'syncPush', 'syncPush']);
    expect([for (final ids in pushedIds()) ids.length], [200, 200, 50]);
    expect(repo.all.where((r) => !r.synced), isEmpty);
    expect(state, isA<Done>().having((s) => s.count, 'count', 450));
  });

  test('waits_for_wifi_when_photos_wifi_only', () async {
    settings = const AppSettings();
    expect(settings.photosOnWifiOnly, isTrue);
    network.kind = NetworkKind.mobile;
    await seed([await build(1)]);

    final state = await service().run();

    expect(state, isA<WaitingForWifi>());
    expect(api.calls, isEmpty);
    expect(repo.byId(_id(1))!.synced, isFalse);

    // With the setting off, mobile data is fine.
    settings = const AppSettings(photosOnWifiOnly: false);
    expect(await service().run(), isA<Done>());
    expect(repo.byId(_id(1))!.synced, isTrue);
  });

  test('expired_session_reports_sign_in_again', () async {
    await seed([await build(1), await build(2)]);
    api.failNext('uploadPhoto', const ServerFailure('session_expired'));

    expect(await service().run(), isA<SignInAgain>());
    expect(api.methodsCalled, ['uploadPhoto']);
    expect(repo.all.where((r) => r.synced), isEmpty);

    api.failNext('syncPush', const ServerFailure('session_expired'));
    expect(await service().run(), isA<SignInAgain>());
    expect(repo.all.where((r) => r.synced), isEmpty);
  });

  test('not_member_stops_with_needs_attention', () async {
    await seed([await build(1), await build(2)]);
    api.failNext('syncPush', const ServerFailure('not_member'));

    final state = await service().run();

    expect(state, isA<NeedsAttention>().having((s) => s.count, 'count', 2));
    expect(repo.all.where((r) => r.synced), isEmpty);
  });

  test('only_active_project_records_are_sent', () async {
    await seed([
      await build(1),
      await build(2, project: _other),
      await build(3, project: null, tag: 'T-00003'),
      await build(4, status: RecordStatus.draft),
    ]);

    await service().run();

    expect(pushedIds(), [
      [_id(1)],
    ]);
    for (final c in api.calls.where((c) => c.$1 == 'uploadPhoto')) {
      expect(c.$2[0], startsWith('projects/${_ar.projectId}/trees/${_id(1)}/'));
    }
    expect(repo.byId(_id(2))!.synced, isFalse);
    expect(repo.byId(_id(3))!.synced, isFalse);
    expect(repo.byId(_id(4))!.synced, isFalse);
  });

  test('only_the_signed_in_collectors_records_are_sent', () async {
    // user-1 signed out with an unsynced tree; user-2 signed in on the
    // same phone and project.
    currentUser = 'user-2';
    await seed([await build(1), await build(2, collector: 'user-2')]);

    final state = await service().run();

    expect(pushedIds(), [
      [_id(2)],
    ]);
    for (final c in api.calls.where((c) => c.$1 == 'uploadPhoto')) {
      expect(c.$2[0], contains(_id(2)));
    }
    expect(repo.byId(_id(1))!.synced, isFalse);
    expect(state, isA<Done>().having((s) => s.count, 'count', 1));
  });

  test('no_signed_in_user_sends_nothing', () async {
    currentUser = null;
    await seed([await build(1)]);

    final state = await service().run();

    expect(api.calls, isEmpty);
    expect(state, isA<SignInAgain>());
  });

  test('user_change_during_photo_uploads_stops_the_run', () async {
    final hooked = _CallHookApi()
      ..onCall = (method) {
        // user-1 signs out and user-2 signs in while the first upload is
        // on its way.
        if (method == 'uploadPhoto') currentUser = 'user-2';
      };
    await seed([await build(1), await build(2)]);

    final state = await service(hooked).run();

    expect(hooked.methodsCalled, ['uploadPhoto']);
    expect(repo.all.where((r) => r.synced), isEmpty);
    expect(state, isA<Idle>());
  });

  test('user_change_during_a_push_stops_before_the_next_batch', () async {
    final hooked = _CallHookApi()
      ..onCall = (method) {
        if (method == 'syncPush') currentUser = 'user-2';
      };
    await seed([for (var n = 1; n <= 250; n++) await build(n, photoCount: 0)]);

    final state = await service(hooked).run();

    expect(hooked.methodsCalled, ['syncPush']);
    // The first batch was accepted under user-1's token: it is synced.
    expect(repo.all.where((r) => r.synced), hasLength(200));
    expect(state, isA<Idle>());
  });

  test('missing_photo_bytes_are_left_out', () async {
    final r = await build(1);
    await seed([
      r.copyWith(photos: {...r.photos, PhotoKind.canopy: 'gone'}),
    ]);

    await service().run();

    final item = (api.calls.last.$2[1]! as List<Map<String, Object?>>).single;
    expect([
      for (final p in item['photos']! as List) (p as Map)['kind'],
    ], unorderedEquals(['fullTree', 'trunk']));
    expect(repo.byId(_id(1))!.synced, isTrue);
  });

  test('record_edited_during_push_stays_queued', () async {
    final gated = _GatedApi();
    await seed([await build(1)]);
    final run = service(gated).run();
    await pumpEventQueue();
    clock.advance(const Duration(minutes: 1));
    await repo.put(
      repo.byId(_id(1))!.copyWith(girthCm: 99),
      status: RecordStatus.saved,
    );
    gated.gate.complete();
    await run;

    final r = repo.byId(_id(1))!;
    expect(r.girthCm, 99);
    expect(r.synced, isFalse);
    // The server still has the version it accepted.
    expect(ledger.accepted(_id(1)), isTrue);
  });

  test('record_deleted_during_its_photo_upload_is_never_pushed', () async {
    final hooked = _AwaitHookApi();
    await seed([await build(1), await build(2, photoCount: 0)]);
    var deleted = false;
    hooked.onCall = (method) async {
      if (method == 'uploadPhoto' && !deleted) {
        deleted = true;
        await repo.delete(_id(1));
      }
    };

    await service(hooked).run();

    expect(hooked.methodsCalled.where((m) => m == 'uploadPhoto'), hasLength(1));
    expect(pushedIdsOf(hooked), [
      [_id(2)],
    ]);
    expect(repo.byId(_id(1)), isNull);
    expect(
      ledger.photoUploaded(_id(1), PhotoKind.fullTree, '${_id(1)}-fullTree'),
      isFalse,
    );
    expect(
      ledger.photoUploaded(_id(1), PhotoKind.trunk, '${_id(1)}-trunk'),
      isFalse,
    );
    expect(ledger.accepted(_id(1)), isFalse);
  });

  test('record_deleted_after_its_photos_is_left_out_of_the_push', () async {
    final hooked = _AwaitHookApi();
    // 2 has no photos; 1 is deleted while 3's photo uploads, after its own.
    await seed([
      await build(1, photoCount: 1),
      await build(2, photoCount: 0),
      await build(3, photoCount: 1),
    ]);
    var uploads = 0;
    hooked.onCall = (method) async {
      if (method == 'uploadPhoto' && ++uploads == 2) {
        // Whichever record's photo went first, delete it now.
        final first = (hooked.calls.first.$2[0]! as String).contains(_id(1))
            ? _id(1)
            : _id(3);
        await repo.delete(first);
      }
    };

    await service(hooked).run();

    final pushed = pushedIdsOf(hooked).expand((ids) => ids).toSet();
    final gone = repo.byId(_id(1)) == null ? _id(1) : _id(3);
    expect(pushed, isNot(contains(gone)));
    expect(pushed, contains(_id(2)));
    expect(ledger.accepted(gone), isFalse);
  });

  test('record_deleted_during_the_push_gets_no_marks', () async {
    final hooked = _AwaitHookApi()..rejectOnPush = {_id(2): 'invalid'};
    await seed([
      await build(1, photoCount: 0),
      await build(2, photoCount: 0),
      await build(3, photoCount: 0),
    ]);
    hooked.onCall = (method) async {
      if (method == 'syncPush') {
        await repo.delete(_id(1));
        await repo.delete(_id(2));
      }
    };

    await service(hooked).run();

    expect(repo.byId(_id(1)), isNull);
    expect(ledger.accepted(_id(1)), isFalse);
    expect(ledger.rejection(_id(2)), isNull);
    expect(ledger.accepted(_id(3)), isTrue);
    expect(repo.byId(_id(3))!.synced, isTrue);
  });

  test('concurrent_trigger_is_dropped', () async {
    final gated = _GatedApi();
    await seed([await build(1)]);
    final container = ProviderContainer(
      overrides: [syncServiceProvider.overrideWithValue(service(gated))],
    );
    addTearDown(container.dispose);
    final notifier = container.read(syncStatusProvider.notifier);

    final first = notifier.run();
    await pumpEventQueue();
    expect(container.read(syncStatusProvider), isA<Running>());

    final second = await notifier.run();
    expect(second, isNull);

    gated.gate.complete();
    expect(await first, isA<Done>());
    expect(gated.methodsCalled.where((m) => m == 'syncPush'), hasLength(1));
    expect(container.read(syncStatusProvider), isA<Done>());
  });

  test('auto_sync_fires_only_for_new_saves', () async {
    final a = await build(1);
    final b = await build(2);
    expect(savedSince(const [], [a]), isTrue);
    expect(savedSince([a, b], [a]), isFalse); // b was synced
    expect(savedSince([a], [a]), isFalse);
    final edited = a.copyWith(
      updatedAt: a.updatedAt.add(const Duration(minutes: 1)),
    );
    expect(savedSince([a], [edited]), isTrue);
  });

  test('renumber_never_overwrites_an_edit_saved_meanwhile', () async {
    final store = _GatedStore(PrefsTreeStore(prefs));
    repo = TreeRepository(store, clock, tags);
    await tags.raiseTo(_ar.projectId, 9);
    await seed([await build(5)]);
    final hooked = _HookedApi()..rejectOnPush = {_id(5): 'duplicate_tag'};

    Future<void>? userSave;
    hooked.onHighWater = () {
      // The user saves an edit; its write is still on its way to disk when
      // the renumber looks at the record.
      final gate = Completer<void>();
      store.gate = gate;
      clock.advance(const Duration(minutes: 1));
      userSave = repo.put(
        repo.byId(_id(5))!.copyWith(girthCm: 99),
        status: RecordStatus.saved,
      );
      Timer(const Duration(milliseconds: 20), () {
        store.gate = null;
        gate.complete();
      });
    };

    await service(hooked).run();
    await userSave;

    for (final r in [
      repo.byId(_id(5))!,
      TreeRepository(PrefsTreeStore(prefs), clock, tags).byId(_id(5))!,
    ]) {
      expect(r.girthCm, 99);
      expect(r.synced, isFalse);
    }
  });
  group('reviews pull', () {
    late ReviewStore reviews;
    final at = DateTime.utc(2026, 12, 14, 9);

    setUp(() => reviews = ReviewStore(prefs, userId: 'user-1'));

    ServerSyncService withReviews([FakeServerApi? with_]) => ServerSyncService(
      api: with_ ?? api,
      repo: repo,
      ledger: ledger,
      tags: tags,
      photos: photos,
      network: network,
      installId: 'install-1',
      project: () => _ar,
      user: () => currentUser,
      settings: () => settings,
      reviews: reviews,
    );

    test('reviews_pulled_even_with_nothing_to_push', () async {
      api.reviews = [ReviewUpdate(treeId: _id(1), state: 'approved', at: at)];

      expect(await withReviews().run(), isA<Done>());

      expect(api.methodsCalled, ['myReviewsSince']);
      expect(reviews.latest(_id(1))!.state, 'approved');
    });

    test('reviews_pulled_after_push', () async {
      await seed([await build(1, photoCount: 0)]);

      expect(
        await withReviews().run(),
        isA<Done>().having((s) => s.count, 'count', 1),
      );
      expect(api.methodsCalled, ['syncPush', 'myReviewsSince']);
    });

    test('failed_pull_keeps_run_state', () async {
      await seed([await build(1, photoCount: 0)]);
      api.failNext('myReviewsSince', const ServerFailure('server'));

      expect(
        await withReviews().run(),
        isA<Done>().having((s) => s.count, 'count', 1),
      );
      expect(reviews.watermark, isNull);

      await seed([await build(2, photoCount: 0)]);
      await ledger.markRejected(
        _id(2),
        'invalid',
        repo.byId(_id(2))!.updatedAt,
      );
      api.failNext('myReviewsSince', const ServerFailure('offline'));
      expect(await withReviews().run(), isA<NeedsAttention>());
    });

    test('no_pull_or_merge_after_the_user_changed', () async {
      final hooked = _CallHookApi()
        ..reviews = [ReviewUpdate(treeId: _id(1), state: 'approved', at: at)]
        ..onCall = (method) {
          if (method == 'myReviewsSince') currentUser = 'user-2';
        };

      await withReviews(hooked).run();

      // Fetched under user-1, but user-2 is signed in now: not merged
      // into user-1's store.
      expect(hooked.methodsCalled, ['myReviewsSince']);
      expect(reviews.latest(_id(1)), isNull);
      expect(reviews.watermark, isNull);

      hooked.calls.clear();
      hooked.onCall = (method) {
        if (method == 'syncPush') currentUser = 'user-3';
      };
      currentUser = 'user-1';
      await seed([await build(1, photoCount: 0)]);
      await withReviews(hooked).run();
      expect(hooked.methodsCalled, ['syncPush']);
    });

    test('no_pull_when_offline_or_signed_out', () async {
      await seed([await build(1, photoCount: 0)]);

      api.failNext('syncPush', const ServerFailure('offline'));
      expect(await withReviews().run(), isA<Offline>());
      api.failNext('syncPush', const ServerFailure('session_expired'));
      expect(await withReviews().run(), isA<SignInAgain>());

      expect(api.methodsCalled, ['syncPush', 'syncPush']);
    });
  });
}
