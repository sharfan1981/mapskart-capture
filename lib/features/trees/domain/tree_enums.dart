/// Photos the collector takes of each tree. [tag] is optional.
enum PhotoKind {
  fullTree,
  trunk,
  canopy,
  tag;

  bool get isRequired => this != tag;
}

enum HeightMethod { clinometer, laser, manual }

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
