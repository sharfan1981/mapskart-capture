import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/features/settings/data/app_settings.dart';
import 'package:mapskart_capture/features/trees/domain/measurements.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';

import '../fixtures.dart';

/// 1 m reference, 160 px tall on a 400×800 image.
const scale = PhotoScale(
  a: ImagePoint(0.5, 0.55),
  b: ImagePoint(0.5, 0.75),
  meters: 1,
  imageWidth: 400,
  imageHeight: 800,
);

const heightMeasure = PhotoMeasure(
  photo: PhotoKind.fullTree,
  scale: scale,
  a: ImagePoint(0.5, 0.1),
  b: ImagePoint(0.5, 0.9),
);

const widthMeasure = PhotoMeasure(
  photo: PhotoKind.trunk,
  scale: scale,
  a: ImagePoint(0.35, 0.5),
  b: ImagePoint(0.65, 0.5),
);

PhotoScale scaleWith({
  ImagePoint a = const ImagePoint(0.5, 0.55),
  ImagePoint b = const ImagePoint(0.5, 0.75),
  double meters = 1,
  int w = 400,
  int h = 800,
}) => PhotoScale(a: a, b: b, meters: meters, imageWidth: w, imageHeight: h);

void main() {
  group('metersPerPixel', () {
    test('1 m over 160 px', () {
      expect(metersPerPixel(scale), closeTo(1 / 160, 1e-12));
    });

    test('uses true pixels on a non-square image', () {
      // 0.25 of width 400 = 100 px horizontally, 2 m → 0.02 m/px.
      final s = scaleWith(
        a: const ImagePoint(0.25, 0.5),
        b: const ImagePoint(0.5, 0.5),
        meters: 2,
      );
      expect(metersPerPixel(s), closeTo(0.02, 1e-12));
    });

    test('is null for a short, zero-length or unsized reference', () {
      const p = ImagePoint(0.5, 0.5);
      expect(metersPerPixel(scaleWith(a: p, b: p)), isNull);
      // 0.0125 × 800 = 10 px, under the 20 px floor.
      expect(
        metersPerPixel(scaleWith(b: const ImagePoint(0.5, 0.5625))),
        isNull,
      );
      expect(metersPerPixel(scaleWith(meters: 0)), isNull);
      expect(metersPerPixel(scaleWith(w: 0)), isNull);
    });
  });

  group('photoLengthMeters', () {
    test('height lines 0.1→0.9 on 800 px at 1/160 m/px = 4.0 m', () {
      expect(
        photoLengthMeters(heightMeasure, MeasureAxis.vertical),
        closeTo(4.0, 1e-9),
      );
    });

    test('horizontal lines 0.35→0.65 on 400 px = 0.75 m', () {
      expect(
        photoLengthMeters(widthMeasure, MeasureAxis.horizontal),
        closeTo(0.75, 1e-9),
      );
    });

    test('ignores the other axis and is null at zero length', () {
      // The height lines share x, so their horizontal length is zero.
      expect(photoLengthMeters(heightMeasure, MeasureAxis.horizontal), isNull);
      expect(photoLengthMeters(widthMeasure, MeasureAxis.vertical), isNull);
    });

    test('is null without a usable scale', () {
      const p = ImagePoint(0.5, 0.5);
      final m = PhotoMeasure(
        photo: PhotoKind.fullTree,
        scale: scaleWith(a: p, b: p),
        a: heightMeasure.a,
        b: heightMeasure.b,
      );
      expect(photoLengthMeters(m, MeasureAxis.vertical), isNull);
    });
  });

  test('breastHeightGuideY: 1.3 m above 0.75 → 0.49', () {
    expect(breastHeightGuideY(scale, 1.3), closeTo(0.49, 1e-9));
  });

  test('PhotoMeasure JSON round-trips', () {
    expect(PhotoMeasure.fromJson(heightMeasure.toJson()), heightMeasure);
  });

  test('PhotoTarget maps to photo and axis', () {
    expect(PhotoTarget.height.defaultPhoto, PhotoKind.fullTree);
    expect(PhotoTarget.dbh.defaultPhoto, PhotoKind.trunk);
    expect(PhotoTarget.canopyNs.defaultPhoto, PhotoKind.canopy);
    expect(PhotoTarget.canopyEw.axis, MeasureAxis.horizontal);
    expect(PhotoTarget.height.axis, MeasureAxis.vertical);
  });

  group('records', () {
    TreeRecord roundTrip(TreeRecord r) => TreeRecord.fromJson(
      jsonDecode(jsonEncode(r.toJson())) as Map<String, Object?>,
    );

    test('JSON round-trips photoMeasures and dbhMethod', () {
      final r = completeTree().copyWith(
        dbhMethod: DbhMethod.photo,
        photoMeasures: {PhotoTarget.dbh: widthMeasure},
      );
      final back = roundTrip(r);
      expect(back.dbhMethod, DbhMethod.photo);
      expect(back.photoMeasures, {PhotoTarget.dbh: widthMeasure});
    });

    test('old record JSON without the new keys loads with defaults', () {
      final json = completeTree().toJson()
        ..remove('photoMeasures')
        ..remove('dbhMethod');
      final r = TreeRecord.fromJson(json);
      expect(r.photoMeasures, isEmpty);
      expect(r.dbhMethod, DbhMethod.girth);
    });

    test('old settings JSON gets a 1.0 m reference length', () {
      expect(AppSettings.fromJson(const {}).referenceLengthMeters, 1.0);
      final s = AppSettings.fromJson(
        const AppSettings().copyWith(referenceLengthMeters: 2).toJson(),
      );
      expect(s.referenceLengthMeters, 2);
    });

    test('heightM uses the height photo measure when the method is photo', () {
      final r = emptyTree().copyWith(
        height: const HeightReading(method: HeightMethod.photo),
        photoMeasures: {PhotoTarget.height: heightMeasure},
      );
      expect(r.heightM, closeTo(4.0, 1e-9));
    });

    test('heightM is null for the photo method with no measure', () {
      final r = emptyTree().copyWith(
        height: const HeightReading(method: HeightMethod.photo),
      );
      expect(r.heightM, isNull);
    });

    test('dbhCm from photo is 75 cm and ignores girth', () {
      final r = completeTree().copyWith(
        dbhMethod: DbhMethod.photo,
        photoMeasures: {PhotoTarget.dbh: widthMeasure},
      );
      expect(r.dbhCm, closeTo(75, 1e-9));
      expect(
        r.copyWith(dbhMethod: DbhMethod.girth).dbhCm,
        closeTo(81 / 3.141592653589793, 1e-9),
      );
    });
  });
}
