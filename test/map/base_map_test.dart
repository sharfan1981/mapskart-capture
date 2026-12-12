import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/features/map/data/google_tile_session.dart';
import 'package:mapskart_capture/features/map/data/map_keys.dart';
import 'package:mapskart_capture/features/map/data/tile_source.dart';
import 'package:mapskart_capture/features/map/domain/base_map.dart';
import 'package:mapskart_capture/features/settings/data/app_settings.dart';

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

  group('GoogleTileSessions', () {
    test('posts the map type and returns the session token', () async {
      late http.Request sent;
      final sessions = GoogleTileSessions(
        'g-test',
        client: MockClient((req) async {
          sent = req;
          return http.Response('{"session":"abc","expiry":"1"}', 200);
        }),
      );
      final result = await sessions.create(GoogleMapType.satellite);

      expect((result as Ok).value, 'abc');
      expect(
        sent.url.toString(),
        'https://tile.googleapis.com/v1/createSession?key=g-test',
      );
      final body = jsonDecode(sent.body) as Map;
      expect(body['mapType'], 'satellite');
      expect(body['layerTypes'], ['layerRoadmap']);
    });

    test('maps failures to stable codes', () async {
      Future<String> codeFor(Future<http.Response> Function() reply) async {
        final s = GoogleTileSessions('k', client: MockClient((_) => reply()));
        return ((await s.create(GoogleMapType.roadmap)) as Err).failure.code;
      }

      expect(await codeFor(() async => http.Response('{}', 403)), 'bad_key');
      expect(await codeFor(() async => http.Response('{}', 500)), 'http_500');
      expect(
        await codeFor(() async => http.Response('{}', 200)),
        'bad_response',
      );
      expect(
        await codeFor(() async => throw http.ClientException('x')),
        'offline',
      );
    });

    test('no key: no network call', () async {
      var called = false;
      final s = GoogleTileSessions(
        '',
        client: MockClient((_) async {
          called = true;
          return http.Response('{}', 200);
        }),
      );
      final result = await s.create(GoogleMapType.roadmap);
      expect(called, isFalse);
      expect((result as Err).failure.code, 'not_configured');
    });
  });

  test('base map choice survives a save and reload', () {
    const s = AppSettings(baseMap: BaseMap.mapboxSatellite);
    final back = AppSettings.fromJson(
      (jsonDecode(jsonEncode(s.toJson())) as Map).cast<String, Object?>(),
    );
    expect(back.baseMap, BaseMap.mapboxSatellite);
    expect(AppSettings.fromJson(const {}).baseMap, BaseMap.osm);
  });
}
