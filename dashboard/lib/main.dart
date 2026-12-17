import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_dashboard/app.dart';
import 'package:mapskart_dashboard/core/supabase/dashboard_config.dart';
import 'package:mapskart_dashboard/core/supabase/supabase_client_provider.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = DashboardConfig.fromEnvironment();
  if (config.isConfigured) await initializeSupabase(config);
  runApp(
    ProviderScope(
      overrides: [dashboardConfigProvider.overrideWithValue(config)],
      child: const DashboardApp(),
    ),
  );
}
