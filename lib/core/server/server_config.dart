import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where the Mapskart server lives, passed at build time from
/// `config/secrets.json` (`--dart-define-from-file`). Empty means
/// "not configured": the app keeps its stub sign-in and local-only sync.
class ServerConfig {
  const ServerConfig({required this.url, required this.anonKey});

  factory ServerConfig.fromEnvironment() => const ServerConfig(
    url: String.fromEnvironment('SUPABASE_URL'),
    anonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );

  final String url;

  /// The project's public (publishable or anon) key. Public by design.
  final String anonKey;

  bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}

final serverConfigProvider = Provider<ServerConfig>(
  (ref) => ServerConfig.fromEnvironment(),
);

/// Staff ID → login email. Input with `@` is used as the email; anything
/// else signs in as `{staffId}@staff.mapskart.com.my`. Both lower-cased and
/// trimmed.
String loginEmailFor(String staffIdOrEmail) {
  final id = staffIdOrEmail.trim().toLowerCase();
  return id.contains('@') ? id : '$id@staff.mapskart.com.my';
}
