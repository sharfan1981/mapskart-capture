import 'package:mapskart_capture/features/map/domain/base_map.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';

/// Collector preferences. Immutable; persisted by SettingsRepository.
class AppSettings {
  const AppSettings({
    this.autoSync = true,
    this.photosOnWifiOnly = true,
    this.blockSaveUntilPass = true,
    this.defaultHeightMethod = HeightMethod.clinometer,
    this.dbhHeightMeters = 1.3,
    this.requiredGpsAccuracyMeters = 5,
    this.dailyTarget = 100,
    this.baseMap = BaseMap.osm,
    this.referenceLengthMeters = 1.0,
  });

  factory AppSettings.fromJson(Map<String, Object?> json) => AppSettings(
    autoSync: json['autoSync'] as bool? ?? true,
    photosOnWifiOnly: json['wifiOnly'] as bool? ?? true,
    blockSaveUntilPass: json['blockSave'] as bool? ?? true,
    defaultHeightMethod:
        HeightMethod.values.asNameMap()[json['heightMethod']] ??
        HeightMethod.clinometer,
    dbhHeightMeters: (json['dbhAt'] as num?)?.toDouble() ?? 1.3,
    requiredGpsAccuracyMeters: (json['gpsAcc'] as num?)?.toDouble() ?? 5,
    dailyTarget: json['dailyTarget'] as int? ?? 100,
    baseMap: BaseMap.values.asNameMap()[json['baseMap']] ?? BaseMap.osm,
    referenceLengthMeters: (json['refLen'] as num?)?.toDouble() ?? 1.0,
  );

  final bool autoSync;
  final bool photosOnWifiOnly;
  final bool blockSaveUntilPass;
  final HeightMethod defaultHeightMethod;
  final double dbhHeightMeters;
  final double requiredGpsAccuracyMeters;
  final int dailyTarget;

  /// Background of the tree map.
  final BaseMap baseMap;

  /// Length of the photo-measure reference, last used.
  final double referenceLengthMeters;

  static const dbhHeightOptions = [1.3, 1.37, 1.4, 1.5];
  static const gpsAccuracyOptions = [3.0, 5.0, 10.0];

  AppSettings copyWith({
    bool? autoSync,
    bool? photosOnWifiOnly,
    bool? blockSaveUntilPass,
    HeightMethod? defaultHeightMethod,
    double? dbhHeightMeters,
    double? requiredGpsAccuracyMeters,
    BaseMap? baseMap,
    double? referenceLengthMeters,
  }) => AppSettings(
    autoSync: autoSync ?? this.autoSync,
    photosOnWifiOnly: photosOnWifiOnly ?? this.photosOnWifiOnly,
    blockSaveUntilPass: blockSaveUntilPass ?? this.blockSaveUntilPass,
    defaultHeightMethod: defaultHeightMethod ?? this.defaultHeightMethod,
    dbhHeightMeters: dbhHeightMeters ?? this.dbhHeightMeters,
    requiredGpsAccuracyMeters:
        requiredGpsAccuracyMeters ?? this.requiredGpsAccuracyMeters,
    dailyTarget: dailyTarget,
    baseMap: baseMap ?? this.baseMap,
    referenceLengthMeters: referenceLengthMeters ?? this.referenceLengthMeters,
  );

  Map<String, Object?> toJson() => {
    'autoSync': autoSync,
    'wifiOnly': photosOnWifiOnly,
    'blockSave': blockSaveUntilPass,
    'heightMethod': defaultHeightMethod.name,
    'dbhAt': dbhHeightMeters,
    'gpsAcc': requiredGpsAccuracyMeters,
    'dailyTarget': dailyTarget,
    'baseMap': baseMap.name,
    'refLen': referenceLengthMeters,
  };
}
