import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_ui/mapskart_ui.dart';

// The '' values look redundant to the analyzer (no --dart-define at analysis
// time) but keep these tests independent of keys a build may be given.
// ignore_for_file: avoid_redundant_argument_values

const _noKeys = MapKeys(mapboxAccessToken: '', googleMapsApiKey: '');
const _allKeys = MapKeys(
  mapboxAccessToken: 'pk.test',
  googleMapsApiKey: 'g-test',
);

void main() {
  group('MapKeys.supports', () {
    test('OSM and the offline grid never need a key', () {
      expect(_noKeys.supports(BaseMap.osm), isTrue);
      expect(_noKeys.supports(BaseMap.offlineGrid), isTrue);
    });

    test('Mapbox and Google need their own key', () {
      for (final m in [
        BaseMap.mapboxStreets,
        BaseMap.mapboxSatellite,
        BaseMap.googleRoadmap,
        BaseMap.googleSatellite,
      ]) {
        expect(_noKeys.supports(m), isFalse, reason: m.name);
        expect(_allKeys.supports(m), isTrue, reason: m.name);
      }
      const mapboxOnly = MapKeys(
        mapboxAccessToken: 'pk.test',
        googleMapsApiKey: '',
      );
      expect(mapboxOnly.supports(BaseMap.mapboxStreets), isTrue);
      expect(mapboxOnly.supports(BaseMap.googleRoadmap), isFalse);
    });
  });

  group('tileSourceFor', () {
    test('OSM uses the standard tile server and credits contributors', () {
      final s = tileSourceFor(BaseMap.osm, _noKeys)!;
      expect(s.urlTemplate, 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
      expect(s.attribution, contains('OpenStreetMap'));
    });

    test('Mapbox styles carry the token', () {
      final streets = tileSourceFor(BaseMap.mapboxStreets, _allKeys)!;
      final sat = tileSourceFor(BaseMap.mapboxSatellite, _allKeys)!;
      expect(streets.urlTemplate, contains('/mapbox/streets-v12/'));
      expect(sat.urlTemplate, contains('/mapbox/satellite-streets-v12/'));
      expect(streets.urlTemplate, endsWith('access_token=pk.test'));
      expect(streets.attribution, contains('Mapbox'));
    });

    test('Google needs a session as well as the key', () {
      expect(tileSourceFor(BaseMap.googleRoadmap, _allKeys), isNull);
      final s = tileSourceFor(
        BaseMap.googleRoadmap,
        _allKeys,
        googleSession: 'S1',
      )!;
      expect(
        s.urlTemplate,
        'https://tile.googleapis.com/v1/2dtiles/{z}/{x}/{y}?session=S1&key=g-test',
      );
      expect(s.attribution, contains('Google'));
    });

    test('no source without a key, or for the offline grid', () {
      expect(tileSourceFor(BaseMap.mapboxStreets, _noKeys), isNull);
      expect(tileSourceFor(BaseMap.offlineGrid, _allKeys), isNull);
    });
  });
}
