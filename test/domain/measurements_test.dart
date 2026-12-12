import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/features/trees/domain/measurements.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';

void main() {
  group('heightFromAngles', () {
    test('tangent method: 15 m, +38°, −6°', () {
      final h = heightFromAngles(
        distanceMeters: 15,
        angleTopDegrees: 38,
        angleBaseDegrees: -6,
      );
      final expected =
          15 * (math.tan(38 * math.pi / 180) - math.tan(-6 * math.pi / 180));
      expect(h, closeTo(expected, 1e-9));
      expect(h, closeTo(13.29, 0.01));
    });

    test('is total: returns null for missing or impossible inputs', () {
      expect(
        heightFromAngles(
          distanceMeters: null,
          angleTopDegrees: 30,
          angleBaseDegrees: -5,
        ),
        isNull,
      );
      expect(
        heightFromAngles(
          distanceMeters: 0,
          angleTopDegrees: 30,
          angleBaseDegrees: -5,
        ),
        isNull,
      );
      expect(
        heightFromAngles(
          distanceMeters: 10,
          angleTopDegrees: 90,
          angleBaseDegrees: -5,
        ),
        isNull,
      );
      // Top below base gives no positive height.
      expect(
        heightFromAngles(
          distanceMeters: 10,
          angleTopDegrees: -10,
          angleBaseDegrees: 5,
        ),
        isNull,
      );
    });
  });

  test('heightMeters uses the manual value for laser and manual', () {
    const r = HeightReading(method: HeightMethod.laser, manualMeters: 12.4);
    expect(heightMeters(r), 12.4);
    expect(heightMeters(r.copyWith(manualMeters: null)), isNull);
  });

  test('dbhCmFromGirth divides girth by π', () {
    expect(dbhCmFromGirth(81), closeTo(25.78, 0.01));
    expect(dbhCmFromGirth(0), isNull);
    expect(dbhCmFromGirth(null), isNull);
  });

  test('canopyMeanMeters needs both axes', () {
    expect(canopyMeanMeters(11, 10.5), 10.75);
    expect(canopyMeanMeters(11, null), isNull);
  });

  test('cameraElevationDegrees from gravity', () {
    expect(cameraElevationDegrees(9.81, 0), closeTo(0, 1e-9)); // upright
    expect(cameraElevationDegrees(0, 9.81), closeTo(-90, 1e-9)); // flat
    const g = 9.81;
    final up30 = cameraElevationDegrees(
      g * math.cos(math.pi / 6),
      -g * math.sin(math.pi / 6),
    );
    expect(up30, closeTo(30, 1e-9));
  });

  test('tiltFromVerticalDegrees', () {
    expect(tiltFromVerticalDegrees(0, 9.81, 0), closeTo(0, 1e-9));
    expect(tiltFromVerticalDegrees(9.81, 0, 0), closeTo(90, 1e-9));
  });

  group('riskFor (design scoring)', () {
    test('good health, wires only → low', () {
      expect(riskFor(Health.good, {Defect.touchesWires}), RiskLevel.low);
    });
    test('fair + dead branches → moderate', () {
      expect(riskFor(Health.fair, {Defect.deadBranches}), RiskLevel.moderate);
    });
    test('poor + cavity → high', () {
      expect(riskFor(Health.poor, {Defect.cavity}), RiskLevel.high);
    });
    test('structural defects suggest a tilt sensor', () {
      expect(suggestsTiltSensor(Health.good, {Defect.lean}), isTrue);
      expect(suggestsTiltSensor(Health.good, {Defect.fungi}), isFalse);
    });
  });
}
