import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('api_failure_maps_stale_version', () {
    final f = ApiFailure.fromError(
      const PostgrestException(message: 'stale_tree_version', code: '42501'),
    );
    expect(f.code, 'stale_tree_version');
  });

  test('api_failure_maps_rls_denial_to_forbidden', () {
    final f = ApiFailure.fromError(
      const PostgrestException(
        message: 'new row violates row-level security policy',
        code: '42501',
      ),
    );
    expect(f.code, 'forbidden');
  });

  test('api_failure_maps_other_errors', () {
    expect(
      ApiFailure.fromError(
        const PostgrestException(message: 'none', code: 'PGRST116'),
      ).code,
      'not_found',
    );
    expect(
      ApiFailure.fromError(const AuthException('x', statusCode: '401')).code,
      'unauthorized',
    );
    expect(ApiFailure.fromError(StateError('boom')).code, 'server');
  });
}
