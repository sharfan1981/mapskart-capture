import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/features/trees/domain/measurements.dart';
import 'package:sensors_plus/sensors_plus.dart';

class TiltFailure extends Failure {
  const TiltFailure(super.code, {super.cause});
}

/// Reads angles from the phone's accelerometer, averaging a short window.
abstract interface class TiltService {
  /// Camera elevation above the horizon, degrees (clinometer).
  Future<Result<double, TiltFailure>> readElevationDegrees();

  /// Phone tilt from vertical, degrees (lean, phone flat on the trunk).
  Future<Result<double, TiltFailure>> readTiltFromVerticalDegrees();
}

class AccelerometerTiltService implements TiltService {
  const AccelerometerTiltService();

  static const _window = Duration(milliseconds: 600);

  Future<Result<(double, double, double), TiltFailure>> _average() async {
    var n = 0;
    var x = 0.0;
    var y = 0.0;
    var z = 0.0;
    try {
      final stream = accelerometerEventStream().timeout(
        _window,
        onTimeout: (sink) => sink.close(),
      );
      await for (final e in stream) {
        x += e.x;
        y += e.y;
        z += e.z;
        n++;
      }
    } on Exception catch (e) {
      return Err(TiltFailure('sensor_unavailable', cause: e));
    }
    if (n == 0) return const Err(TiltFailure('sensor_unavailable'));
    return Ok((x / n, y / n, z / n));
  }

  @override
  Future<Result<double, TiltFailure>> readElevationDegrees() async =>
      switch (await _average()) {
        Ok(value: (_, final y, final z)) => Ok(cameraElevationDegrees(y, z)),
        Err(:final failure) => Err(failure),
      };

  @override
  Future<Result<double, TiltFailure>> readTiltFromVerticalDegrees() async =>
      switch (await _average()) {
        Ok(value: (final x, final y, final z)) => Ok(
          tiltFromVerticalDegrees(x, y, z),
        ),
        Err(:final failure) => Err(failure),
      };
}

final tiltServiceProvider = Provider<TiltService>(
  (ref) => const AccelerometerTiltService(),
);
