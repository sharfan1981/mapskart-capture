import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/app.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const MapskartCaptureApp(),
    ),
  );
}
