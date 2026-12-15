import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/features/people/supabase_people_api.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('admin_users_errors_map_to_codes', () {
    String code(int status, [Object? details]) =>
        SupabasePeopleApi.adminUsersFailure(
          FunctionException(status: status, details: details),
        ).code;

    for (final c in [
      'staff_id_taken',
      'email_taken',
      'already_member',
      'collector_code_conflict',
    ]) {
      expect(code(409, {'error': c}), c);
    }
    expect(code(409, {'error': 'something_new'}), 'server');
    expect(code(403, {'error': 'needs_aal2'}), 'needs_aal2');
    expect(code(403, {'error': 'forbidden'}), 'forbidden');
    expect(code(401, {'error': 'unauthorized'}), 'unauthorized');
    expect(code(400, {'error': 'invalid'}), 'invalid');
    expect(code(404, {'error': 'not_found'}), 'not_found');
    expect(code(500, {'error': 'failed'}), 'server');
    expect(code(502, {'error': 'upstream'}), 'server');
  });

  test('reset_flag_failed_is_told_apart', () {
    bool flagFailed(int status, Object? details) =>
        SupabasePeopleApi.isFlagFailed(
          FunctionException(status: status, details: details),
        );
    expect(flagFailed(500, {'error': 'flag_failed'}), isTrue);
    expect(flagFailed(500, {'error': 'failed'}), isFalse);
    expect(flagFailed(403, {'error': 'flag_failed'}), isFalse);
    expect(flagFailed(500, 'flag_failed'), isFalse);
  });
}
