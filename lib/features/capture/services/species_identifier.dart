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

/// Pl@ntNet identification API. Needs a key, passed at build time with
/// `--dart-define=PLANTNET_API_KEY=...`; needs signal.
class PlantNetIdentifier implements SpeciesIdentifier {
  PlantNetIdentifier(this._apiKey, [http.Client? client])
    : _client = client ?? http.Client();
  final String _apiKey;
  final http.Client _client;

  @override
  Future<Result<List<SpeciesSuggestion>, IdentifyFailure>> identifyLeaf(
    Uint8List jpeg,
  ) async {
    if (_apiKey.isEmpty) return const Err(IdentifyFailure('not_configured'));
    final uri = Uri.https('my-api.plantnet.org', '/v2/identify/all', {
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
      if (response.statusCode == 404) return const Ok([]);
      if (response.statusCode != 200) {
        return Err(IdentifyFailure('http_${response.statusCode}'));
      }
      return Ok(_parse(response.body));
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
