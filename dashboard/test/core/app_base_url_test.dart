import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/core/app_base_url.dart';

void main() {
  test('pages_url_keeps_base_path_and_drops_route', () {
    expect(
      appBaseUrl(
        Uri.parse('https://u.github.io/mapskart-capture/dashboard/#/trees?x=1'),
      ),
      'https://u.github.io/mapskart-capture/dashboard/',
    );
    expect(
      appBaseUrl(
        Uri.parse('https://u.github.io/mapskart-capture/dashboard/?code=1#/a'),
      ),
      'https://u.github.io/mapskart-capture/dashboard/',
    );
  });

  test('localhost_url_has_port_and_root_path', () {
    expect(
      appBaseUrl(Uri.parse('http://localhost:8080/#/set-password?x')),
      'http://localhost:8080/',
    );
    expect(
      appBaseUrl(Uri.parse('http://localhost:8080')),
      'http://localhost:8080/',
    );
  });

  test('non_http_is_null', () {
    expect(appBaseUrl(Uri.parse('file:///tmp/x')), isNull);
  });
}
