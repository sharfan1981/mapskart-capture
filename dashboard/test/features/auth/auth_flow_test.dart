import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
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
    expect(find.byKey(const Key('overviewScreen')), findsOneWidget);
  });

  testWidgets('admin_without_aal2_sees_mfa_screen', (tester) async {
    final api = FakeAuthApi(
      account: _me(memberships: _adminOf),
      factorId: 'f1',
    );
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    expect(find.text('Check your phone'), findsOneWidget);
    expect(find.byKey(const Key('overviewScreen')), findsNothing);

    await tester.enterText(find.byKey(const Key('code')), '123456');
    await tester.tap(find.byKey(const Key('verify')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('overviewScreen')), findsOneWidget);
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
    expect(find.byKey(const Key('overviewScreen')), findsOneWidget);
  });

  testWidgets('user_role_skips_mfa', (tester) async {
    final api = FakeAuthApi();
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    expect(find.byKey(const Key('overviewScreen')), findsOneWidget);
    expect(find.text('Check your phone'), findsNothing);
  });

  testWidgets('no_memberships_shows_no_access', (tester) async {
    final api = FakeAuthApi(account: _me(memberships: const []));
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    expect(find.text('No project access yet'), findsOneWidget);
    expect(find.byKey(const Key('overviewScreen')), findsNothing);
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
    expect(find.byKey(const Key('overviewScreen')), findsNothing);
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

  testWidgets('admin_does_2step_before_password_change', (tester) async {
    final api = FakeAuthApi(
      account: _me(memberships: _adminOf, mustChange: true),
      factorId: 'f1',
    );
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    expect(find.text('Check your phone'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('code')), '123456');
    await tester.tap(find.byKey(const Key('verify')));
    await tester.pumpAndSettle();
    expect(find.text('Choose a new password'), findsOneWidget);
  });

  testWidgets('factor_lookup_failure_offers_retry_not_spinner', (tester) async {
    final api =
        FakeAuthApi(
            account: _me(memberships: _adminOf),
            factorId: 'f1',
          )
          ..signedIn = true
          ..totpFailure = const ApiFailure('offline');
    await pumpRouterApp(tester, api);
    expect(find.text("Couldn't load your account"), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    api.totpFailure = null;
    await tester.tap(find.byKey(const Key('retry')));
    await tester.pumpAndSettle();
    expect(find.text('Check your phone'), findsOneWidget);
  });

  testWidgets('me_failure_on_reload_offers_retry', (tester) async {
    final api = FakeAuthApi()
      ..signedIn = true
      ..meFailure = const ApiFailure('offline');
    await pumpRouterApp(tester, api);
    expect(find.text("Couldn't load your account"), findsOneWidget);
    api.meFailure = null;
    await tester.tap(find.byKey(const Key('retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('overviewScreen')), findsOneWidget);
  });

  testWidgets('me_failure_after_sign_in_shows_error_on_sign_in', (
    tester,
  ) async {
    final api = FakeAuthApi();
    await pumpRouterApp(tester, api);
    api.meFailure = const ApiFailure('offline');
    await _signIn(tester);
    expect(find.byKey(const Key('signIn')), findsOneWidget);
    expect(find.textContaining("Can't reach the server"), findsOneWidget);
    expect(api.signedIn, isFalse);
  });

  testWidgets('factor_failure_after_sign_in_stops_busy_button', (tester) async {
    final api = FakeAuthApi(
      account: _me(memberships: _adminOf),
      factorId: 'f1',
    )..totpFailure = const ApiFailure('offline');
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    expect(find.textContaining("Can't reach the server"), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('session_expiry_returns_to_sign_in', (tester) async {
    final api = FakeAuthApi();
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    expect(find.byKey(const Key('overviewScreen')), findsOneWidget);
    api
      ..signedIn = false
      ..emit(AuthSignal.signedOut);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('signIn')), findsOneWidget);
  });

  testWidgets('same_password_shows_specific_message', (tester) async {
    final api = FakeAuthApi(account: _me(mustChange: true))
      ..changePasswordFailure = const ApiFailure('same_password');
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    await tester.enterText(find.byKey(const Key('newPassword')), 'brand-new-1');
    await tester.enterText(
      find.byKey(const Key('confirmPassword')),
      'brand-new-1',
    );
    await tester.tap(find.byKey(const Key('savePassword')));
    await tester.pumpAndSettle();
    expect(find.textContaining('different from your current'), findsOneWidget);
  });

  testWidgets('weak_password_shows_specific_message', (tester) async {
    final api = FakeAuthApi(account: _me(mustChange: true))
      ..changePasswordFailure = const ApiFailure('weak_password');
    await pumpRouterApp(tester, api);
    await _signIn(tester);
    await tester.enterText(find.byKey(const Key('newPassword')), 'password1');
    await tester.enterText(
      find.byKey(const Key('confirmPassword')),
      'password1',
    );
    await tester.tap(find.byKey(const Key('savePassword')));
    await tester.pumpAndSettle();
    expect(find.textContaining('too easy to guess'), findsOneWidget);
  });

  testWidgets('sign_out_failure_still_lands_on_sign_in', (tester) async {
    final api = FakeAuthApi()
      ..signedIn = true
      ..meFailure = const ApiFailure('offline');
    await pumpRouterApp(tester, api);
    expect(find.text("Couldn't load your account"), findsOneWidget);
    api.signOutError = Exception('offline');
    await tester.tap(find.text('Use a different account'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('signIn')), findsOneWidget);
  });

  group('reset_link_for_admin_with_2step', () {
    Future<FakeAuthApi> openResetLink(WidgetTester tester) async {
      // The reset link signs in at aal1 with a recovery session.
      final api = FakeAuthApi(account: _me(memberships: _adminOf))
        ..factorId = 'f1'
        ..signedIn = true;
      await pumpRouterApp(tester, api, initialLocation: '/set-password');
      expect(find.text('Set your password'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('newPassword')),
        'new-pass-1',
      );
      await tester.enterText(
        find.byKey(const Key('confirmPassword')),
        'new-pass-1',
      );
      await tester.tap(find.byKey(const Key('savePassword')));
      await tester.pumpAndSettle();
      return api;
    }

    testWidgets('admin_with_factor_saves_new_password_after_code', (
      tester,
    ) async {
      final api = await openResetLink(tester);
      expect(api.newPasswords, isEmpty);
      expect(find.byKey(const Key('setPasswordCode')), findsOneWidget);
      expect(find.textContaining('save your new password'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('code')), '123456');
      await tester.tap(find.byKey(const Key('verify')));
      await tester.pumpAndSettle();

      expect(api.newPasswords, ['new-pass-1']);
      expect(currentUri(tester).path, '/');
      expect(find.byKey(const Key('setPasswordCode')), findsNothing);
    });

    testWidgets('wrong_code_keeps_the_code_step', (tester) async {
      final api = await openResetLink(tester);
      await tester.enterText(find.byKey(const Key('code')), '999999');
      await tester.tap(find.byKey(const Key('verify')));
      await tester.pumpAndSettle();
      expect(api.newPasswords, isEmpty);
      expect(find.textContaining("That code didn't work"), findsOneWidget);
      expect(currentUri(tester).path, '/set-password');
    });
  });
}
