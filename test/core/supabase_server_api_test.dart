import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:mapskart_capture/core/server/supabase_server_api.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  String code(Object e) => mapServerError(e).code;

  test('network_errors_map_to_offline', () {
    expect(code(const SocketException('no route')), 'offline');
    expect(code(ClientException('failed')), 'offline');
    expect(code(TimeoutException('slow')), 'offline');
    expect(code(AuthRetryableFetchException()), 'offline');
  });

  test('expired_session_errors_map_to_session_expired', () {
    expect(code(AuthSessionMissingException()), 'session_expired');
    expect(
      code(
        const AuthApiException(
          'gone',
          statusCode: '400',
          code: 'refresh_token_not_found',
        ),
      ),
      'session_expired',
    );
    expect(
      code(const AuthApiException('jwt', statusCode: '401')),
      'session_expired',
    );
    expect(
      code(const PostgrestException(message: 'jwt', code: 'PGRST303')),
      'session_expired',
    );
  });

  test('auth_400_maps_to_invalid_credentials', () {
    expect(
      code(
        const AuthApiException(
          'Invalid login credentials',
          statusCode: '400',
          code: 'invalid_credentials',
        ),
      ),
      'invalid_credentials',
    );
  });

  test('postgrest_codes_map_to_not_member_and_invalid', () {
    expect(
      code(const PostgrestException(message: 'not_member', code: '42501')),
      'not_member',
    );
    expect(
      code(const PostgrestException(message: 'invalid', code: '22023')),
      'invalid',
    );
  });

  test('plantnet_function_errors_map_to_codes', () {
    expect(code(const FunctionsFetchException(details: 'no route')), 'offline');
    expect(
      code(const FunctionsHttpException(status: 401, details: 'jwt')),
      'session_expired',
    );
    expect(
      code(
        const FunctionsHttpException(
          status: 503,
          details: {'error': 'not_configured'},
        ),
      ),
      'not_configured',
    );
    expect(
      code(
        const FunctionsHttpException(status: 429, details: <String, Object?>{}),
      ),
      'quota',
    );
    expect(
      code(
        const FunctionsHttpException(
          status: 400,
          details: {'error': 'invalid'},
        ),
      ),
      'invalid',
    );
    expect(
      code(
        const FunctionsHttpException(
          status: 502,
          details: {'error': 'upstream'},
        ),
      ),
      'upstream',
    );
    expect(
      code(
        const FunctionsHttpException(status: 500, details: <String, Object?>{}),
      ),
      'server',
    );
  });

  test('plantnet_function_404_is_a_failure_not_no_match', () {
    // The function answers no match as 200 {results: []}. A 404 means the
    // function isn't deployed.
    expect(
      code(
        const FunctionsHttpException(status: 404, details: <String, Object?>{}),
      ),
      'not_configured',
    );
  });

  test('plantnet_rejected_key_is_bad_key', () {
    expect(
      code(
        const FunctionsHttpException(
          status: 502,
          details: {'error': 'bad_key'},
        ),
      ),
      'bad_key',
    );
  });

  test('anything_else_maps_to_server_with_cause', () {
    final e = StateError('boom');
    final f = mapServerError(e);
    expect(f.code, 'server');
    expect(f.cause, same(e));
  });

  test('profile_with_null_display_name_falls_back_to_staff_id', () {
    final p = profileFromRow({
      'id': 'u1',
      'display_name': null,
      'staff_id': 'AR123',
      'must_change_password': true,
    });
    expect(p.userId, 'u1');
    expect(p.displayName, 'AR123');
    expect(p.staffId, 'AR123');
    expect(p.mustChangePassword, isTrue);
  });

  test('profile_with_no_name_or_staff_id_gets_empty_name', () {
    final p = profileFromRow({
      'id': 'u1',
      'display_name': null,
      'staff_id': null,
      'must_change_password': false,
    });
    expect(p.displayName, '');
    expect(p.staffId, isNull);
  });
}
