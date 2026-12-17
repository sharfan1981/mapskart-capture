import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/features/people/people_api.dart';

void main() {
  test('is_invited_until_first_password_change_or_sync', () {
    final synced = DateTime.utc(2026, 12, 15);
    // Just invited by email: every new profile must change its password.
    expect(
      isInvited(
        email: 'mei@example.com',
        lastActive: null,
        mustChangePassword: true,
      ),
      isTrue,
    );
    // Chose a password: signed in.
    expect(
      isInvited(
        email: 'mei@example.com',
        lastActive: null,
        mustChangePassword: false,
      ),
      isFalse,
    );
    // A phone has synced: active.
    expect(
      isInvited(
        email: 'mei@example.com',
        lastActive: synced,
        mustChangePassword: true,
      ),
      isFalse,
    );
    // A staff-ID collector has no email: never "Invited".
    expect(
      isInvited(email: null, lastActive: null, mustChangePassword: true),
      isFalse,
    );
  });
}
