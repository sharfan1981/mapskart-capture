import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mapskart_capture/features/map/data/google_tile_session.dart';
import 'package:mapskart_capture/features/settings/data/app_settings.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_ui/mapskart_ui.dart';

void main() {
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
