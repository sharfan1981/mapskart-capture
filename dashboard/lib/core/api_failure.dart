// SocketException only; on web the network surfaces as ClientException.
import 'dart:async';
import 'dart:io' show SocketException;

import 'package:http/http.dart' show ClientException;
import 'package:mapskart_core/mapskart_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A failed call to the server. Codes: `offline`, `unauthorized`,
/// `forbidden`, `not_found`, `needs_aal2`, `stale_tree_version`, `invalid`,
/// `same_password`, `weak_password`, `server`; from the species re-check
/// also `not_configured` and `bad_key`.
class ApiFailure extends Failure {
  const ApiFailure(super.code, {super.cause});

  /// Maps an exception from the Supabase client to an [ApiFailure].
  factory ApiFailure.fromError(Object e) => switch (e) {
    ApiFailure() => e,
    SocketException() ||
    ClientException() ||
    TimeoutException() ||
    AuthRetryableFetchException() ||
    FunctionsFetchException() => ApiFailure('offline', cause: e),
    AuthException(:final code) when code == 'insufficient_aal' => ApiFailure(
      'needs_aal2',
      cause: e,
    ),
    AuthException(:final code) when code == 'same_password' => ApiFailure(
      'same_password',
      cause: e,
    ),
    AuthException(:final code) when code == 'weak_password' => ApiFailure(
      'weak_password',
      cause: e,
    ),
    AuthException() => ApiFailure('unauthorized', cause: e),
    PostgrestException(code: '42501', :final message)
        when message.contains('stale_tree_version') =>
      ApiFailure('stale_tree_version', cause: e),
    PostgrestException(code: '42501') => ApiFailure('forbidden', cause: e),
    PostgrestException(code: 'PGRST116') => ApiFailure('not_found', cause: e),
    PostgrestException(code: '22023') => ApiFailure('invalid', cause: e),
    // PGRST301/302/303: missing, invalid or expired JWT (HTTP 401).
    PostgrestException(:final code?)
        when code == '401' || code.startsWith('PGRST30') =>
      ApiFailure('unauthorized', cause: e),
    FunctionException(status: 401) => ApiFailure('unauthorized', cause: e),
    FunctionException(status: 403) => ApiFailure('forbidden', cause: e),
    FunctionException(status: 404) => ApiFailure('not_found', cause: e),
    FunctionException(status: 400) ||
    FunctionException(status: 422) => ApiFailure('invalid', cause: e),
    _ => ApiFailure('server', cause: e),
  };
}
