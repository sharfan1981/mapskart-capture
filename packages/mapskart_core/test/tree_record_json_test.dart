import 'package:mapskart_core/mapskart_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  test('record_json_round_trips_project_and_collector', () {
    final r = TreeRecord(
      id: 'a',
      tag: 'T-AR-00012',
      createdAt: fixedNow,
      updatedAt: fixedNow,
      projectId: 'p1',
      collectorId: 'u1',
    );
    final json = r.toJson();
    expect(json['projectId'], 'p1');
    expect(json['collectorId'], 'u1');
    final back = TreeRecord.fromJson(json);
    expect(back.projectId, 'p1');
    expect(back.collectorId, 'u1');
  });

  test('old_json_without_ids_reads_as_null', () {
    final json = emptyTree().toJson()
      ..remove('projectId')
      ..remove('collectorId');
    final back = TreeRecord.fromJson(json);
    expect(back.projectId, isNull);
    expect(back.collectorId, isNull);
  });

  test('copyWith keeps project and collector', () {
    final r = TreeRecord(
      id: 'a',
      tag: 't',
      createdAt: fixedNow,
      updatedAt: fixedNow,
      projectId: 'p1',
      collectorId: 'u1',
    ).copyWith(girthCm: 50);
    expect(r.projectId, 'p1');
    expect(r.collectorId, 'u1');
  });

  test('plant_net_check_round_trips', () {
    final r = emptyTree().copyWith(
      photos: {PhotoKind.leaf: 'k'},
      plantNetCheck: PlantNetCheck(
        organs: const ['leaf'],
        matches: const [
          SpeciesSuggestion(
            scientificName: 'Samanea saman',
            localName: 'Rain tree',
            score: 0.8,
          ),
          SpeciesSuggestion(scientificName: 'Albizia lebbeck', score: 0.1),
        ],
        at: DateTime.utc(2026, 12, 17, 3, 4, 5),
      ),
    );
    final json = r.toJson();
    final check = json['plantNetCheck']! as Map<String, Object?>;
    expect(check['at'], endsWith('Z'));
    expect((check['matches']! as List).first, {
      'sci': 'Samanea saman',
      'local': 'Rain tree',
      'score': 0.8,
    });

    final back = TreeRecord.fromJson(json).plantNetCheck!;
    expect(TreeRecord.fromJson(json).photos, {PhotoKind.leaf: 'k'});
    expect(back.organs, ['leaf']);
    expect(back.at, DateTime.utc(2026, 12, 17, 3, 4, 5));
    expect(back.matches, hasLength(2));
    expect(back.matches.first.scientificName, 'Samanea saman');
    expect(back.matches.first.localName, 'Rain tree');
    expect(back.matches.last.localName, isNull);
    expect(back.matches.last.score, 0.1);
  });

  test('old_json_without_check_loads', () {
    final json = emptyTree().toJson()..remove('plantNetCheck');
    expect(TreeRecord.fromJson(json).plantNetCheck, isNull);
  });

  test('unknown_photo_kind_is_skipped', () {
    final json = emptyTree().toJson()
      ..['photos'] = {'bark': 'x', 'fullTree': 'y'};
    expect(TreeRecord.fromJson(json).photos, {PhotoKind.fullTree: 'y'});
  });
}
