import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_dashboard/core/supabase/dashboard_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final dashboardConfigProvider = Provider<DashboardConfig>(
  (ref) => DashboardConfig.fromEnvironment(),
);

/// Sets up Supabase once at app start (restores a kept session).
Future<void> initializeSupabase(DashboardConfig config) =>
    Supabase.initialize(url: config.url, publishableKey: config.anonKey);

/// The shared client. Needs [initializeSupabase] to have run.
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);
