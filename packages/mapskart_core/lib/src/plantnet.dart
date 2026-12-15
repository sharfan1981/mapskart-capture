import 'package:mapskart_core/src/species_catalog.dart';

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
