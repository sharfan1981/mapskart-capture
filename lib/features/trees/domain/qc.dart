import 'package:mapskart_capture/features/trees/domain/measurements.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';

/// How serious a check result is. Only [fail] blocks a save.
enum QcSeverity { pass, warn, fail }

/// One on-site check result. The UI maps each subtype to its message.
sealed class QcCheck {
  const QcCheck(this.severity);
  final QcSeverity severity;
}

final class PhotosCheck extends QcCheck {
  PhotosCheck(this.missing)
    : super(missing.isEmpty ? QcSeverity.pass : QcSeverity.fail);
  final List<PhotoKind> missing;
}

enum GpsState { missing, typed, tooCoarse, good }

final class GpsCheck extends QcCheck {
  GpsCheck(this.state, {required this.requiredMeters, this.accuracyMeters})
    : super(switch (state) {
        GpsState.good => QcSeverity.pass,
        GpsState.typed => QcSeverity.warn,
        GpsState.missing || GpsState.tooCoarse => QcSeverity.fail,
      });
  final GpsState state;
  final double? accuracyMeters;
  final double requiredMeters;
}

enum MeasureKind { height, canopy, dbh }

enum MeasureState { missing, outOfRange, ok }

final class MeasureCheck extends QcCheck {
  MeasureCheck(
    this.kind,
    this.state, {
    this.value,
    this.method,
    this.fromPhoto = false,
  }) : super(state == MeasureState.ok ? QcSeverity.pass : QcSeverity.fail);
  final MeasureKind kind;
  final MeasureState state;
  final double? value;
  final HeightMethod? method;

  /// The DBH or canopy value was measured on a photo.
  final bool fromPhoto;
}

/// DBH that is large for the height, e.g. a mis-typed girth.
final class ProportionCheck extends QcCheck {
  const ProportionCheck({required this.confirmed})
    : super(confirmed ? QcSeverity.pass : QcSeverity.fail);
  final bool confirmed;
}

enum SpeciesState { missing, unconfirmed, confirmed }

final class SpeciesCheck extends QcCheck {
  SpeciesCheck(this.state)
    : super(switch (state) {
        SpeciesState.confirmed => QcSeverity.pass,
        SpeciesState.unconfirmed => QcSeverity.warn,
        SpeciesState.missing => QcSeverity.fail,
      });
  final SpeciesState state;
}

final class ConditionCheck extends QcCheck {
  ConditionCheck(this.health, this.risk, {required this.wiresNoted})
    : super(health == null ? QcSeverity.fail : QcSeverity.pass);
  final Health? health;
  final RiskLevel risk;
  final bool wiresNoted;
}

/// Plausible ranges for urban trees, used to catch typos on site.
abstract final class QcLimits {
  static const heightMinM = 1.0;
  static const heightMaxM = 80.0;
  static const canopyMaxM = 60.0;
  static const dbhMinCm = 1.0;
  static const dbhMaxCm = 500.0;

  /// DBH (cm) per metre of height above which values look suspicious.
  static const dbhPerHeightMax = 6.0;
}

/// Runs every on-site check on [record]. Pure and total.
List<QcCheck> runQc(TreeRecord record, {required double requiredGpsMeters}) {
  final h = record.heightM;
  final dbh = record.dbhCm;
  final checks = <QcCheck>[
    PhotosCheck([
      for (final k in PhotoKind.values)
        if (k.isRequired && !record.photos.containsKey(k)) k,
    ]),
    _gps(record, requiredGpsMeters),
    MeasureCheck(
      MeasureKind.height,
      _range(h, QcLimits.heightMinM, QcLimits.heightMaxM),
      value: h,
      method: record.height.method,
    ),
    MeasureCheck(
      MeasureKind.canopy,
      _canopy(record),
      value: record.canopyM,
      fromPhoto:
          record.photoMeasures.containsKey(PhotoTarget.canopyNs) ||
          record.photoMeasures.containsKey(PhotoTarget.canopyEw),
    ),
    MeasureCheck(
      MeasureKind.dbh,
      _range(dbh, QcLimits.dbhMinCm, QcLimits.dbhMaxCm),
      value: dbh,
      fromPhoto: record.dbhMethod == DbhMethod.photo,
    ),
    if (h != null && dbh != null && dbh / h > QcLimits.dbhPerHeightMax)
      ProportionCheck(confirmed: record.dimensionsConfirmed),
    SpeciesCheck(switch (record.species) {
      null => SpeciesState.missing,
      final s when s.confirmed => SpeciesState.confirmed,
      _ => SpeciesState.unconfirmed,
    }),
    ConditionCheck(
      record.health,
      record.risk,
      wiresNoted: record.defects.contains(Defect.touchesWires),
    ),
  ];
  // Fails first, then warnings, then passes; stable within each group.
  final indexed = checks.indexed.toList()
    ..sort((a, b) {
      final bySeverity = b.$2.severity.index.compareTo(a.$2.severity.index);
      return bySeverity != 0 ? bySeverity : a.$1.compareTo(b.$1);
    });
  return [for (final (_, check) in indexed) check];
}

GpsCheck _gps(TreeRecord record, double requiredMeters) {
  final gps = record.gps;
  final acc = gps?.accuracyMeters;
  final state = switch (gps) {
    null => GpsState.missing,
    _ when acc == null => GpsState.typed,
    _ when acc > requiredMeters => GpsState.tooCoarse,
    _ => GpsState.good,
  };
  return GpsCheck(state, accuracyMeters: acc, requiredMeters: requiredMeters);
}

MeasureState _canopy(TreeRecord r) {
  final ns = r.canopyNorthSouthMeters;
  final ew = r.canopyEastWestMeters;
  if (ns == null || ew == null) return MeasureState.missing;
  bool ok(double v) => v > 0 && v <= QcLimits.canopyMaxM;
  return ok(ns) && ok(ew) ? MeasureState.ok : MeasureState.outOfRange;
}

MeasureState _range(double? v, double min, double max) => v == null
    ? MeasureState.missing
    : (v < min || v > max)
    ? MeasureState.outOfRange
    : MeasureState.ok;

/// Summary of a record's checks, derived on read.
extension QcSummary on List<QcCheck> {
  bool get hasFailures => any((c) => c.severity == QcSeverity.fail);
  Iterable<QcCheck> get failures => where((c) => c.severity == QcSeverity.fail);
}
