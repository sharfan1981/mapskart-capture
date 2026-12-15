import 'dart:math';

/// Letters and digits that can't be mistaken for one another when read
/// aloud or copied by hand: no `0`, `O`, `1`, `l` or `I`.
const tempPasswordAlphabet =
    'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';

/// How long a temporary password is.
const tempPasswordLength = 12;

/// A fresh temporary password from [random] (by default `Random.secure()`).
/// It is shown once and never stored.
String generateTempPassword({Random? random}) {
  final r = random ?? Random.secure();
  return String.fromCharCodes([
    for (var i = 0; i < tempPasswordLength; i++)
      tempPasswordAlphabet.codeUnitAt(r.nextInt(tempPasswordAlphabet.length)),
  ]);
}
