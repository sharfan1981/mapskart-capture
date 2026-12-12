import 'dart:convert';

import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PersistFailure extends Failure {
  const PersistFailure(super.code, {super.cause});
}

/// Durable storage for tree records. One implementation today
/// (shared_preferences); swap for Drift without touching callers.
abstract interface class TreeStore {
  List<TreeRecord> readAll();
  Future<Result<void, PersistFailure>> writeAll(List<TreeRecord> records);
}

class PrefsTreeStore implements TreeStore {
  PrefsTreeStore(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'trees.v1';

  @override
  List<TreeRecord> readAll() {
    final raw = _prefs.getString(_key);
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw) as List<Object?>;
      return [
        for (final item in list)
          TreeRecord.fromJson((item! as Map).cast<String, Object?>()),
      ];
    } on FormatException {
      return const [];
    }
  }

  @override
  Future<Result<void, PersistFailure>> writeAll(
    List<TreeRecord> records,
  ) async {
    try {
      final ok = await _prefs.setString(
        _key,
        jsonEncode([for (final r in records) r.toJson()]),
      );
      return ok ? const Ok(null) : const Err(PersistFailure('write_refused'));
    } on Exception catch (e) {
      return Err(PersistFailure('write_failed', cause: e));
    }
  }
}
