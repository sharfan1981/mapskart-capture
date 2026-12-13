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
double? heightMeters(HeightReading reading, {PhotoMeasure? photo}) =>
    switch (reading.method) {
      HeightMethod.clinometer => heightFromAngles(
        distanceMeters: reading.distanceMeters,
        angleTopDegrees: reading.angleTopDegrees,
        angleBaseDegrees: reading.angleBaseDegrees,
      ),
      HeightMethod.laser || HeightMethod.manual =>
        (reading.manualMeters ?? 0) > 0 ? reading.manualMeters : null,
      HeightMethod.photo =>
        photo == null ? null : photoLengthMeters(photo, MeasureAxis.vertical),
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

/// Shortest reference, in image pixels, that gives a usable scale.
const minReferencePixels = 20.0;

/// Metres per image pixel from a marked reference, or null when the
/// reference is too short, its length isn't positive, or the size is unknown.
double? metersPerPixel(PhotoScale s) {
  if (s.meters <= 0 || s.imageWidth <= 0 || s.imageHeight <= 0) return null;
  final px = _pixelDistance(s.a, s.b, s.imageWidth, s.imageHeight);
  return px < minReferencePixels ? null : s.meters / px;
}

/// Real length between a photo measurement's two lines along [axis]:
/// vertical for height, horizontal for DBH and canopy.
double? photoLengthMeters(PhotoMeasure m, MeasureAxis axis) {
  final mpp = metersPerPixel(m.scale);
  if (mpp == null) return null;
  final px = switch (axis) {
    MeasureAxis.vertical => (m.a.y - m.b.y).abs() * m.scale.imageHeight,
    MeasureAxis.horizontal => (m.a.x - m.b.x).abs() * m.scale.imageWidth,
  };
  return px > 0 ? px * mpp : null;
}

/// Normalised y of breast height, [dbhHeightMeters] above the reference's
/// lower end (assumed to stand on the ground).
double? breastHeightGuideY(PhotoScale s, double dbhHeightMeters) {
  final mpp = metersPerPixel(s);
  if (mpp == null) return null;
  return math.max(s.a.y, s.b.y) - dbhHeightMeters / mpp / s.imageHeight;
}

double _pixelDistance(ImagePoint a, ImagePoint b, int w, int h) {
  final dx = (a.x - b.x) * w;
  final dy = (a.y - b.y) * h;
  return math.sqrt(dx * dx + dy * dy);
}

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
  double? get heightM =>
      heightMeters(height, photo: photoMeasures[PhotoTarget.height]);
  double? get dbhCm => switch (dbhMethod) {
    DbhMethod.girth => dbhCmFromGirth(girthCm),
    DbhMethod.photo => switch (photoMeasures[PhotoTarget.dbh]) {
      final m? => switch (photoLengthMeters(m, MeasureAxis.horizontal)) {
        final meters? => meters * 100,
        null => null,
      },
      null => null,
    },
  };
  double? get canopyM =>
      canopyMeanMeters(canopyNorthSouthMeters, canopyEastWestMeters);
  RiskLevel get risk => riskFor(health, defects);
}

double _rad(double deg) => deg * math.pi / 180;
double _deg(double rad) => rad * 180 / math.pi;
