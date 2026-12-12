import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';

final fixedNow = DateTime(2026, 12, 13, 10, 42);

class FixedClock implements Clock {
  FixedClock([DateTime? now]) : _now = now ?? fixedNow;
  DateTime _now;
  void advance(Duration d) => _now = _now.add(d);
  @override
  DateTime now() => _now;
}

TreeRecord emptyTree({String id = 'a', String tag = 'T-00001'}) =>
    TreeRecord(id: id, tag: tag, createdAt: fixedNow, updatedAt: fixedNow);

TreeRecord completeTree({String id = 'a', String tag = 'T-00001'}) =>
    emptyTree(id: id, tag: tag).copyWith(
      photos: {
        PhotoKind.fullTree: '$id-fullTree',
        PhotoKind.trunk: '$id-trunk',
        PhotoKind.canopy: '$id-canopy',
      },
      gps: const GpsFix(
        latitude: 2.83648,
        longitude: 101.78966,
        accuracyMeters: 3.2,
        source: GpsSource.device,
      ),
      height: const HeightReading(
        distanceMeters: 15,
        angleTopDegrees: 38,
        angleBaseDegrees: -6,
      ),
      canopyNorthSouthMeters: 11,
      canopyEastWestMeters: 10.5,
      girthCm: 81,
      species: const SpeciesChoice(
        scientificName: 'Pterocarpus indicus',
        localName: 'Angsana',
        source: SpeciesSource.search,
        confirmed: true,
      ),
      health: Health.good,
      defects: {Defect.touchesWires},
    );
