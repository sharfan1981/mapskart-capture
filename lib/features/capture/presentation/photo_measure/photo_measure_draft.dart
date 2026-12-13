import 'package:mapskart_capture/features/trees/domain/measurements.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';

/// The four draggable handles of the photo measurement tool.
enum MeasureHandle { refA, refB, lineA, lineB }

/// Mark the reference first, then the measurement lines.
enum MeasureStep { scale, measure }

/// The photo measurement tool's state while the user drags. Immutable.
class PhotoMeasureDraft {
  const PhotoMeasureDraft({
    required this.target,
    required this.photo,
    required this.imageWidth,
    required this.imageHeight,
    required this.refA,
    required this.refB,
    required this.lineA,
    required this.lineB,
    this.refMeters,
    this.step = MeasureStep.scale,
  });

  /// A fresh draft, or the [saved] marks when they were made on [photo].
  factory PhotoMeasureDraft.start({
    required PhotoTarget target,
    required PhotoKind photo,
    required int imageWidth,
    required int imageHeight,
    required double refMeters,
    PhotoMeasure? saved,
  }) {
    if (saved != null && saved.photo == photo) {
      return PhotoMeasureDraft(
        target: target,
        photo: photo,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
        refA: saved.scale.a,
        refB: saved.scale.b,
        refMeters: saved.scale.meters,
        lineA: saved.a,
        lineB: saved.b,
        step: MeasureStep.measure,
      );
    }
    final vertical = target.axis == MeasureAxis.vertical;
    return PhotoMeasureDraft(
      target: target,
      photo: photo,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      refA: const ImagePoint(0.5, 0.55),
      refB: const ImagePoint(0.5, 0.75),
      refMeters: refMeters,
      lineA: vertical
          ? const ImagePoint(0.5, 0.1)
          : const ImagePoint(0.35, 0.5),
      lineB: vertical
          ? const ImagePoint(0.5, 0.9)
          : const ImagePoint(0.65, 0.5),
    );
  }

  final PhotoTarget target;
  final PhotoKind photo;
  final int imageWidth;
  final int imageHeight;
  final ImagePoint refA;
  final ImagePoint refB;
  final double? refMeters;
  final ImagePoint lineA;
  final ImagePoint lineB;
  final MeasureStep step;

  ImagePoint position(MeasureHandle h) => switch (h) {
    MeasureHandle.refA => refA,
    MeasureHandle.refB => refB,
    MeasureHandle.lineA => lineA,
    MeasureHandle.lineB => lineB,
  };

  /// Moves [h] to [p], kept on the photo. Lines only move along the
  /// measured axis.
  PhotoMeasureDraft moved(MeasureHandle h, ImagePoint p) {
    final clamped = ImagePoint(p.x.clamp(0, 1), p.y.clamp(0, 1));
    ImagePoint along(ImagePoint current) => target.axis == MeasureAxis.vertical
        ? ImagePoint(current.x, clamped.y)
        : ImagePoint(clamped.x, current.y);
    return _copy(
      refA: h == MeasureHandle.refA ? clamped : null,
      refB: h == MeasureHandle.refB ? clamped : null,
      lineA: h == MeasureHandle.lineA ? along(lineA) : null,
      lineB: h == MeasureHandle.lineB ? along(lineB) : null,
    );
  }

  PhotoMeasureDraft withRefMeters(double? meters) =>
      _copy(refMeters: meters, setRefMeters: true);

  PhotoMeasureDraft withStep(MeasureStep s) => _copy(step: s);

  /// The marked reference, or null until it gives a usable scale.
  PhotoScale? get scale {
    final meters = refMeters;
    if (meters == null) return null;
    final s = PhotoScale(
      a: refA,
      b: refB,
      meters: meters,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
    );
    return metersPerPixel(s) == null ? null : s;
  }

  bool get canAdvance => scale != null;

  PhotoMeasure? toMeasure() => switch (scale) {
    final s? => PhotoMeasure(photo: photo, scale: s, a: lineA, b: lineB),
    null => null,
  };

  double? get valueMeters => switch (toMeasure()) {
    final m? => photoLengthMeters(m, target.axis),
    null => null,
  };

  PhotoMeasureDraft _copy({
    ImagePoint? refA,
    ImagePoint? refB,
    ImagePoint? lineA,
    ImagePoint? lineB,
    double? refMeters,
    bool setRefMeters = false,
    MeasureStep? step,
  }) => PhotoMeasureDraft(
    target: target,
    photo: photo,
    imageWidth: imageWidth,
    imageHeight: imageHeight,
    refA: refA ?? this.refA,
    refB: refB ?? this.refB,
    refMeters: setRefMeters ? refMeters : this.refMeters,
    lineA: lineA ?? this.lineA,
    lineB: lineB ?? this.lineB,
    step: step ?? this.step,
  );
}
