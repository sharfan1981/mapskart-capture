import 'package:mapskart_capture/features/map/data/map_keys.dart';
import 'package:mapskart_capture/features/map/domain/base_map.dart';

/// Everything a tile layer needs to draw one [BaseMap].
class TileSource {
  const TileSource({
    required this.urlTemplate,
    required this.attribution,
    this.maxZoom = 19,
  });

  /// `{z}/{x}/{y}` template, keys already filled in.
  final String urlTemplate;

  /// Copyright line the provider's terms require on screen.
  final String attribution;

  final double maxZoom;
}

/// The tile source for [map], or null when it has no tiles (offline grid)
/// or this build lacks its key. Google also needs a [googleSession].
TileSource? tileSourceFor(BaseMap map, MapKeys keys, {String? googleSession}) {
  if (!keys.supports(map)) return null;
  return switch (map) {
    BaseMap.osm => const TileSource(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      attribution: '© OpenStreetMap contributors',
    ),
    BaseMap.mapboxStreets => _mapbox('streets-v12', keys),
    BaseMap.mapboxSatellite => _mapbox('satellite-streets-v12', keys),
    BaseMap.googleRoadmap || BaseMap.googleSatellite =>
      googleSession == null
          ? null
          : TileSource(
              urlTemplate:
                  'https://tile.googleapis.com/v1/2dtiles/{z}/{x}/{y}'
                  '?session=$googleSession&key=${keys.googleMapsApiKey}',
              attribution: 'Map data ©Google',
              maxZoom: map == BaseMap.googleSatellite ? 20 : 21,
            ),
    BaseMap.offlineGrid => null,
  };
}

TileSource _mapbox(String style, MapKeys keys) => TileSource(
  urlTemplate:
      'https://api.mapbox.com/styles/v1/mapbox/$style/tiles/256/{z}/{x}/{y}@2x'
      '?access_token=${keys.mapboxAccessToken}',
  attribution: '© Mapbox © OpenStreetMap',
  maxZoom: 20,
);
