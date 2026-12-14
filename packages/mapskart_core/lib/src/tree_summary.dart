import 'package:mapskart_core/src/measurements.dart';
import 'package:mapskart_core/src/qc.dart';
import 'package:mapskart_core/src/tree_enums.dart';
import 'package:mapskart_core/src/tree_record.dart';

/// One QC result in a form the server can store: machine-readable only.
class QcResultRow {
  const QcResultRow({
    required this.check,
    required this.severity,
    required this.detail,
  });

  /// The check type in lowerCamel, e.g. `photos` or `measure.height`.
  final String check;
  final QcSeverity severity;

  /// Short machine-readable data of the check, not UI text.
  final String detail;

  Map<String, Object?> toJson() => {
    'check': check,
    'severity': severity.name,
    'detail': detail,
  };
}

/// Derived numbers the phone sends with a record, so the server never
/// re-implements the maths.
class TreeSummary {
  const TreeSummary({
    required this.heightM,
    required this.dbhCm,
    required this.canopyNsM,
    required this.canopyEwM,
    required this.risk,
    required this.qc,
  });

  factory TreeSummary.of(TreeRecord r, {required double requiredGpsMeters}) =>
      TreeSummary(
        heightM: r.heightM,
        dbhCm: r.dbhCm,
        canopyNsM: r.canopyNorthSouthMeters,
        canopyEwM: r.canopyEastWestMeters,
        risk: r.risk,
        qc: [
          for (final c in runQc(r, requiredGpsMeters: requiredGpsMeters))
            _row(c),
        ],
      );

  final double? heightM;
  final double? dbhCm;
  final double? canopyNsM;
  final double? canopyEwM;
  final RiskLevel risk;
  final List<QcResultRow> qc;

  Map<String, Object?> toJson() => {
    'heightM': heightM,
    'dbhCm': dbhCm,
    'canopyNsM': canopyNsM,
    'canopyEwM': canopyEwM,
    'risk': risk.name,
    'qc': [for (final q in qc) q.toJson()],
  };
}

QcResultRow _row(QcCheck c) {
  final (check, detail) = switch (c) {
    PhotosCheck(:final missing) => (
      'photos',
      missing.map((k) => k.name).join(','),
    ),
    GpsCheck(:final state) => ('gps', state.name),
    MeasureCheck(:final kind, :final state) => (
      'measure.${kind.name}',
      state.name,
    ),
    ProportionCheck(:final confirmed) => (
      'proportion',
      confirmed ? 'confirmed' : 'unconfirmed',
    ),
    SpeciesCheck(:final state) => ('species', state.name),
    ConditionCheck(:final health) => ('condition', health?.name ?? 'missing'),
  };
  return QcResultRow(check: check, severity: c.severity, detail: detail);
}
