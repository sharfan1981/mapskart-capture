import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/core/router.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth_api.dart';
import '../../helpers/pump_router_app.dart';

const _admin = Me(
  userId: 'u1',
  displayName: 'Farah Kamal',
  isSuperAdmin: false,
  mustChangePassword: false,
  memberships: [
    Membership(projectId: 'p1', projectName: 'Alpha', role: 'admin'),
  ],
);

Future<void> _signIn(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('login')), 'farah@example.com');
  await tester.enterText(find.byKey(const Key('password')), 'secret-pass');
  await tester.tap(find.byKey(const Key('signIn')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cold_load_of_tree_lands_on_tree_after_sign_in', (tester) async {
    await pumpRouterApp(
      tester,
      FakeAuthApi(),
      initialLocation: '/trees/tree-4?p=p1',
    );
    expect(find.byKey(const Key('signIn')), findsOneWidget);
    expect(currentUri(tester).path, Routes.signIn);

    await _signIn(tester);
    expect(currentUri(tester).path, '/trees/tree-4');
    expect(currentUri(tester).queryParameters['p'], 'p1');
    expect(find.textContaining('T-00004'), findsWidgets);
  });

  testWidgets('cold_load_keeps_link_through_2_step', (tester) async {
    await pumpRouterApp(
      tester,
      FakeAuthApi(account: _admin, factorId: 'f1'),
      initialLocation: '/trees?p=p1&status=waiting',
    );
    await _signIn(tester);
    expect(find.text('Check your phone'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('code')), '123456');
    await tester.tap(find.byKey(const Key('verify')));
    await tester.pumpAndSettle();
    expect(currentUri(tester).path, Routes.trees);
    expect(currentUri(tester).queryParameters['status'], 'waiting');
  });

  testWidgets('cold_load_when_signed_in_stays_on_link', (tester) async {
    await pumpRouterApp(
      tester,
      FakeAuthApi(account: _admin, factorId: 'f1')
        ..signedIn = true
        ..aal2 = true,
      initialLocation: '/trees/tree-2?p=p1',
    );
    expect(currentUri(tester).path, '/trees/tree-2');
  });

  testWidgets('sign_out_drops_the_kept_link', (tester) async {
    final api = FakeAuthApi(account: _admin, factorId: 'f1')
      ..signedIn = true
      ..aal2 = true;
    await pumpRouterApp(tester, api, initialLocation: '/trees/tree-4?p=p1');
    expect(currentUri(tester).path, '/trees/tree-4');

    await tester.tap(find.byKey(const Key('signOut')));
    await tester.pumpAndSettle();
    expect(currentUri(tester).path, Routes.signIn);
    expect(currentUri(tester).queryParameters, isNot(contains(fromParam)));

    // The next person lands on the default page, not the previous tree.
    api.account = const Me(
      userId: 'u2',
      displayName: 'Aiman Rahim',
      isSuperAdmin: false,
      mustChangePassword: false,
      memberships: [
        Membership(projectId: 'p1', projectName: 'Alpha', role: 'user'),
      ],
    );
    await _signIn(tester);
    expect(currentUri(tester).path, Routes.home);
  });

  testWidgets('different_account_at_2_step_drops_the_kept_link', (
    tester,
  ) async {
    await pumpRouterApp(
      tester,
      FakeAuthApi(account: _admin, factorId: 'f1'),
      initialLocation: '/trees/tree-4?p=p1',
    );
    await _signIn(tester);
    expect(currentUri(tester).path, Routes.mfa);
    expect(currentUri(tester).queryParameters[fromParam], isNotNull);

    await tester.tap(find.text('Use a different account'));
    await tester.pumpAndSettle();
    expect(currentUri(tester).path, Routes.signIn);
    expect(currentUri(tester).queryParameters, isNot(contains(fromParam)));
  });

  group('redirectFor', () {
    const ready = Ready(_admin);
    Uri u(String s) => Uri.parse(s);

    test('keeps_the_link_through_the_gates', () {
      expect(
        redirectFor(null, u('/trees/abc?p=p1')),
        '/starting?from=%2Ftrees%2Fabc%3Fp%3Dp1',
      );
      expect(
        redirectFor(
          const SignedOut(),
          u('/starting?from=%2Ftrees%2Fabc%3Fp%3Dp1'),
        ),
        '/sign-in?from=%2Ftrees%2Fabc%3Fp%3Dp1',
      );
      expect(
        redirectFor(const NeedsMfa(), u('/sign-in?from=%2Ftrees%2Fabc')),
        '/mfa?from=%2Ftrees%2Fabc',
      );
      expect(
        redirectFor(ready, u('/mfa?from=%2Ftrees%2Fabc%3Fp%3Dp1')),
        '/trees/abc?p=p1',
      );
    });

    test('home_needs_no_from', () {
      expect(redirectFor(null, u('/')), '/starting');
      expect(redirectFor(ready, u('/starting')), '/');
    });

    test('rejects_other_sites_and_gates', () {
      for (final from in [
        'https://evil.example/x',
        '//evil.example/x',
        r'/\evil.example',
        'trees/abc',
        '/sign-in',
        '/starting?from=%2Ftrees',
        '/reset',
      ]) {
        final q = Uri(queryParameters: {'from': from}).query;
        expect(redirectFor(ready, u('/sign-in?$q')), '/', reason: from);
      }
    });

    test('expiry_keeps_the_link_but_sign_out_drops_it', () {
      // A session that ran out: the person signs in again to the same page.
      expect(
        redirectFor(const SignedOut(), u('/trees/abc?p=p1')),
        '/sign-in?from=%2Ftrees%2Fabc%3Fp%3Dp1',
      );
      // An explicit sign-out: the next person starts on the default.
      const out = SignedOut(explicit: true);
      expect(redirectFor(out, u('/trees/abc?p=p1')), '/sign-in');
      expect(redirectFor(out, u('/mfa?from=%2Ftrees%2Fabc')), '/sign-in');
      expect(redirectFor(out, u('/sign-in?from=%2Ftrees%2Fabc')), '/sign-in');
      expect(redirectFor(out, u('/sign-in')), isNull);
    });

    test('open_routes_and_ready_pages_stay', () {
      expect(redirectFor(null, u('/reset')), isNull);
      expect(redirectFor(ready, u('/trees/abc')), isNull);
      expect(
        redirectFor(const SignedOut(), u('/sign-in?from=%2Ftrees')),
        isNull,
      );
    });
  });
}
