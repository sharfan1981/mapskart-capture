import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/app.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('unconfigured_build_shows_notice', (tester) async {
    await pumpApp(tester, const UnconfiguredPage());
    expect(find.text('This build has no server configured'), findsOneWidget);
  });
}
