import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth_api.dart';
import '../../helpers/pump_router_app.dart';

Me _me({
  bool superAdmin = false,
  bool mustChange = false,
  List<Membership> memberships = const [
    Membership(projectId: 'p1', projectName: 'Alpha', role: 'user'),
  ],
}) => Me(
  userId: 'u1',
  displayName: 'Farah',
  isSuperAdmin: superAdmin,
  mustChangePassword: mustChange,
  memberships: memberships,
);

const _adminOf = [
  Membership(projectId: 'p1', projectName: 'Alpha', role: 'admin'),
];

Future<void> _signIn(
  WidgetTester tester, {
  String login = 'farah@example.com',
  String password = 'secret-pass',
}) async {
  await tester.enterText(find.byKey(const Key('login')), login);
  await tester.enterText(find.byKey(const Key('password')), password);
  await tester.tap(find.byKey(const Key('signIn')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sign_in_with_staff_id_uses_login_email', (tester) async {
    final api = FakeAuthApi();
    await pumpRouterApp(tester, api);
    expect(find.text('Email or staff ID'), findsOneWidget);
    await _signIn(tester, login: 'AR01');
    expect(api.signInLogins, ['ar01@staff.mapskart.com.my']);
  });

  testWidgets('wrong_password_shows_error', (tester) async {
    final api = FakeAuthApi();
    await pumpRouterApp(tester, api);
    await _signIn(tester, password: 'nope');
    expect(
      find.textContaining('Wrong email, staff ID or password'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('signIn')), findsOneWidget);
  });

  testWidgets('must_change_password_goes_to_change_screen', (tester) async {
    final api = FakeAuthApi(account: _me(mustChange: true));
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    expect(find.text('Choose a new password'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('newPassword')), 'brand-new-1');
    await tester.enterText(
      find.byKey(const Key('confirmPassword')),
      'brand-new-1',
    );
    await tester.tap(find.byKey(const Key('savePassword')));
    await tester.pumpAndSettle();
    expect(api.newPasswords, ['brand-new-1']);
    expect(find.text('Choose a new password'), findsNothing);
    expect(find.text('Dashboard'), findsOneWidget);
  });

  testWidgets('admin_without_aal2_sees_mfa_screen', (tester) async {
    final api = FakeAuthApi(
      account: _me(memberships: _adminOf),
      factorId: 'f1',
    );
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    expect(find.text('Check your phone'), findsOneWidget);
    expect(find.text('Dashboard'), findsNothing);

    await tester.enterText(find.byKey(const Key('code')), '123456');
    await tester.tap(find.byKey(const Key('verify')));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard'), findsOneWidget);
  });

  testWidgets('super_admin_is_held_for_mfa', (tester) async {
    final api = FakeAuthApi(
      account: _me(superAdmin: true, memberships: const []),
      factorId: 'f1',
    );
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    expect(find.text('Check your phone'), findsOneWidget);
  });

  testWidgets('admin_without_factor_sees_enrol_screen', (tester) async {
    final api = FakeAuthApi(account: _me(memberships: _adminOf));
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    expect(find.text('Set up 2-step sign-in'), findsOneWidget);
    expect(find.text('ABCDEF'), findsOneWidget);
    expect(find.byType(SelectableText), findsOneWidget);
    expect(api.enrolCalls, 1);

    await tester.enterText(find.byKey(const Key('code')), '123456');
    await tester.tap(find.byKey(const Key('verify')));
    await tester.pumpAndSettle();
    expect(api.factorId, 'f-new');
    expect(find.text('Dashboard'), findsOneWidget);
  });

  testWidgets('user_role_skips_mfa', (tester) async {
    final api = FakeAuthApi();
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Check your phone'), findsNothing);
  });

  testWidgets('no_memberships_shows_no_access', (tester) async {
    final api = FakeAuthApi(account: _me(memberships: const []));
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    expect(find.text('No project access yet'), findsOneWidget);
    expect(find.text('Dashboard'), findsNothing);
  });

  testWidgets('wrong_code_keeps_mfa_screen_with_error', (tester) async {
    final api = FakeAuthApi(
      account: _me(memberships: _adminOf),
      factorId: 'f1',
    );
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    await tester.enterText(find.byKey(const Key('code')), '000000');
    await tester.tap(find.byKey(const Key('verify')));
    await tester.pumpAndSettle();
    expect(find.text('Check your phone'), findsOneWidget);
    expect(find.textContaining("didn't work"), findsOneWidget);
    expect(find.text('Dashboard'), findsNothing);
  });

  testWidgets('reset_request_sends_email', (tester) async {
    final api = FakeAuthApi();
    await pumpRouterApp(tester, api);
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset your password'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('resetEmail')), 'a@b.com');
    await tester.tap(find.byKey(const Key('sendReset')));
    await tester.pumpAndSettle();
    expect(api.resetEmails, ['a@b.com']);
    expect(find.textContaining('reset link is on its way'), findsOneWidget);
  });

  testWidgets('sign_in_has_no_social_or_remember_options', (tester) async {
    await pumpRouterApp(tester, FakeAuthApi());
    expect(find.textContaining('Google'), findsNothing);
    expect(find.textContaining('Microsoft'), findsNothing);
    expect(find.textContaining('Keep me signed in'), findsNothing);
    expect(find.byType(Checkbox), findsNothing);
  });
}
