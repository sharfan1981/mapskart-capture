/// Photos the collector takes of each tree. [tag] is optional; [leaf] comes
/// with species identification.
enum PhotoKind {
  fullTree,
  trunk,
  canopy,
  tag,

  /// Taken for Pl@ntNet on the species step; never part of the photo step.
  leaf;

  /// The kinds the photo step asks for.
  bool get isStepOne => this != leaf;

  bool get isRequired => isStepOne && this != tag;
}

enum HeightMethod { clinometer, laser, manual, photo }

/// How DBH is taken: from a typed girth or measured on the trunk photo.
enum DbhMethod { girth, photo }

/// Which direction a photo measurement runs in.
enum MeasureAxis { vertical, horizontal }

/// What a photo measurement is for. Canopy has one per axis.
enum PhotoTarget {
  height,
  dbh,
  canopyNs,
  canopyEw;

  /// The photo the tool opens by default.
  PhotoKind get defaultPhoto => switch (this) {
    height => PhotoKind.fullTree,
    dbh => PhotoKind.trunk,
    canopyNs || canopyEw => PhotoKind.canopy,
  };

  MeasureAxis get axis =>
      this == height ? MeasureAxis.vertical : MeasureAxis.horizontal;
}

enum Health { good, fair, poor }

/// Defects seen on site; [weight] feeds the risk score.
enum Defect {
  lean(2),
  cavity(2),
  deadBranches(1),
  cracks(2),
  rootDamage(2),
  fungi(1),
  pests(1),
  touchesWires(1);

  const Defect(this.weight);
  final int weight;

  /// Defects a tilt sensor helps monitor.
  bool get isStructural => this == lean || this == cracks || this == rootDamage;
}

enum RiskLevel { low, moderate, high }

enum RecordStatus { draft, saved }

enum GpsSource { device, typed }

enum SpeciesSource { plantNet, search }
