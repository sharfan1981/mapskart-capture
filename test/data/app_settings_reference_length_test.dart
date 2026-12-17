import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/features/settings/data/app_settings.dart';

void main() {
  test('old settings JSON gets a 1.0 m reference length', () {
    expect(AppSettings.fromJson(const {}).referenceLengthMeters, 1.0);
    final s = AppSettings.fromJson(
      const AppSettings().copyWith(referenceLengthMeters: 2).toJson(),
    );
    expect(s.referenceLengthMeters, 2);
  });
}
