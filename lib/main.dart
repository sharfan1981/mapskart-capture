import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/app.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_capture/core/server/supabase_server_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final server = ServerConfig.fromEnvironment();
  if (server.isConfigured) await SupabaseServerApi.initialize(server);
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        serverConfigProvider.overrideWithValue(server),
      ],
      child: const MapskartCaptureApp(),
    ),
  );
}
