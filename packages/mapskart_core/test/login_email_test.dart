import 'package:mapskart_core/mapskart_core.dart';
import 'package:test/test.dart';

void main() {
  test('login_email_for_staff_id', () {
    expect(loginEmailFor(' AR123 '), 'ar123@staff.mapskart.com.my');
    expect(loginEmailFor('Siti@Mapskart.com'), 'siti@mapskart.com');
  });
}
