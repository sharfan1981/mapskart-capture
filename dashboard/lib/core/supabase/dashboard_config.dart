/// Where the Mapskart server lives, passed at build time from
/// `config/secrets.json` (`--dart-define-from-file`). Only the public URL
/// and anon key: no map or Pl@ntNet key reaches this bundle.
class DashboardConfig {
  const DashboardConfig({required this.url, required this.anonKey});

  factory DashboardConfig.fromEnvironment() => const DashboardConfig(
    url: String.fromEnvironment('SUPABASE_URL'),
    anonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );

  final String url;

  /// The project's public (publishable or anon) key. Public by design.
  final String anonKey;

  bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
