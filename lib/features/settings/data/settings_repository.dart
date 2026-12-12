import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/features/settings/data/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Single write path for settings: persist, then publish.
class SettingsNotifier extends Notifier<AppSettings> {
  static const _key = 'settings.v1';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  AppSettings build() {
    final raw = _prefs.getString(_key);
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson(
        (jsonDecode(raw) as Map).cast<String, Object?>(),
      );
    } on FormatException {
      return const AppSettings();
    }
  }

  Future<void> update(AppSettings Function(AppSettings) change) async {
    final next = change(state);
    await _prefs.setString(_key, jsonEncode(next.toJson()));
    state = next;
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
