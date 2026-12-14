import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// This install's id, made once and kept under prefs `install.id`. Sent as
/// the device name with every sync item.
String installIdOf(SharedPreferences prefs) {
  const key = 'install.id';
  final existing = prefs.getString(key);
  if (existing != null && existing.isNotEmpty) return existing;
  final id = const Uuid().v4();
  unawaited(prefs.setString(key, id));
  return id;
}

final installIdProvider = Provider<String>(
  (ref) => installIdOf(ref.watch(sharedPreferencesProvider)),
);

/// The build's version (`--dart-define=APP_VERSION=...`); null when unset.
String? get appVersion {
  const v = String.fromEnvironment('APP_VERSION');
  return v.isEmpty ? null : v;
}
