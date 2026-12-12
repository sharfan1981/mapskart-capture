import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/features/trees/domain/species_catalog.dart';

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

/// Pl@ntNet identification API (https://my.plantnet.org). Needs signal and
/// a key, passed at build time from `config/secrets.json` with
/// `--dart-define-from-file=config/secrets.json`.
class PlantNetIdentifier implements SpeciesIdentifier {
  PlantNetIdentifier(
    this._apiKey, {
    this.project = const String.fromEnvironment(
      'PLANTNET_PROJECT',
      defaultValue: defaultProject,
    ),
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

  static List<SpeciesSuggestion> _parse(String body) {
    final json = (jsonDecode(body) as Map).cast<String, Object?>();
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

  static String? _commonName(Object? raw) {
    if (raw case {'species': {'commonNames': [final String first, ...]}}) {
      return first;
    }
    return null;
  }
}

final speciesIdentifierProvider = Provider<SpeciesIdentifier>(
  (ref) => PlantNetIdentifier(const String.fromEnvironment('PLANTNET_API_KEY')),
);
