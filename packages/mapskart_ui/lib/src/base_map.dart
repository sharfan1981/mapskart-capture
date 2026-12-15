/// Which background the tree map draws under the pins.
enum BaseMap {
  /// OpenStreetMap standard tiles. Free, no key; needs signal.
  osm(MapProvider.osm),

  /// Mapbox Streets. Needs a Mapbox access token.
  mapboxStreets(MapProvider.mapbox),

  /// Mapbox satellite imagery with streets. Needs a Mapbox access token.
  mapboxSatellite(MapProvider.mapbox),

  /// Google road map (Map Tiles API). Needs a Google Maps Platform key.
  googleRoadmap(MapProvider.google),

  /// Google satellite imagery (Map Tiles API). Needs a Google key.
  googleSatellite(MapProvider.google),

  /// No tiles: a plain grid fitted to the trees. Works with no signal.
  offlineGrid(MapProvider.none);

  const BaseMap(this.provider);

  final MapProvider provider;
}

/// Who serves the tiles, and so which key a [BaseMap] needs.
enum MapProvider { osm, mapbox, google, none }
