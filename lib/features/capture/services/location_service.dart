import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';

class LocationFailure extends Failure {
  const LocationFailure(super.code, {super.cause});
}

/// Takes a GPS fix, waiting for the accuracy the project needs.
abstract interface class LocationService {
  /// Listens for up to [timeout] and returns the best fix seen, stopping
  /// early once accuracy is within [targetAccuracyMeters].
  Future<Result<GpsFix, LocationFailure>> takeFix({
    required double targetAccuracyMeters,
    Duration timeout,
  });
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<Result<GpsFix, LocationFailure>> takeFix({
    required double targetAccuracyMeters,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const Err(LocationFailure('service_disabled'));
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const Err(LocationFailure('permission_denied'));
      }
      final best = await _bestFix(targetAccuracyMeters, timeout);
      if (best == null) return const Err(LocationFailure('no_fix'));
      return Ok(
        GpsFix(
          latitude: best.latitude,
          longitude: best.longitude,
          accuracyMeters: best.accuracy,
          source: GpsSource.device,
        ),
      );
    } on Exception catch (e) {
      return Err(LocationFailure('no_fix', cause: e));
    }
  }

  Future<Position?> _bestFix(double target, Duration timeout) async {
    Position? best;
    final stream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(),
    ).timeout(timeout, onTimeout: (sink) => sink.close());
    await for (final p in stream) {
      if (best == null || p.accuracy < best.accuracy) best = p;
      if (p.accuracy <= target) break;
    }
    return best;
  }
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => const GeolocatorLocationService(),
);
