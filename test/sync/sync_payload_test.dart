import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/features/sync/sync_payload.dart';
import 'package:mapskart_core/mapskart_core.dart';

import '../fixtures.dart';

void main() {
  const installId = 'a0b1c2d3-0000-4000-8000-000000000001';

  test('timestamps_are_utc_with_z', () {
    final created = DateTime(2026, 12, 13, 10, 42, 7, 123);
    final updated = DateTime(2026, 12, 13, 11, 5);
    final r = TreeRecord.fromJson({
      ...completeTree().toJson(),
      'createdAt': created.toIso8601String(),
      'updatedAt': updated.toIso8601String(),
    });
    expect(r.createdAt.isUtc, isFalse);

    final item = syncItem(
      r,
      requiredGpsMeters: 5,
      photos: const [],
      installId: installId,
    );
    final record = item['record']! as Map<String, Object?>;
    final c = record['createdAt']! as String;
    final u = record['updatedAt']! as String;
    expect(c, endsWith('Z'));
    expect(u, endsWith('Z'));
    expect(DateTime.parse(c).isAtSameMomentAs(created), isTrue);
    expect(DateTime.parse(u).isAtSameMomentAs(updated), isTrue);
    // The rest of the record is TreeRecord.toJson() as is.
    expect(record['id'], r.id);
    expect(record['tag'], r.tag);
    expect(record['girthCm'], 81);
  });

  test('summary_and_device_are_included', () {
    final r = completeTree();
    final photos = [
      {
        'kind': 'trunk',
        'path': 'projects/p/trees/a/trunk.jpg',
        'width': null,
        'height': null,
      },
    ];
    final item = syncItem(
      r,
      requiredGpsMeters: 5,
      photos: photos,
      installId: installId,
    );
    expect(item['summary'], TreeSummary.of(r, requiredGpsMeters: 5).toJson());
    expect(item['photos'], photos);
    final device = item['device']! as Map<String, Object?>;
    expect(device['name'], installId);
    expect(device.containsKey('appVersion'), isFalse);

    final versioned = syncItem(
      r,
      requiredGpsMeters: 5,
      photos: const [],
      installId: installId,
      appVersion: '1.2.0',
    );
    expect((versioned['device']! as Map)['appVersion'], '1.2.0');
  });

  test('photo_path_is_lower_case', () {
    expect(
      photoPath(
        'AAAAAAAA-1111-4111-8111-111111111111',
        'BBBBBBBB-2222-4222-8222-22222222222C',
        PhotoKind.trunk,
      ),
      'projects/aaaaaaaa-1111-4111-8111-111111111111/trees/'
      'bbbbbbbb-2222-4222-8222-22222222222c/trunk.jpg',
    );
    // The kind keeps the server's spelling (storage allows `fullTree.jpg`).
    expect(
      photoPath('p', 'T', PhotoKind.fullTree),
      'projects/p/trees/t/fullTree.jpg',
    );
  });
}
