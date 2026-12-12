import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/features/map/domain/base_map.dart';

/// Map provider keys, passed at build time from `config/secrets.json`
/// (`--dart-define-from-file`). Empty means "not configured".
class MapKeys {
  const MapKeys({
    this.mapboxAccessToken = const String.fromEnvironment(
      'MAPBOX_ACCESS_TOKEN',
    ),
    this.googleMapsApiKey = const String.fromEnvironment('GOOGLE_MAPS_API_KEY'),
  });

  final String mapboxAccessToken;
  final String googleMapsApiKey;

  /// True when [map] can be drawn with the keys this build has.
  bool supports(BaseMap map) => switch (map.provider) {
    MapProvider.osm || MapProvider.none => true,
    MapProvider.mapbox => mapboxAccessToken.isNotEmpty,
    MapProvider.google => googleMapsApiKey.isNotEmpty,
  };
}

final mapKeysProvider = Provider<MapKeys>((ref) => const MapKeys());
