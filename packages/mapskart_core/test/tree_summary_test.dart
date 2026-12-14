import 'dart:math' as math;

import 'package:mapskart_core/mapskart_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  test('summary_uses_shared_maths', () {
    final r = completeTree().copyWith(
      girthCm: 223,
      health: Health.fair,
      defects: {Defect.touchesWires},
    );
    final s = TreeSummary.of(r, requiredGpsMeters: 5);
    expect(s.dbhCm, closeTo(223 / math.pi, 0.01));
    expect(s.heightM, r.heightM);
    expect(s.canopyNsM, 11);
    expect(s.canopyEwM, 10.5);
    expect(s.risk, riskFor(r.health, r.defects));
  });

  test('summary_uses_photo_dbh_when_method_is_photo', () {
    // 1 m reference, 160 px tall on a 400x800 trunk photo; the trunk line
    // is 120 px wide, so 0.75 m (75 cm).
    const measure = PhotoMeasure(
      photo: PhotoKind.trunk,
      scale: PhotoScale(
        a: ImagePoint(0.5, 0.55),
        b: ImagePoint(0.5, 0.75),
        meters: 1,
        imageWidth: 400,
        imageHeight: 800,
      ),
      a: ImagePoint(0.35, 0.5),
      b: ImagePoint(0.65, 0.5),
    );
    final r = completeTree().copyWith(
      dbhMethod: DbhMethod.photo,
      photoMeasures: {PhotoTarget.dbh: measure},
    );
    final dbh = TreeSummary.of(r, requiredGpsMeters: 5).dbhCm;
    expect(dbh, isNotNull);
    expect(dbh, r.dbhCm);
    expect(dbh, closeTo(75, 0.01));
    // Not the girth-derived value (81 cm girth -> ~25.8 cm).
    expect(dbh, isNot(closeTo(r.girthCm! / math.pi, 0.01)));
  });

  test('summary_qc_rows_cover_every_check', () {
    final s = TreeSummary.of(emptyTree(), requiredGpsMeters: 5);
    final rows = {for (final q in s.qc) q.check: q};
    expect(
      rows.keys,
      containsAll(<String>[
        'photos',
        'gps',
        'measure.height',
        'measure.canopy',
        'measure.dbh',
        'species',
        'condition',
      ]),
    );
    expect(rows['photos']!.severity, QcSeverity.fail);
    expect(rows['photos']!.detail, 'fullTree,trunk,canopy');
    expect(rows['gps']!.detail, 'missing');
    expect(rows['measure.height']!.detail, 'missing');
    expect(rows['species']!.detail, 'missing');
  });

  test('summary_qc_includes_proportion_when_present', () {
    final r = completeTree().copyWith(girthCm: 600, dimensionsConfirmed: true);
    final rows = TreeSummary.of(r, requiredGpsMeters: 5).qc;
    final p = rows.singleWhere((q) => q.check == 'proportion');
    expect(p.severity, QcSeverity.pass);
    expect(p.detail, 'confirmed');
  });

  test('summary_toJson_shape', () {
    final r = completeTree();
    final json = TreeSummary.of(r, requiredGpsMeters: 5).toJson();
    expect(json.keys, [
      'heightM',
      'dbhCm',
      'canopyNsM',
      'canopyEwM',
      'risk',
      'qc',
    ]);
    expect(json['risk'], r.risk.name);
    final qc = json['qc']! as List<Object?>;
    final first = qc.first! as Map<String, Object?>;
    expect(first.keys, ['check', 'severity', 'detail']);
    expect(first['severity'], isA<String>());
  });
}
