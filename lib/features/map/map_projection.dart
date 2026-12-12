import 'dart:math' as math;

import 'package:mapskart_capture/features/trees/domain/tree_values.dart';

/// Fits GPS points into a box (equirectangular, fine at plot scale).
/// Returns fractional (x, y) in 0–1 for each fix, y growing southwards.
List<(double, double)> projectToUnit(List<GpsFix> fixes) {
  if (fixes.isEmpty) return const [];
  var minLat = fixes.first.latitude;
  var maxLat = minLat;
  var minLng = fixes.first.longitude;
  var maxLng = minLng;
  for (final f in fixes) {
    minLat = math.min(minLat, f.latitude);
    maxLat = math.max(maxLat, f.latitude);
    minLng = math.min(minLng, f.longitude);
    maxLng = math.max(maxLng, f.longitude);
  }
  final midLat = (minLat + maxLat) / 2 * math.pi / 180;
  final width = (maxLng - minLng) * math.cos(midLat);
  final height = maxLat - minLat;
  // Keep aspect ratio; centre a single point or a line of points.
  final span = math.max(math.max(width, height), 1e-6);
  final xOffset = (span - width) / 2;
  final yOffset = (span - height) / 2;
  return [
    for (final f in fixes)
      (
        ((f.longitude - minLng) * math.cos(midLat) + xOffset) / span,
        ((maxLat - f.latitude) + yOffset) / span,
      ),
  ];
}
