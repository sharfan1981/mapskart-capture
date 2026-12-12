import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/features/map/data/map_keys.dart';
import 'package:mapskart_capture/features/map/domain/base_map.dart';

extension BaseMapLabels on AppLocalizations {
  String baseMapLabel(BaseMap map) => switch (map) {
    BaseMap.osm => baseMapOsm,
    BaseMap.mapboxStreets => baseMapMapboxStreets,
    BaseMap.mapboxSatellite => baseMapMapboxSatellite,
    BaseMap.googleRoadmap => baseMapGoogleRoadmap,
    BaseMap.googleSatellite => baseMapGoogleSatellite,
    BaseMap.offlineGrid => baseMapOfflineGrid,
  };

  /// One-line note under a map choice: what it needs.
  String baseMapDetail(BaseMap map, MapKeys keys) {
    if (!keys.supports(map)) {
      return map.provider == MapProvider.google
          ? baseMapNeedsGoogleKey
          : baseMapNeedsMapboxToken;
    }
    return map == BaseMap.offlineGrid ? baseMapNoSignal : baseMapNeedsSignal;
  }
}
