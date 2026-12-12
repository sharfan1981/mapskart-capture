import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/features/trees/domain/qc.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';

import '../fixtures.dart';

void main() {
  List<QcCheck> qc(TreeRecord r) => runQc(r, requiredGpsMeters: 5);

  test('a complete record passes every check', () {
    final checks = qc(completeTree());
    expect(checks.hasFailures, isFalse);
    expect(checks.every((c) => c.severity == QcSeverity.pass), isTrue);
  });

  test('an empty draft fails, failures listed first', () {
    final checks = qc(emptyTree());
    expect(checks.hasFailures, isTrue);
    expect(checks.first.severity, QcSeverity.fail);
    final photos = checks.whereType<PhotosCheck>().single;
    expect(photos.missing, [
      PhotoKind.fullTree,
      PhotoKind.trunk,
      PhotoKind.canopy,
    ]);
  });

  test('typed GPS is a warning; coarse GPS fails', () {
    final typed = completeTree().copyWith(
      gps: const GpsFix(
        latitude: 2.8,
        longitude: 101.7,
        source: GpsSource.typed,
      ),
    );
    expect(qc(typed).whereType<GpsCheck>().single.severity, QcSeverity.warn);
    expect(qc(typed).hasFailures, isFalse);

    final coarse = completeTree().copyWith(
      gps: const GpsFix(
        latitude: 2.8,
        longitude: 101.7,
        accuracyMeters: 12,
        source: GpsSource.device,
      ),
    );
    expect(qc(coarse).whereType<GpsCheck>().single.state, GpsState.tooCoarse);
    expect(qc(coarse).hasFailures, isTrue);
  });

  test('DBH high for height fails until the collector confirms', () {
    // Girth 223 cm ≈ DBH 71 cm on a 9.8 m tree (T-00127 in the design).
    final odd = completeTree().copyWith(
      girthCm: 223,
      height: const HeightReading(
        method: HeightMethod.manual,
        manualMeters: 9.8,
      ),
    );
    expect(
      qc(odd).whereType<ProportionCheck>().single.severity,
      QcSeverity.fail,
    );
    final confirmed = odd.copyWith(dimensionsConfirmed: true);
    expect(qc(confirmed).hasFailures, isFalse);
  });

  test('out-of-range values fail', () {
    final tall = completeTree().copyWith(
      height: const HeightReading(
        method: HeightMethod.manual,
        manualMeters: 120,
      ),
    );
    final check = qc(tall)
        .whereType<MeasureCheck>()
        .firstWhere((c) => c.kind == MeasureKind.height);
    expect(check.state, MeasureState.outOfRange);
  });

  test('unconfirmed species warns but does not fail', () {
    final r = completeTree().copyWith(
      species: const SpeciesChoice(
        scientificName: 'Pterocarpus indicus',
        source: SpeciesSource.plantNet,
        score: 0.62,
      ),
    );
    expect(qc(r).whereType<SpeciesCheck>().single.severity, QcSeverity.warn);
    expect(qc(r).hasFailures, isFalse);
  });
}
