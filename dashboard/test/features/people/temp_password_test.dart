import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/features/people/temp_password.dart';

void main() {
  test('temp_password_alphabet_and_length', () {
    final seen = <String>{};
    for (var i = 0; i < 2000; i++) {
      final pw = generateTempPassword();
      expect(pw, hasLength(12));
      for (final c in pw.split('')) {
        expect(tempPasswordAlphabet, contains(c), reason: pw);
        expect('0O1lI', isNot(contains(c)), reason: pw);
      }
      seen.add(pw);
    }
    // Random enough that 2,000 draws never repeat.
    expect(seen, hasLength(2000));
    // The alphabet itself has no look-alikes and no repeats.
    for (final c in '0O1lI'.split('')) {
      expect(tempPasswordAlphabet, isNot(contains(c)));
    }
    expect(
      tempPasswordAlphabet.split('').toSet(),
      hasLength(tempPasswordAlphabet.length),
    );
  });

  test('temp_password_uses_the_given_random', () {
    expect(
      generateTempPassword(random: Random(7)),
      generateTempPassword(random: Random(7)),
    );
  });
}
