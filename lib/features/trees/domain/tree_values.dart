import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:meta/meta.dart';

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

/// A point on a photo in normalised image coordinates: (0, 0) is the
/// top-left corner, (1, 1) the bottom-right.
@immutable
class ImagePoint {
  const ImagePoint(this.x, this.y);

  factory ImagePoint.fromJson(Object? json) {
    final list = json! as List<Object?>;
    return ImagePoint(
      (list[0]! as num).toDouble(),
      (list[1]! as num).toDouble(),
    );
  }

  final double x;
  final double y;

  List<double> toJson() => [x, y];

  @override
  bool operator ==(Object other) =>
      other is ImagePoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'ImagePoint($x, $y)';
}

/// A reference of known length marked on a photo: what turns pixels into
/// metres. [imageWidth] and [imageHeight] are the photo's pixel size.
@immutable
class PhotoScale {
  const PhotoScale({
    required this.a,
    required this.b,
    required this.meters,
    required this.imageWidth,
    required this.imageHeight,
  });

  factory PhotoScale.fromJson(Map<String, Object?> json) => PhotoScale(
    a: ImagePoint.fromJson(json['a']),
    b: ImagePoint.fromJson(json['b']),
    meters: (json['m']! as num).toDouble(),
    imageWidth: json['w']! as int,
    imageHeight: json['h']! as int,
  );

  final ImagePoint a;
  final ImagePoint b;
  final double meters;
  final int imageWidth;
  final int imageHeight;

  Map<String, Object?> toJson() => {
    'a': a.toJson(),
    'b': b.toJson(),
    'm': meters,
    'w': imageWidth,
    'h': imageHeight,
  };

  @override
  bool operator ==(Object other) =>
      other is PhotoScale &&
      other.a == a &&
      other.b == b &&
      other.meters == meters &&
      other.imageWidth == imageWidth &&
      other.imageHeight == imageHeight;

  @override
  int get hashCode => Object.hash(a, b, meters, imageWidth, imageHeight);
}

/// The marks of one photo measurement: the reference and the two lines.
/// The value is derived (see measurements.dart), never stored.
@immutable
class PhotoMeasure {
  const PhotoMeasure({
    required this.photo,
    required this.scale,
    required this.a,
    required this.b,
  });

  factory PhotoMeasure.fromJson(Map<String, Object?> json) => PhotoMeasure(
    photo: PhotoKind.values.byName(json['photo']! as String),
    scale: PhotoScale.fromJson(json['scale']! as Map<String, Object?>),
    a: ImagePoint.fromJson(json['a']),
    b: ImagePoint.fromJson(json['b']),
  );

  final PhotoKind photo;
  final PhotoScale scale;
  final ImagePoint a;
  final ImagePoint b;

  Map<String, Object?> toJson() => {
    'photo': photo.name,
    'scale': scale.toJson(),
    'a': a.toJson(),
    'b': b.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is PhotoMeasure &&
      other.photo == photo &&
      other.scale == scale &&
      other.a == a &&
      other.b == b;

  @override
  int get hashCode => Object.hash(photo, scale, a, b);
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
