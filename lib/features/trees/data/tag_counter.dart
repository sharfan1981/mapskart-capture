import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The highest tag number this collector has used in each project, kept so
/// numbering never goes back (prefs key `tag.high.<projectId>`).
class TagCounter {
  TagCounter(this._prefs);

  final SharedPreferences _prefs;

  static String _key(String projectId) => 'tag.high.$projectId';

  int highWater(String projectId) => _prefs.getInt(_key(projectId)) ?? 0;

  /// Never lowers the stored value.
  Future<void> raiseTo(String projectId, int n) async {
    if (n <= highWater(projectId)) return;
    await _prefs.setInt(_key(projectId), n);
  }

  /// `{tag_prefix}{collector_code}-{NNNNN}`, e.g. `T-AR-00012`.
  static String format(Membership m, int n) =>
      '${m.tagPrefix}${m.collectorCode}-${n.toString().padLeft(5, '0')}';

  /// The number of [tag] when it is in [m]'s series, else null. Like the
  /// server's `my_tag_high_water`, the digit part is 1 to 9 digits.
  static int? numberOf(Membership m, String tag) {
    final series = '${m.tagPrefix}${m.collectorCode}-';
    if (!tag.startsWith(series)) return null;
    final digits = tag.substring(series.length);
    if (!_digits.hasMatch(digits)) return null;
    return int.parse(digits);
  }

  static final _digits = RegExp(r'^[0-9]{1,9}$');
}

final tagCounterProvider = Provider<TagCounter>(
  (ref) => TagCounter(ref.watch(sharedPreferencesProvider)),
);

/// Raises [counter] to the server's high-water mark for [projectId].
/// Best effort: on failure or timeout the local value is kept.
Future<void> refreshTagHighWater(
  TagCounter counter,
  ServerApi api,
  String projectId, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final Result<int, ServerFailure> result;
  try {
    result = await api.myTagHighWater(projectId).timeout(timeout);
  } on TimeoutException {
    return;
  }
  if (result case Ok(:final value)) await counter.raiseTo(projectId, value);
}
