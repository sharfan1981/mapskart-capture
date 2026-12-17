import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_ui/mapskart_ui.dart';

void main() {
  test('theme_uses_package_font', () {
    final family = buildPulseTheme().textTheme.bodyMedium!.fontFamily!;
    expect(family, startsWith('packages/mapskart_ui/'));
    expect(family, endsWith('Montserrat'));
  });
}
