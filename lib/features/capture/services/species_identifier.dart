import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_core/mapskart_core.dart';

/// Why photo ID failed. Codes: `not_configured`, `offline`, `quota`,
/// `bad_key`, `domain_not_allowed`, `bad_response`, `http_<status>`; through
/// the server also `session_expired`, `upstream`, `invalid`, `server`.
class IdentifyFailure extends Failure {
  const IdentifyFailure(super.code, {super.cause});
}

/// One suggestion from photo identification. [score] is 0–1.
class SpeciesSuggestion {
  const SpeciesSuggestion({
    required this.scientificName,
    required this.score,
    this.localName,
  });
  final String scientificName;
  final String? localName;
  final double score;
}

/// Identifies a species from a leaf photo.
abstract interface class SpeciesIdentifier {
  Future<Result<List<SpeciesSuggestion>, IdentifyFailure>> identifyLeaf(
    Uint8List jpeg,
  );
}

/// The Pl@ntNet project, from `PLANTNET_PROJECT` at build time.
const _plantNetProject = String.fromEnvironment(
  'PLANTNET_PROJECT',
  defaultValue: PlantNetIdentifier.defaultProject,
);

/// Up to three suggestions from a Pl@ntNet `/v2/identify` answer. Names in
/// the offline species list win over Pl@ntNet's common names.
List<SpeciesSuggestion> parsePlantNetResults(Map<String, Object?> json) {
  final results = json['results'] as List<Object?>? ?? const [];
  return [
    for (final raw in results.take(3))
      if (raw case {
        'score': final num score,
        'species': {'scientificNameWithoutAuthor': final String name},
      })
        SpeciesSuggestion(
          scientificName: name,
          score: score.toDouble(),
          localName: localNameFor(name) ?? _commonName(raw),
        ),
  ];
}

String? _commonName(Object? raw) {
  if (raw case {'species': {'commonNames': [final String first, ...]}}) {
    return first;
  }
  return null;
}

/// Pl@ntNet through the `plantnet_identify` Edge Function: the key stays on
/// the server. Used when the build has a server.
class ServerPlantNetIdentifier implements SpeciesIdentifier {
  ServerPlantNetIdentifier(this._api, {this.project = _plantNetProject});

  final ServerApi _api;
  final String project;

  @override
  Future<Result<List<SpeciesSuggestion>, IdentifyFailure>> identifyLeaf(
    Uint8List jpeg,
  ) async {
    final result = await _api.plantnetIdentify([
      (jpeg: jpeg, organ: 'leaf'),
    ], project: project);
    switch (result) {
      case Ok(:final value):
        try {
          return Ok(parsePlantNetResults(value));
        } on Object catch (e) {
          return Err(IdentifyFailure('bad_response', cause: e));
        }
      case Err(:final failure):
        return Err(IdentifyFailure(failure.code, cause: failure.cause));
    }
  }
}

/// Pl@ntNet identification API (https://my.plantnet.org), called directly.
/// Only for builds without a server: needs a key passed at build time with
/// `--dart-define=PLANTNET_API_KEY=...`.
class PlantNetIdentifier implements SpeciesIdentifier {
  PlantNetIdentifier(
    this._apiKey, {
    this.project = _plantNetProject,
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// Malesia flora (Malaysia, Indonesia, Philippines…). Override with
  /// `PLANTNET_PROJECT`, e.g. `all` for the whole world.
  static const defaultProject = 'k-malesia';

  final String _apiKey;
  final String project;
  final http.Client _client;

  @override
  Future<Result<List<SpeciesSuggestion>, IdentifyFailure>> identifyLeaf(
    Uint8List jpeg,
  ) async {
    if (_apiKey.isEmpty) return const Err(IdentifyFailure('not_configured'));
    final uri = Uri.https('my-api.plantnet.org', '/v2/identify/$project', {
      'api-key': _apiKey,
      'lang': 'en',
      'nb-results': '3',
    });
    final request = http.MultipartRequest('POST', uri)
      ..fields['organs'] = 'leaf'
      ..files.add(
        http.MultipartFile.fromBytes('images', jpeg, filename: 'leaf.jpg'),
      );
    try {
      final response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 30)),
      );
      return switch (response.statusCode) {
        200 => Ok(_parse(response.body)),
        404 => const Ok([]), // Pl@ntNet: "Species not found"
        401 => const Err(IdentifyFailure('bad_key')),
        // Web only: this site's domain isn't on the key's authorised list.
        403 => const Err(IdentifyFailure('domain_not_allowed')),
        429 => const Err(IdentifyFailure('quota')),
        final code => Err(IdentifyFailure('http_$code')),
      };
    } on FormatException catch (e) {
      return Err(IdentifyFailure('bad_response', cause: e));
    } on Exception catch (e) {
      return Err(IdentifyFailure('offline', cause: e));
    }
  }

  static List<SpeciesSuggestion> _parse(String body) =>
      parsePlantNetResults((jsonDecode(body) as Map).cast<String, Object?>());
}

/// The Pl@ntNet key a build may hold: [plantNetKey] only when there is no
/// [supabaseUrl]. A build with a server never holds the key, even when
/// `secrets.json` still has it. [_directPlantNetKey] is the same rule.
String directPlantNetKey({
  required String supabaseUrl,
  required String plantNetKey,
}) => supabaseUrl.isEmpty ? plantNetKey : '';

/// [directPlantNetKey] as a compile-time constant, so a build with
/// `SUPABASE_URL` does not compile the key in. The only place that reads
/// `PLANTNET_API_KEY`.
const _directPlantNetKey = String.fromEnvironment('SUPABASE_URL') == ''
    ? String.fromEnvironment('PLANTNET_API_KEY')
    : '';

/// Through the server when the build has one; else Pl@ntNet directly.
final speciesIdentifierProvider = Provider<SpeciesIdentifier>(
  (ref) => ref.watch(serverConfigProvider).isConfigured
      ? ServerPlantNetIdentifier(ref.watch(serverApiProvider))
      : PlantNetIdentifier(_directPlantNetKey),
);
