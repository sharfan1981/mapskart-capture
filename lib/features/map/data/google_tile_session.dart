import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:http/http.dart' as http;
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/features/map/data/map_keys.dart';

/// Why a map could not be set up. Codes: `not_configured`, `bad_key`,
/// `offline`, `http_<status>`, `bad_response`.
final class MapFailure extends Failure {
  const MapFailure(super.code, {super.cause});
}

/// Google Map Tiles API image types.
enum GoogleMapType { roadmap, satellite }

/// Starts a Google Map Tiles API session; every tile URL carries its token.
/// https://developers.google.com/maps/documentation/tile/session_tokens
class GoogleTileSessions {
  GoogleTileSessions(this._apiKey, {http.Client? client})
    : _client = client ?? http.Client();

  final String _apiKey;
  final http.Client _client;

  Future<Result<String, MapFailure>> create(GoogleMapType type) async {
    if (_apiKey.isEmpty) return const Err(MapFailure('not_configured'));
    try {
      final response = await _client.post(
        Uri.https('tile.googleapis.com', '/v1/createSession', {'key': _apiKey}),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'mapType': type.name,
          'language': 'en-US',
          'region': 'MY',
          if (type == GoogleMapType.satellite) 'layerTypes': ['layerRoadmap'],
        }),
      );
      return switch (response.statusCode) {
        200 => _parse(response.body),
        400 || 401 || 403 => Err(MapFailure('bad_key', cause: response.body)),
        final code => Err(MapFailure('http_$code')),
      };
    } on http.ClientException catch (e) {
      return Err(MapFailure('offline', cause: e));
    }
  }

  Result<String, MapFailure> _parse(String body) {
    try {
      final json = (jsonDecode(body) as Map).cast<String, Object?>();
      return switch (json['session']) {
        final String s when s.isNotEmpty => Ok(s),
        _ => const Err(MapFailure('bad_response')),
      };
    } on FormatException catch (e) {
      return Err(MapFailure('bad_response', cause: e));
    }
  }
}

final googleTileSessionsProvider = Provider<GoogleTileSessions>(
  (ref) => GoogleTileSessions(ref.watch(mapKeysProvider).googleMapsApiKey),
);

/// One session per image type for the app run (sessions last ~2 weeks).
final FutureProviderFamily<Result<String, MapFailure>, GoogleMapType>
googleTileSessionProvider = FutureProvider.family(
  (ref, type) => ref.watch(googleTileSessionsProvider).create(type),
);
