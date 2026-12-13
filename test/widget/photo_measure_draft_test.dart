import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/features/capture/presentation/photo_measure/photo_measure_draft.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';

PhotoMeasureDraft start(PhotoTarget target, {PhotoMeasure? saved}) =>
    PhotoMeasureDraft.start(
      target: target,
      photo: target.defaultPhoto,
      imageWidth: 400,
      imageHeight: 800,
      refMeters: 1,
      saved: saved,
    );

void main() {
  test('defaults on 400×800 with 1 m give 4.0 m for height', () {
    final d = start(PhotoTarget.height);
    expect(d.step, MeasureStep.scale);
    expect(d.canAdvance, isTrue);
    expect(d.valueMeters, closeTo(4.0, 1e-9));
  });

  test('defaults give 0.75 m for DBH (horizontal)', () {
    expect(start(PhotoTarget.dbh).valueMeters, closeTo(0.75, 1e-9));
  });

  test('a handle dragged past the edge is clamped', () {
    final d = start(PhotoTarget.height)
        .moved(MeasureHandle.refA, const ImagePoint(-0.3, 1.7));
    expect(d.refA, const ImagePoint(0, 1));
  });

  test('a height line drag only moves y', () {
    final d = start(PhotoTarget.height)
        .moved(MeasureHandle.lineA, const ImagePoint(0.9, 0.2));
    expect(d.lineA, const ImagePoint(0.5, 0.2));
  });

  test('a DBH line drag only moves x', () {
    final d = start(PhotoTarget.dbh)
        .moved(MeasureHandle.lineB, const ImagePoint(0.8, 0.1));
    expect(d.lineB, const ImagePoint(0.8, 0.5));
  });

  test('reference collapsed onto itself: no scale, no advance, no value', () {
    final d = start(PhotoTarget.height)
        .moved(MeasureHandle.refB, const ImagePoint(0.5, 0.55));
    expect(d.scale, isNull);
    expect(d.canAdvance, isFalse);
    expect(d.valueMeters, isNull);
    expect(d.toMeasure(), isNull);
  });

  test('no reference length means no scale', () {
    final d = start(PhotoTarget.height).withRefMeters(null);
    expect(d.canAdvance, isFalse);
    expect(start(PhotoTarget.height).withRefMeters(0).canAdvance, isFalse);
  });

  test('start restores saved marks when the photo matches', () {
    final saved = start(PhotoTarget.height)
        .moved(MeasureHandle.lineA, const ImagePoint(0.5, 0.3))
        .withRefMeters(2)
        .toMeasure()!;
    final d = start(PhotoTarget.height, saved: saved);
    expect(d.step, MeasureStep.measure);
    expect(d.lineA, const ImagePoint(0.5, 0.3));
    expect(d.refMeters, 2);
    expect(d.toMeasure(), saved);
  });

  test('start ignores saved marks from a different photo', () {
    final other = PhotoMeasureDraft.start(
      target: PhotoTarget.height,
      photo: PhotoKind.canopy,
      imageWidth: 400,
      imageHeight: 800,
      refMeters: 1,
    ).moved(MeasureHandle.lineA, const ImagePoint(0.5, 0.3)).toMeasure()!;
    final d = start(PhotoTarget.height, saved: other);
    expect(d.step, MeasureStep.scale);
    expect(d.lineA, const ImagePoint(0.5, 0.1));
  });
}
