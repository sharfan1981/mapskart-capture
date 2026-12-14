import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_capture/features/capture/services/species_identifier.dart';
import 'package:mapskart_core/mapskart_core.dart';

import '../helpers/fake_server_api.dart';

/// The same canned /v2/identify answer as `plantnet_identifier_test.dart`.
const _body = '''
{
  "results": [
    {"score": 0.62,
     "species": {"scientificNameWithoutAuthor": "Pterocarpus indicus",
                 "commonNames": ["Narra", "Burmese rosewood"]}},
    {"score": 0.18,
     "species": {"scientificNameWithoutAuthor": "Unknownia exampleii",
                 "commonNames": ["Example tree"]}},
    {"score": 0.07,
     "species": {"scientificNameWithoutAuthor": "Samanea saman",
                 "commonNames": []}}
  ],
  "remainingIdentificationRequests": 497
}
''';

final _jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);

void main() {
  late FakeServerApi api;
  setUp(() => api = FakeServerApi());

  test('parses_suggestions_from_proxy', () async {
    api.plantnetResult = (jsonDecode(_body) as Map).cast<String, Object?>();
    final id = ServerPlantNetIdentifier(api);

    final result = await id.identifyLeaf(_jpeg);

    final list = (result as Ok<List<SpeciesSuggestion>, IdentifyFailure>).value;
    expect(list.map((s) => s.scientificName), [
      'Pterocarpus indicus',
      'Unknownia exampleii',
      'Samanea saman',
    ]);
    expect(list[0].score, 0.62);
    expect(list[0].localName, 'Angsana'); // from the offline list
    expect(list[1].localName, 'Example tree'); // Pl@ntNet common name
    expect(list[2].localName, 'Hujan-hujan · Rain tree');

    // One leaf image, sent with the PlantNet project.
    final (method, args) = api.calls.single;
    expect(method, 'plantnetIdentify');
    final images = args[0]! as List<({Uint8List jpeg, String organ})>;
    expect(images.single.jpeg, _jpeg);
    expect(images.single.organ, 'leaf');
    expect(args[1], 'k-malesia');
  });

  test('empty_results_is_no_match', () async {
    api.plantnetResult = {'results': <Object?>[]};
    final result = await ServerPlantNetIdentifier(api).identifyLeaf(_jpeg);
    expect(
      (result as Ok<List<SpeciesSuggestion>, IdentifyFailure>).value,
      isEmpty,
    );
  });

  test('bad_key_passes_through', () async {
    api.failNext('plantnetIdentify', const ServerFailure('bad_key'));
    final result = await ServerPlantNetIdentifier(api).identifyLeaf(_jpeg);
    expect((result as Err).failure.code, 'bad_key');
  });

  test('offline_maps_to_identify_failure', () async {
    api.failNext('plantnetIdentify', const ServerFailure('offline'));
    final result = await ServerPlantNetIdentifier(api).identifyLeaf(_jpeg);
    final failure =
        (result as Err<List<SpeciesSuggestion>, IdentifyFailure>).failure;
    expect(failure, isA<IdentifyFailure>());
    expect(failure.code, 'offline');
  });

  test('not_configured_maps_to_not_configured', () async {
    api.failNext('plantnetIdentify', const ServerFailure('not_configured'));
    final result = await ServerPlantNetIdentifier(api).identifyLeaf(_jpeg);
    expect((result as Err).failure.code, 'not_configured');
  });

  test('quota_passes_through', () async {
    api.failNext('plantnetIdentify', const ServerFailure('quota'));
    final result = await ServerPlantNetIdentifier(api).identifyLeaf(_jpeg);
    expect((result as Err).failure.code, 'quota');
  });

  test('provider_uses_the_server_when_configured', () {
    final configured = ProviderContainer(
      overrides: [
        serverConfigProvider.overrideWithValue(
          const ServerConfig(url: 'https://x.supabase.co', anonKey: 'anon'),
        ),
        serverApiProvider.overrideWithValue(api),
      ],
    );
    addTearDown(configured.dispose);
    expect(
      configured.read(speciesIdentifierProvider),
      isA<ServerPlantNetIdentifier>(),
    );

    final unconfigured = ProviderContainer(
      overrides: [
        serverConfigProvider.overrideWithValue(
          const ServerConfig(url: '', anonKey: ''),
        ),
      ],
    );
    addTearDown(unconfigured.dispose);
    expect(
      unconfigured.read(speciesIdentifierProvider),
      isA<PlantNetIdentifier>(),
    );
  });

  test('plantnet_key_only_in_builds_without_a_server', () {
    expect(directPlantNetKey(supabaseUrl: '', plantNetKey: 'k'), 'k');
    expect(
      directPlantNetKey(supabaseUrl: 'https://x.supabase.co', plantNetKey: 'k'),
      '',
    );
  });
}
