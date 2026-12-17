import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/features/sync/sync_ledger.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('ledger_round_trips_through_prefs', () async {
    final at = DateTime(2026, 12, 13, 10, 42, 7, 123);
    final ledger = SyncLedger(prefs);
    expect(ledger.photoUploaded('t1', PhotoKind.trunk, 'k1'), isFalse);
    expect(ledger.rejection('t1'), isNull);
    expect(ledger.rejectedAt('t1'), isNull);

    await ledger.markPhotoUploaded('t1', PhotoKind.trunk, 'k1');
    await ledger.markRejected('t2', 'invalid', at);
    expect(prefs.getString('sync.ledger.v1'), isNotNull);

    final reloaded = SyncLedger(prefs);
    expect(reloaded.photoUploaded('t1', PhotoKind.trunk, 'k1'), isTrue);
    // A retaken photo (new key) or another kind is not uploaded yet.
    expect(reloaded.photoUploaded('t1', PhotoKind.trunk, 'k2'), isFalse);
    expect(reloaded.photoUploaded('t1', PhotoKind.canopy, 'k1'), isFalse);
    expect(reloaded.rejection('t2'), 'invalid');
    expect(reloaded.rejectedAt('t2')!.isAtSameMomentAs(at), isTrue);
  });

  test('clear_removes_photos_and_rejection', () async {
    final ledger = SyncLedger(prefs);
    await ledger.markPhotoUploaded('t1', PhotoKind.trunk, 'k1');
    await ledger.markRejected('t1', 'duplicate_tag', DateTime(2026));
    await ledger.markPhotoUploaded('t2', PhotoKind.trunk, 'k9');

    await ledger.clear('t1');
    final reloaded = SyncLedger(prefs);
    expect(reloaded.photoUploaded('t1', PhotoKind.trunk, 'k1'), isFalse);
    expect(reloaded.rejection('t1'), isNull);
    expect(reloaded.rejectedAt('t1'), isNull);
    expect(reloaded.photoUploaded('t2', PhotoKind.trunk, 'k9'), isTrue);
  });

  test('accepted_mark_survives_clear_rejection', () async {
    final ledger = SyncLedger(prefs);
    expect(ledger.accepted('t1'), isFalse);
    await ledger.markPhotoUploaded('t1', PhotoKind.trunk, 'k1');
    await ledger.markRejected('t1', 'invalid', DateTime(2026));
    await ledger.markAccepted('t1');
    await ledger.clearRejection('t1');

    final reloaded = SyncLedger(prefs);
    expect(reloaded.accepted('t1'), isTrue);
    expect(reloaded.rejection('t1'), isNull);
    expect(reloaded.photoUploaded('t1', PhotoKind.trunk, 'k1'), isTrue);
    expect(reloaded.accepted('t2'), isFalse);

    await reloaded.clear('t1');
    expect(SyncLedger(prefs).accepted('t1'), isFalse);
  });

  test('corrupt_ledger_reads_as_empty', () async {
    SharedPreferences.setMockInitialValues({'sync.ledger.v1': '{not json'});
    final p = await SharedPreferences.getInstance();
    final ledger = SyncLedger(p);
    expect(ledger.rejection('t1'), isNull);
    await ledger.markRejected('t1', 'invalid', DateTime(2026));
    expect(SyncLedger(p).rejection('t1'), 'invalid');
  });
}
