import 'package:mapskart_core/src/plantnet.dart';
import 'package:mapskart_core/src/tree_enums.dart';
import 'package:mapskart_core/src/tree_values.dart';

/// One tree, as captured in the field. Immutable: edit with [copyWith].
class TreeRecord {
  const TreeRecord({
    required this.id,
    required this.tag,
    required this.createdAt,
    required this.updatedAt,
    this.status = RecordStatus.draft,
    this.synced = false,
    this.photos = const {},
    this.gps,
    this.height = const HeightReading(),
    this.canopyNorthSouthMeters,
    this.canopyEastWestMeters,
    this.girthCm,
    this.multiStem = false,
    this.dimensionsConfirmed = false,
    this.species,
    this.health,
    this.defects = const {},
    this.leanDegrees,
    this.leanToward,
    this.dbhMethod = DbhMethod.girth,
    this.photoMeasures = const {},
    this.projectId,
    this.collectorId,
    this.plantNetCheck,
  });

  factory TreeRecord.fromJson(Map<String, Object?> json) {
    final kinds = PhotoKind.values.asNameMap();
    final photos = {
      for (final MapEntry(:key, :value)
          in (json['photos'] as Map<String, Object?>? ?? const {}).entries)
        ?kinds[key]: value! as String,
    };
    return TreeRecord(
      id: json['id']! as String,
      tag: json['tag']! as String,
      createdAt: DateTime.parse(json['createdAt']! as String),
      updatedAt: DateTime.parse(json['updatedAt']! as String),
      status: RecordStatus.values.byName(json['status']! as String),
      synced: json['synced'] as bool? ?? false,
      photos: photos,
      gps: _obj(json['gps'], GpsFix.fromJson),
      height:
          _obj(json['height'], HeightReading.fromJson) ?? const HeightReading(),
      canopyNorthSouthMeters: (json['canopyNs'] as num?)?.toDouble(),
      canopyEastWestMeters: (json['canopyEw'] as num?)?.toDouble(),
      girthCm: (json['girthCm'] as num?)?.toDouble(),
      multiStem: json['multiStem'] as bool? ?? false,
      dimensionsConfirmed: json['dimsConfirmed'] as bool? ?? false,
      species: _obj(json['species'], SpeciesChoice.fromJson),
      health: switch (json['health']) {
        final String h => Health.values.byName(h),
        _ => null,
      },
      defects: {
        for (final d in json['defects'] as List<Object?>? ?? const <Object?>[])
          Defect.values.byName(d! as String),
      },
      leanDegrees: (json['leanDeg'] as num?)?.toDouble(),
      leanToward: json['leanToward'] as String?,
      dbhMethod:
          DbhMethod.values.asNameMap()[json['dbhMethod']] ?? DbhMethod.girth,
      photoMeasures: {
        for (final MapEntry(:key, :value)
            in (json['photoMeasures'] as Map<String, Object?>? ?? const {})
                .entries)
          ?PhotoTarget.values.asNameMap()[key]: PhotoMeasure.fromJson(
            value! as Map<String, Object?>,
          ),
      },
      projectId: json['projectId'] as String?,
      collectorId: json['collectorId'] as String?,
      plantNetCheck: _obj(json['plantNetCheck'], PlantNetCheck.fromJson),
    );
  }

  final String id;

  /// Human-readable tree number, e.g. T-00129.
  final String tag;
  final DateTime createdAt;
  final DateTime updatedAt;
  final RecordStatus status;
  final bool synced;

  /// Photo keys in the photo store, by kind.
  final Map<PhotoKind, String> photos;
  final GpsFix? gps;
  final HeightReading height;
  final double? canopyNorthSouthMeters;
  final double? canopyEastWestMeters;

  /// Trunk girth (circumference) at DBH height; DBH is derived from it.
  final double? girthCm;
  final bool multiStem;

  /// The collector re-measured and confirms unusual DBH/height values.
  final bool dimensionsConfirmed;
  final SpeciesChoice? species;
  final Health? health;
  final Set<Defect> defects;
  final double? leanDegrees;
  final String? leanToward;

  /// Whether DBH comes from [girthCm] or the DBH photo measure.
  final DbhMethod dbhMethod;

  /// Marks of photo measurements, kept so a reviewer can check them.
  final Map<PhotoTarget, PhotoMeasure> photoMeasures;

  /// The project this tree belongs to. Set once at creation.
  final String? projectId;

  /// The user who captured this tree. Set once at creation.
  final String? collectorId;

  /// The last Pl@ntNet answer for this tree, if the collector ran one.
  final PlantNetCheck? plantNetCheck;

  TreeRecord copyWith({
    DateTime? updatedAt,
    RecordStatus? status,
    bool? synced,
    Map<PhotoKind, String>? photos,
    Object? gps = keepValue,
    HeightReading? height,
    Object? canopyNorthSouthMeters = keepValue,
    Object? canopyEastWestMeters = keepValue,
    Object? girthCm = keepValue,
    bool? multiStem,
    bool? dimensionsConfirmed,
    Object? species = keepValue,
    Object? health = keepValue,
    Set<Defect>? defects,
    Object? leanDegrees = keepValue,
    Object? leanToward = keepValue,
    DbhMethod? dbhMethod,
    Map<PhotoTarget, PhotoMeasure>? photoMeasures,
    Object? plantNetCheck = keepValue,
  }) => TreeRecord(
    id: id,
    tag: tag,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    status: status ?? this.status,
    synced: synced ?? this.synced,
    photos: photos ?? this.photos,
    gps: pickValue(gps, this.gps),
    height: height ?? this.height,
    canopyNorthSouthMeters: pickValue(
      canopyNorthSouthMeters,
      this.canopyNorthSouthMeters,
    ),
    canopyEastWestMeters: pickValue(
      canopyEastWestMeters,
      this.canopyEastWestMeters,
    ),
    girthCm: pickValue(girthCm, this.girthCm),
    multiStem: multiStem ?? this.multiStem,
    dimensionsConfirmed: dimensionsConfirmed ?? this.dimensionsConfirmed,
    species: pickValue(species, this.species),
    health: pickValue(health, this.health),
    defects: defects ?? this.defects,
    leanDegrees: pickValue(leanDegrees, this.leanDegrees),
    leanToward: pickValue(leanToward, this.leanToward),
    dbhMethod: dbhMethod ?? this.dbhMethod,
    photoMeasures: photoMeasures ?? this.photoMeasures,
    projectId: projectId,
    collectorId: collectorId,
    plantNetCheck: pickValue(plantNetCheck, this.plantNetCheck),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'tag': tag,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'status': status.name,
    'synced': synced,
    'photos': photos.map((k, v) => MapEntry(k.name, v)),
    'gps': gps?.toJson(),
    'height': height.toJson(),
    'canopyNs': canopyNorthSouthMeters,
    'canopyEw': canopyEastWestMeters,
    'girthCm': girthCm,
    'multiStem': multiStem,
    'dimsConfirmed': dimensionsConfirmed,
    'species': species?.toJson(),
    'health': health?.name,
    'defects': [for (final d in defects) d.name],
    'leanDeg': leanDegrees,
    'leanToward': leanToward,
    'dbhMethod': dbhMethod.name,
    'photoMeasures': photoMeasures.map((k, v) => MapEntry(k.name, v.toJson())),
    'projectId': projectId,
    'collectorId': collectorId,
    'plantNetCheck': plantNetCheck?.toJson(),
  };
}

T? _obj<T>(Object? raw, T Function(Map<String, Object?>) parse) =>
    raw is Map<String, Object?> ? parse(raw) : null;
