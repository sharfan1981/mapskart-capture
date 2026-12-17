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
}
