import 'dart:math' as math;

import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';

/// Pure, total measurement maths. Every function returns null instead of
/// throwing when its inputs can't give a meaningful answer.

/// Clinometer (tangent) method: height = d × (tan θtop − tan θbase).
/// Angles are degrees above the horizon (the base is usually negative).
double? heightFromAngles({
  required double? distanceMeters,
  required double? angleTopDegrees,
  required double? angleBaseDegrees,
}) {
  if (distanceMeters == null ||
      angleTopDegrees == null ||
      angleBaseDegrees == null) {
    return null;
  }
  if (distanceMeters <= 0 ||
      angleTopDegrees.abs() >= 89 ||
      angleBaseDegrees.abs() >= 89) {
    return null;
  }
  final h =
      distanceMeters *
      (math.tan(_rad(angleTopDegrees)) - math.tan(_rad(angleBaseDegrees)));
  return h > 0 ? h : null;
}

/// Height in metres from whatever method the reading uses.
double? heightMeters(HeightReading reading) => switch (reading.method) {
  HeightMethod.clinometer => heightFromAngles(
    distanceMeters: reading.distanceMeters,
    angleTopDegrees: reading.angleTopDegrees,
    angleBaseDegrees: reading.angleBaseDegrees,
  ),
  HeightMethod.laser || HeightMethod.manual =>
    (reading.manualMeters ?? 0) > 0 ? reading.manualMeters : null,
};

/// Diameter at breast height from girth (circumference), both in cm.
double? dbhCmFromGirth(double? girthCm) =>
    girthCm == null || girthCm <= 0 ? null : girthCm / math.pi;

/// Mean crown spread from the two axes, or null if either is missing.
double? canopyMeanMeters(double? northSouth, double? eastWest) =>
    northSouth == null || eastWest == null || northSouth <= 0 || eastWest <= 0
    ? null
    : (northSouth + eastWest) / 2;

/// Camera elevation above the horizon, in degrees, from an accelerometer
/// sample (device axes, m/s²). The phone is upright in portrait, back camera
/// facing the target.
double cameraElevationDegrees(double y, double z) => _deg(math.atan2(-z, y));

/// How far the device's long axis is from vertical, in degrees, from an
/// accelerometer sample. Used with the phone held flat against the trunk.
double tiltFromVerticalDegrees(double x, double y, double z) =>
    _deg(math.atan2(math.sqrt(x * x + z * z), y.abs()));

/// Risk from health and defects, using the scoring in the design.
RiskLevel riskFor(Health? health, Set<Defect> defects) {
  var score = defects.fold<int>(0, (s, d) => s + d.weight);
  if (health == Health.fair) score += 1;
  if (health == Health.poor) score += 2;
  return score >= 4
      ? RiskLevel.high
      : score >= 2
      ? RiskLevel.moderate
      : RiskLevel.low;
}

/// Whether to suggest fitting a Pulse Tree Tilt sensor.
bool suggestsTiltSensor(Health? health, Set<Defect> defects) =>
    defects.any((d) => d.isStructural) ||
    riskFor(health, defects) == RiskLevel.high;

/// Convenience accessors on a record; always derived, never stored.
extension TreeMeasurements on TreeRecord {
  double? get heightM => heightMeters(height);
  double? get dbhCm => dbhCmFromGirth(girthCm);
  double? get canopyM =>
      canopyMeanMeters(canopyNorthSouthMeters, canopyEastWestMeters);
  RiskLevel get risk => riskFor(health, defects);
}

double _rad(double deg) => deg * math.pi / 180;
double _deg(double rad) => rad * 180 / math.pi;
