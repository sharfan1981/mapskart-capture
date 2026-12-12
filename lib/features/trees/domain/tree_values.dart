import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';

/// A location fix. [accuracyMeters] is null when typed in by hand.
class GpsFix {
  const GpsFix({
    required this.latitude,
    required this.longitude,
    required this.source,
    this.accuracyMeters,
  });

  factory GpsFix.fromJson(Map<String, Object?> json) => GpsFix(
    latitude: (json['lat']! as num).toDouble(),
    longitude: (json['lng']! as num).toDouble(),
    accuracyMeters: (json['acc'] as num?)?.toDouble(),
    source: GpsSource.values.byName(json['src']! as String),
  );

  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final GpsSource source;

  Map<String, Object?> toJson() => {
    'lat': latitude,
    'lng': longitude,
    'acc': accuracyMeters,
    'src': source.name,
  };
}

/// Raw height inputs; the height itself is derived (see measurements.dart).
class HeightReading {
  const HeightReading({
    this.method = HeightMethod.clinometer,
    this.distanceMeters,
    this.angleTopDegrees,
    this.angleBaseDegrees,
    this.manualMeters,
  });

  factory HeightReading.fromJson(Map<String, Object?> json) => HeightReading(
    method: HeightMethod.values.byName(json['method']! as String),
    distanceMeters: (json['dist'] as num?)?.toDouble(),
    angleTopDegrees: (json['top'] as num?)?.toDouble(),
    angleBaseDegrees: (json['base'] as num?)?.toDouble(),
    manualMeters: (json['manual'] as num?)?.toDouble(),
  );

  final HeightMethod method;
  final double? distanceMeters;
  final double? angleTopDegrees;
  final double? angleBaseDegrees;

  /// Height read directly (laser rangefinder or manual entry).
  final double? manualMeters;

  HeightReading copyWith({
    HeightMethod? method,
    Object? distanceMeters = _keep,
    Object? angleTopDegrees = _keep,
    Object? angleBaseDegrees = _keep,
    Object? manualMeters = _keep,
  }) => HeightReading(
    method: method ?? this.method,
    distanceMeters: _pick(distanceMeters, this.distanceMeters),
    angleTopDegrees: _pick(angleTopDegrees, this.angleTopDegrees),
    angleBaseDegrees: _pick(angleBaseDegrees, this.angleBaseDegrees),
    manualMeters: _pick(manualMeters, this.manualMeters),
  );

  Map<String, Object?> toJson() => {
    'method': method.name,
    'dist': distanceMeters,
    'top': angleTopDegrees,
    'base': angleBaseDegrees,
    'manual': manualMeters,
  };
}

/// The species the collector chose and whether they are sure of it.
class SpeciesChoice {
  const SpeciesChoice({
    required this.scientificName,
    required this.source,
    this.localName,
    this.score,
    this.confirmed = false,
  });

  factory SpeciesChoice.fromJson(Map<String, Object?> json) => SpeciesChoice(
    scientificName: json['sci']! as String,
    localName: json['local'] as String?,
    score: (json['score'] as num?)?.toDouble(),
    confirmed: json['confirmed'] as bool? ?? false,
    source: SpeciesSource.values.byName(json['src']! as String),
  );

  final String scientificName;
  final String? localName;

  /// Pl@ntNet confidence, 0–1, when identified from a photo.
  final double? score;
  final bool confirmed;
  final SpeciesSource source;

  String get genus => scientificName.split(' ').first;
  String get epithet {
    final parts = scientificName.split(' ');
    return parts.length > 1 ? parts.sublist(1).join(' ') : '';
  }

  SpeciesChoice withConfirmed({required bool confirmed}) => SpeciesChoice(
    scientificName: scientificName,
    localName: localName,
    score: score,
    source: source,
    confirmed: confirmed,
  );

  Map<String, Object?> toJson() => {
    'sci': scientificName,
    'local': localName,
    'score': score,
    'confirmed': confirmed,
    'src': source.name,
  };
}

const Object _keep = Object();

T? _pick<T>(Object? value, T? current) {
  if (identical(value, _keep)) return current;
  // The sentinel parameters are typed Object?, so an int literal can arrive
  // for a double field: widen it rather than fail the cast.
  if (value is int && <T>[] is List<double?>) return value.toDouble() as T;
  return value as T?;
}

/// Exposed for other copyWith implementations in this feature.
const Object keepValue = _keep;
T? pickValue<T>(Object? value, T? current) => _pick(value, current);
