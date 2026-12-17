import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/server/server_config.dart';

void main() {
  test('unconfigured_when_url_or_key_empty', () {
    expect(const ServerConfig(url: '', anonKey: 'k').isConfigured, isFalse);
    expect(
      const ServerConfig(
        url: 'https://x.supabase.co',
        anonKey: '',
      ).isConfigured,
      isFalse,
    );
  });

  test('configured_with_both', () {
    expect(
      const ServerConfig(
        url: 'https://x.supabase.co',
        anonKey: 'k',
      ).isConfigured,
      isTrue,
    );
  });

  test('login_email_for_staff_id', () {
    expect(loginEmailFor(' AR123 '), 'ar123@staff.mapskart.com.my');
    expect(loginEmailFor('Siti@Mapskart.com'), 'siti@mapskart.com');
  });
}
