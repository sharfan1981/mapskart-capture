import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/features/capture/services/species_identifier.dart';

/// Trimmed from a real /v2/identify response (2026-12, API version 7.5).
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

PlantNetIdentifier _client(
  Future<http.Response> Function(http.Request) handler, {
  String key = 'test-key',
}) => PlantNetIdentifier(key, client: MockClient(handler));

void main() {
  test('sends a leaf photo to the Malesia flora with the key', () async {
    late http.Request sent;
    final id = _client((req) async {
      sent = req;
      return http.Response(_body, 200);
    });
    await id.identifyLeaf(_jpeg);

    expect(sent.method, 'POST');
    expect(sent.url.host, 'my-api.plantnet.org');
    expect(sent.url.path, '/v2/identify/k-malesia');
    expect(sent.url.queryParameters['api-key'], 'test-key');
    expect(sent.headers['content-type'], startsWith('multipart/form-data'));
    final body = latin1.decode(sent.bodyBytes);
    expect(body, contains('name="organs"'));
    expect(body, contains('leaf'));
    expect(body, contains('name="images"; filename="leaf.jpg"'));
  });

  test(
    'parses suggestions; offline list names win over common names',
    () async {
      final id = _client((_) async => http.Response(_body, 200));
      final result = await id.identifyLeaf(_jpeg);
      final list =
          (result as Ok<List<SpeciesSuggestion>, IdentifyFailure>).value;
      expect(list.map((s) => s.scientificName), [
        'Pterocarpus indicus',
        'Unknownia exampleii',
        'Samanea saman',
      ]);
      expect(list[0].score, 0.62);
      expect(list[0].localName, 'Angsana'); // from the offline list
      expect(list[1].localName, 'Example tree'); // Pl@ntNet common name
      expect(list[2].localName, 'Hujan-hujan · Rain tree');
    },
  );

  test('maps API errors to stable codes', () async {
    Future<String?> codeFor(int status) async {
      final id = _client((_) async => http.Response('{}', status));
      return switch (await id.identifyLeaf(_jpeg)) {
        Ok() => null,
        Err(:final failure) => failure.code,
      };
    }

    expect(await codeFor(401), 'bad_key');
    expect(await codeFor(403), 'domain_not_allowed');
    expect(await codeFor(429), 'quota');
    expect(await codeFor(500), 'http_500');
    expect(await codeFor(404), isNull, reason: '404 = no match, not an error');
  });

  test('no key: fails fast without calling the network', () async {
    var called = false;
    final id = _client((_) async {
      called = true;
      return http.Response(_body, 200);
    }, key: '');
    final result = await id.identifyLeaf(_jpeg);
    expect(called, isFalse);
    expect((result as Err).failure.code, 'not_configured');
  });

  test('a network error reads as offline', () async {
    final id = _client((_) async => throw http.ClientException('no route'));
    final result = await id.identifyLeaf(_jpeg);
    expect((result as Err).failure.code, 'offline');
  });
}
