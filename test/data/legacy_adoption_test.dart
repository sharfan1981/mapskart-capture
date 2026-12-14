import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/trees/data/legacy_adoption.dart';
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
const _p2 = Membership(
  projectId: '22222222-2222-4222-8222-222222222222',
  projectName: 'Putrajaya Park',
  role: 'user',
  tagPrefix: 'PJ-',
  collectorCode: 'AR',
);
final _uuidV4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);
const _existingUuid = 'c0ffee00-1234-4abc-8def-0123456789ab';

List<TreeRecord> _legacy() => [
  completeTree(id: '1734000000001-7', tag: 'T-00002'),
  completeTree(id: '1734000000000-42', tag: 'T-00001'),
];

TreeRecord _owned() => TreeRecord.fromJson({
  ...completeTree(id: _existingUuid, tag: 'T-00009').toJson(),
  'projectId': _p2.projectId,
  'collectorId': 'someone-else',
});

/// Hands out 1, 2, 3, ...
int Function() _counter([int from = 1]) {
  var n = from - 1;
  return () => ++n;
}

int Function() _ids() => _counter();

void main() {
  test('legacy_records_adopted_at_first_sign_in', () {
    final input = [..._legacy(), _owned()];
    final ids = _ids();
    final out = adoptLegacy(
      input,
      project: _ar,
      collectorId: 'user-1',
      nextNumber: _counter(),
      newId: () => '00000000-0000-4000-8000-00000000000${ids()}',
    );

    expect(out, hasLength(3));
    final byOldTag = {for (final (i, r) in input.indexed) r.tag: out[i]};
    final first = byOldTag['T-00001']!;
    final second = byOldTag['T-00002']!;
    for (final r in [first, second]) {
      expect(r.id, matches(_uuidV4));
      expect(r.projectId, _ar.projectId);
      expect(r.collectorId, 'user-1');
    }
    expect(first.id, isNot(second.id));
    // Numbered in the old order, not list order.
    expect(first.tag, 'T-AR-00001');
    expect(second.tag, 'T-AR-00002');
    expect(first.photos, input[1].photos);
    expect(second.photos, input[0].photos);
    expect(first.photos[PhotoKind.trunk], '1734000000000-42-trunk');
    // Field data untouched.
    expect(first.girthCm, 81);
    expect(first.species?.scientificName, 'Pterocarpus indicus');
    expect(first.createdAt, input[1].createdAt);

    // Records that already have a project are untouched.
    expect(identical(out[2], input[2]), isTrue);
  });

  test('adoption keeps uuid ids and typed tags', () {
    final input = [
      TreeRecord.fromJson({
        ...emptyTree(id: _existingUuid, tag: 'OAK-7').toJson(),
      }),
      emptyTree(id: '1734000000000-1', tag: 'T-00003'),
    ];
    final out = adoptLegacy(
      input,
      project: _ar,
      collectorId: 'user-1',
      nextNumber: _counter(5),
      newId: () => '00000000-0000-4000-8000-000000000001',
    );
    expect(out[0].id, _existingUuid);
    expect(out[0].tag, 'OAK-7');
    expect(out[0].projectId, _ar.projectId);
    expect(out[1].id, '00000000-0000-4000-8000-000000000001');
    expect(out[1].tag, 'T-AR-00005');
  });

  group('through the session', () {
    late SharedPreferences prefs;
    late FakeServerApi api;
    late MemoryPhotoStorage photos;
    late ProviderContainer c;

    Future<void> start(List<TreeRecord> records) async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      await PrefsTreeStore(prefs).writeAll(records);
      api = FakeServerApi();
      photos = MemoryPhotoStorage();
      c = ProviderContainer.test(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(FixedClock()),
          photoStorageProvider.overrideWithValue(photos),
          serverConfigProvider.overrideWithValue(
            const ServerConfig(url: 'https://x.supabase.co', anonKey: 'k'),
          ),
          serverApiProvider.overrideWithValue(api),
        ],
      );
    }

    test('single membership: adopted at sign-in, after the server '
        'high-water', () async {
      await start(_legacy());
      api
        ..tagHighWater = {_ar.projectId: 41}
        ..projects = const [_ar];
      await c
          .read(sessionProvider.notifier)
          .signIn('AR123', 'pw', keepSignedIn: true);

      final all = c.read(treeRepositoryProvider).all;
      expect(all, hasLength(2));
      expect(all.map((r) => r.tag).toSet(), {'T-AR-00042', 'T-AR-00043'});
      for (final r in all) {
        expect(r.id, matches(_uuidV4));
        expect(r.projectId, _ar.projectId);
        expect(r.collectorId, 'user-1');
      }
      expect(c.read(tagCounterProvider).highWater(_ar.projectId), 43);
      expect(api.methodsCalled, contains('myTagHighWater'));
      // Persisted, not only in memory.
      final stored = PrefsTreeStore(prefs).readAll();
      expect(stored.every((r) => r.projectId == _ar.projectId), isTrue);
    });

    test('several memberships: adopted when a project is chosen', () async {
      await start(_legacy());
      api.projects = const [_ar, _p2];
      final n = c.read(sessionProvider.notifier);
      await n.signIn('AR123', 'pw', keepSignedIn: true);
      expect(
        c.read(treeRepositoryProvider).all.every((r) => r.projectId == null),
        isTrue,
      );
      expect(api.methodsCalled, isNot(contains('myTagHighWater')));

      await n.chooseProject(_p2.projectId);
      final all = c.read(treeRepositoryProvider).all;
      expect(all.map((r) => r.tag).toSet(), {'PJ-AR-00001', 'PJ-AR-00002'});
      expect(all.every((r) => r.projectId == _p2.projectId), isTrue);
      expect(api.calls.last.$1, 'myTagHighWater');
      expect(api.calls.last.$2, [_p2.projectId]);

      // A second choice has nothing left to adopt.
      await n.chooseProject(_ar.projectId);
      expect(
        c
            .read(treeRepositoryProvider)
            .all
            .every((r) => r.projectId == _p2.projectId),
        isTrue,
      );
    });

    test('high-water failure keeps the local value', () async {
      await start(const []);
      await prefs.setInt('tag.high.${_ar.projectId}', 7);
      api
        ..projects = const [_ar]
        ..failNext('myTagHighWater', const ServerFailure('offline'));
      await c
          .read(sessionProvider.notifier)
          .signIn('AR123', 'pw', keepSignedIn: true);
      expect(c.read(sessionProvider)?.activeProjectId, _ar.projectId);
      expect(c.read(tagCounterProvider).highWater(_ar.projectId), 7);
    });

    test('legacy_photo_keys_still_load', () async {
      await start(_legacy());
      final bytes = <String, Uint8List>{};
      for (final r in _legacy()) {
        for (final key in r.photos.values) {
          bytes[key] = Uint8List.fromList(key.codeUnits);
          await photos.save(bytes[key]!, key);
        }
      }
      api.projects = const [_ar];
      await c
          .read(sessionProvider.notifier)
          .signIn('AR123', 'pw', keepSignedIn: true);

      final adopted = c.read(treeRepositoryProvider).all;
      for (final r in adopted) {
        expect(r.id, matches(_uuidV4));
      }
      for (final r in adopted) {
        expect(r.photos, hasLength(3));
        for (final key in r.photos.values) {
          final loaded = await c.read(photoBytesProvider(key).future);
          expect(loaded, bytes[key], reason: key);
        }
      }
    });
  });
}
