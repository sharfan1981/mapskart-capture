import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/trees/domain/qc.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_status.dart';
import 'package:material_ui/material_ui.dart';

/// Localized labels for domain enums and QC results. Presentation only.
extension TreeLabels on AppLocalizations {
  String photoKind(PhotoKind k) => switch (k) {
    PhotoKind.fullTree => photoFullTree,
    PhotoKind.trunk => photoTrunk,
    PhotoKind.canopy => photoCanopy,
    PhotoKind.tag => photoTag,
  };

  String heightMethodLabel(HeightMethod m) => switch (m) {
    HeightMethod.clinometer => methodClinometer,
    HeightMethod.laser => methodLaser,
    HeightMethod.manual => methodManual,
    HeightMethod.photo => methodPhoto,
  };

  String healthLabel(Health h) => switch (h) {
    Health.good => healthGood,
    Health.fair => healthFair,
    Health.poor => healthPoor,
  };

  String riskLabel(RiskLevel r) => switch (r) {
    RiskLevel.low => riskLow,
    RiskLevel.moderate => riskModerate,
    RiskLevel.high => riskHigh,
  };

  String defectLabel(Defect d) => switch (d) {
    Defect.lean => defectLean,
    Defect.cavity => defectCavity,
    Defect.deadBranches => defectDead,
    Defect.cracks => defectCracks,
    Defect.rootDamage => defectRoots,
    Defect.fungi => defectFungi,
    Defect.pests => defectPests,
    Defect.touchesWires => defectWires,
  };

  String statusLabel(TreeStatus s) => switch (s) {
    TreeStatus.ready => statusReady,
    TreeStatus.fix => statusFix,
    TreeStatus.draft => statusDraft,
  };

  String _measureItem(MeasureKind k) => switch (k) {
    MeasureKind.height => heightLabel,
    MeasureKind.canopy => canopyLabel,
    MeasureKind.dbh => dbhLabel,
  };

  /// One line describing a QC result.
  String qcMessage(QcCheck check) => switch (check) {
    PhotosCheck(:final missing) when missing.isEmpty => qcPhotosOk,
    PhotosCheck(:final missing) => qcPhotosMissing(
      missing.map(photoKind).join(', '),
    ),
    GpsCheck(state: GpsState.good, :final accuracyMeters) => qcGpsGood(
      formatOneDecimal(accuracyMeters ?? 0),
    ),
    GpsCheck(state: GpsState.typed) => qcGpsTyped,
    GpsCheck(state: GpsState.missing) => qcGpsMissing,
    GpsCheck(
      state: GpsState.tooCoarse,
      :final accuracyMeters,
      :final requiredMeters,
    ) =>
      qcGpsCoarse(
        formatOneDecimal(accuracyMeters ?? 0),
        formatWhole(requiredMeters),
      ),
    MeasureCheck(state: MeasureState.missing, :final kind) => qcMissing(
      _measureItem(kind),
    ),
    MeasureCheck(state: MeasureState.outOfRange, :final kind) => qcOutOfRange(
      _measureItem(kind),
    ),
    MeasureCheck(kind: MeasureKind.height, :final value, :final method) =>
      qcHeightOk(
        formatOneDecimal(value ?? 0),
        heightMethodLabel(method ?? HeightMethod.manual),
      ),
    MeasureCheck(kind: MeasureKind.canopy, :final value, :final fromPhoto) =>
      qcCanopyOk(formatOneDecimal(value ?? 0)) + (fromPhoto ? qcFromPhoto : ''),
    MeasureCheck(kind: MeasureKind.dbh, :final value, :final fromPhoto) =>
      qcDbhOk(formatOneDecimal(value ?? 0)) + (fromPhoto ? qcFromPhoto : ''),
    ProportionCheck(:final confirmed) =>
      confirmed ? qcProportionConfirmed : qcProportion,
    SpeciesCheck(state: SpeciesState.confirmed) => qcSpeciesConfirmed,
    SpeciesCheck(state: SpeciesState.unconfirmed) => qcSpeciesUnconfirmed,
    SpeciesCheck(state: SpeciesState.missing) => qcSpeciesMissing,
    ConditionCheck(health: null) => qcConditionMissing,
    ConditionCheck(:final health?, :final risk, :final wiresNoted) =>
      wiresNoted
          ? qcConditionWires(
              healthLabel(health).toLowerCase(),
              riskLabel(risk).toLowerCase(),
            )
          : qcCondition(
              healthLabel(health).toLowerCase(),
              riskLabel(risk).toLowerCase(),
            ),
  };
}

Color severityColor(QcSeverity s) => switch (s) {
  QcSeverity.pass => PulseColors.pulseGreen,
  QcSeverity.warn => PulseColors.warning,
  QcSeverity.fail => PulseColors.danger,
};

Color statusColor(TreeStatus s) => switch (s) {
  TreeStatus.ready => PulseColors.pulseGreen,
  TreeStatus.fix || TreeStatus.draft => PulseColors.warning,
};

Color riskColor(RiskLevel r) => switch (r) {
  RiskLevel.low => PulseColors.pulseGreen,
  RiskLevel.moderate => PulseColors.warning,
  RiskLevel.high => PulseColors.danger,
};
