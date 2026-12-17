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

/// The last Pl@ntNet check on a tree: what was sent, what came back, when.
/// An empty [matches] is a real answer ("no match"), unlike an error.
class PlantNetCheck {
  const PlantNetCheck({
    required this.organs,
    required this.matches,
    required this.at,
  });

  factory PlantNetCheck.fromJson(Map<String, Object?> json) => PlantNetCheck(
    organs: [
      for (final o in json['organs'] as List<Object?>? ?? const <Object?>[])
        o! as String,
    ],
    matches: [
      for (final m in json['matches'] as List<Object?>? ?? const <Object?>[])
        if (m case {'sci': final String sci, 'score': final num score})
          SpeciesSuggestion(
            scientificName: sci,
            localName: (m as Map<String, Object?>)['local'] as String?,
            score: score.toDouble(),
          ),
    ],
    at: DateTime.parse(json['at']! as String),
  );

  final List<String> organs;
  final List<SpeciesSuggestion> matches;
  final DateTime at;

  Map<String, Object?> toJson() => {
    'organs': organs,
    'matches': [
      for (final m in matches)
        {'sci': m.scientificName, 'local': m.localName, 'score': m.score},
    ],
    'at': at.toUtc().toIso8601String(),
  };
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
