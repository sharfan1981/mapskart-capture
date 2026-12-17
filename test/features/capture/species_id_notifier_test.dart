import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/species_id_notifier.dart';
import 'package:mapskart_capture/features/capture/services/camera_service.dart';
import 'package:mapskart_capture/features/capture/services/species_identifier.dart';
import 'package:mapskart_capture/features/trees/data/photo_storage_memory.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fixtures.dart';

final String _session = jsonEncode({
  'userId': 'local',
  'displayName': 'a',
  'staffId': 'a',
  'memberships': [
    {
      'projectId': '00000000-0000-4000-8000-000000000001',
      'projectName': 'POC Nilai',
      'role': 'user',
      'tagPrefix': 'T-',
      'collectorCode': 'XX',
    },
  ],
  'activeProjectId': '00000000-0000-4000-8000-000000000001',
  'mustChangePassword': false,
});

class _Camera implements CameraService {
  @override
  Future<Result<Uint8List?, CameraFailure>> takePhoto() async =>
      Ok(Uint8List.fromList([1, 2, 3]));
}

class _Identifier implements SpeciesIdentifier {
  _Identifier(this.result);
  Result<List<SpeciesSuggestion>, IdentifyFailure> result;
  @override
  Future<Result<List<SpeciesSuggestion>, IdentifyFailure>> identifyLeaf(
    Uint8List jpeg,
  ) async => result;
}

/// Stores photos in memory, or fails every save while [failing].
class _Storage extends MemoryPhotoStorage {
  bool failing = false;
  @override
  Future<Result<String, PersistFailure>> save(
    Uint8List bytes,
    String key,
  ) async => failing
      ? const Err(PersistFailure('disk_full'))
      : await super.save(bytes, key);
}

class _CountingIdentifier extends _Identifier {
  _CountingIdentifier() : super(const Ok(_two));
  int calls = 0;
  @override
  Future<Result<List<SpeciesSuggestion>, IdentifyFailure>> identifyLeaf(
    Uint8List jpeg,
  ) async {
    calls++;
    return await super.identifyLeaf(jpeg);
  }
}

const _two = [
  SpeciesSuggestion(scientificName: 'Pterocarpus indicus', score: 0.62),
  SpeciesSuggestion(
    scientificName: 'Samanea saman',
    localName: 'Rain tree',
    score: 0.2,
  ),
];

void main() {
  late ProviderContainer container;
  late FixedClock clock;
  late _Identifier identifier;
  late _Storage storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'session.v2': _session});
    final prefs = await SharedPreferences.getInstance();
    clock = FixedClock();
    identifier = _CountingIdentifier();
    storage = _Storage();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(clock),
        cameraServiceProvider.overrideWithValue(_Camera()),
        photoStorageProvider.overrideWithValue(storage),
        speciesIdentifierProvider.overrideWith((ref) => identifier),
      ],
    );
    addTearDown(container.dispose);
    container.read(captureProvider.notifier).startNew();
  });

  TreeRecord record() => container.read(captureProvider)!;

  test('retaken_photo_gets_new_key', () async {
    final notifier = container.read(captureProvider.notifier);
    await notifier.takePhoto(PhotoKind.trunk);
    final first = record().photos[PhotoKind.trunk];
    clock.advance(const Duration(seconds: 5));
    await notifier.takePhoto(PhotoKind.trunk);
    final second = record().photos[PhotoKind.trunk];

    expect(first, '${record().id}-trunk-${fixedNow.millisecondsSinceEpoch}');
    expect(second, isNot(first));
  });

  test('identify_stores_leaf_photo_and_check', () async {
    container.listen(speciesIdProvider, (_, _) {});
    await container.read(speciesIdProvider.notifier).identify();

    final r = record();
    final key = r.photos[PhotoKind.leaf];
    expect(key, '${r.id}-leaf-${fixedNow.millisecondsSinceEpoch}');
    expect(container.read(speciesIdProvider).leafPhotoKey, key);
    expect(r.plantNetCheck!.organs, ['leaf']);
    expect(r.plantNetCheck!.matches.map((m) => m.scientificName), [
      'Pterocarpus indicus',
      'Samanea saman',
    ]);
    expect(r.plantNetCheck!.at, fixedNow.toUtc());
  });

  test('identify_no_match_stores_empty_check', () async {
    identifier.result = const Ok([]);
    container.listen(speciesIdProvider, (_, _) {});
    await container.read(speciesIdProvider.notifier).identify();

    expect(record().plantNetCheck, isNotNull);
    expect(record().plantNetCheck!.matches, isEmpty);
  });

  test('identify_error_stores_photo_only', () async {
    identifier.result = const Err(IdentifyFailure('offline'));
    container.listen(speciesIdProvider, (_, _) {});
    await container.read(speciesIdProvider.notifier).identify();

    expect(record().photos[PhotoKind.leaf], isNotNull);
    expect(record().plantNetCheck, isNull);
  });

  test('retake_then_error_clears_the_old_check', () async {
    container.listen(speciesIdProvider, (_, _) {});
    final notifier = container.read(speciesIdProvider.notifier);
    await notifier.identify();
    expect(record().plantNetCheck, isNotNull);
    clock.advance(const Duration(seconds: 5));
    identifier.result = const Err(IdentifyFailure('offline'));
    await notifier.identify();

    // The check described the old photo; the new photo has none.
    expect(record().plantNetCheck, isNull);
    expect(
      record().photos[PhotoKind.leaf],
      endsWith('${clock.now().millisecondsSinceEpoch}'),
    );
  });

  test('failed_photo_save_keeps_record_and_skips_identifier', () async {
    container.listen(speciesIdProvider, (_, _) {});
    final notifier = container.read(speciesIdProvider.notifier);
    await notifier.identify();
    final before = record();
    clock.advance(const Duration(seconds: 5));
    storage.failing = true;
    await notifier.identify();

    expect(record().photos[PhotoKind.leaf], before.photos[PhotoKind.leaf]);
    expect(record().plantNetCheck, same(before.plantNetCheck));
    expect((identifier as _CountingIdentifier).calls, 1);
    expect(container.read(speciesIdProvider).errorCode, 'save');
    expect(container.read(speciesIdProvider).busy, isFalse);
  });
}
