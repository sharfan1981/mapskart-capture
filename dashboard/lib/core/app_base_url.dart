/// The dashboard's own address: [uri] without its query or fragment, e.g.
/// `https://u.github.io/mapskart-capture/dashboard/` on Pages or
/// `http://localhost:8080/` locally. Null when [uri] is not http(s).
///
/// Auth emails link back here, so it must keep the base-href path: the
/// Supabase redirect allow-list matches the full URL.
String? appBaseUrl(Uri uri) {
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  final path = uri.path.endsWith('/')
      ? uri.path
      : uri.path.substring(0, uri.path.lastIndexOf('/') + 1);
  return '${uri.origin}${path.isEmpty ? '/' : path}';
}
