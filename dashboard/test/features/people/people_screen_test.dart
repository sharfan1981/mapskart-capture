import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/router.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/people/people_api.dart';
import 'package:mapskart_dashboard/features/people/temp_password.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth_api.dart';
import '../../helpers/fake_people_api.dart';
import '../../helpers/fake_trees_api.dart';
import '../../helpers/pump_router_app.dart';

const _super = Me(
  userId: 's1',
  displayName: 'Nadia Hassan',
  isSuperAdmin: true,
  mustChangePassword: false,
  memberships: [],
);

const _admin = Me(
  userId: 'u1',
  displayName: 'Farah Kamal',
  isSuperAdmin: false,
  mustChangePassword: false,
  memberships: [
    Membership(projectId: 'p1', projectName: 'Alpha', role: 'admin'),
  ],
);

const _user = Me(
  userId: 'u2',
  displayName: 'Aiman Rahim',
  isSuperAdmin: false,
  mustChangePassword: false,
  memberships: [
    Membership(projectId: 'p1', projectName: 'Alpha', role: 'user'),
  ],
);

/// Opens Users & access as [me] in scope [p].
Future<FakePeopleApi> _open(
  WidgetTester tester, {
  Me me = _admin,
  String p = 'p1',
  FakePeopleApi? people,
  Size size = const Size(1440, 900),
}) async {
  final api = people ?? FakePeopleApi();
  await pumpRouterApp(
    tester,
    FakeAuthApi(account: me, factorId: 'f1')
      ..signedIn = true
      ..aal2 = true,
    trees: FakeTreesApi(
      allProjects: const [
        ProjectRef(id: 'p1', name: 'Alpha'),
        ProjectRef(id: 'p2', name: 'Beta'),
      ],
    ),
    people: api,
    size: size,
  );
  await goTo(tester, '${Routes.people}?p=$p');
  return api;
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

/// The temporary password the dialog shows.
String _shownPassword(WidgetTester tester) =>
    tester.widget<SelectableText>(find.byKey(const Key('tempPassword'))).data!;

void main() {
  testWidgets('admin_cannot_offer_admin_role', (tester) async {
    await _open(tester);
    await _tap(tester, const Key('invitePeople'));
    expect(find.byKey(const Key('inviteRole-user')), findsOneWidget);
    expect(find.byKey(const Key('inviteRole-admin')), findsNothing);
    await _tap(tester, const Key('dialogCancel'));

    // A Super Admin may appoint an Admin.
    await tester.pumpWidget(const SizedBox());
    await _open(tester, me: _super, p: 'all');
    await _tap(tester, const Key('invitePeople'));
    expect(find.byKey(const Key('inviteRole-admin')), findsOneWidget);
  });

  testWidgets('admin_cannot_edit_admins_or_super_admins', (tester) async {
    await _open(tester);
    // Farah herself (Admin) and Daniel (Admin of Beta): no Edit.
    expect(find.byKey(const Key('edit-u1')), findsNothing);
    expect(find.byKey(const Key('edit-u4')), findsNothing);
    expect(find.byKey(const Key('edit-u2')), findsOneWidget);
    expect(find.byKey(const Key('edit-u3')), findsOneWidget);
  });

  testWidgets('staff_id_invite_shows_temp_password_once', (tester) async {
    final api = await _open(tester);
    await _tap(tester, const Key('invitePeople'));
    // Staff ID + temporary password is the default.
    await tester.enterText(find.byKey(const Key('inviteName')), 'Siti Nur');
    await tester.enterText(find.byKey(const Key('inviteStaffId')), 'SN03');
    await _tap(tester, const Key('inviteSubmit'));

    expect(api.creates, hasLength(1));
    final sent = api.creates.single;
    expect(sent.projectId, 'p1');
    expect(sent.displayName, 'Siti Nur');
    expect(sent.staffId, 'SN03');
    expect(sent.email, isNull);
    expect(sent.role, MemberRole.user);
    final pw = sent.tempPassword!;
    expect(pw, hasLength(12));
    expect(pw.split('').every(tempPasswordAlphabet.contains), isTrue);

    expect(_shownPassword(tester), pw);
    expect(find.byKey(const Key('copyTempPassword')), findsOneWidget);
    expect(find.textContaining('NB'), findsWidgets);

    await _tap(tester, const Key('dialogDone'));
    expect(find.byKey(const Key('tempPassword')), findsNothing);
    expect(find.text(pw), findsNothing);

    // Opening the dialog again starts fresh: the password is gone.
    await _tap(tester, const Key('invitePeople'));
    expect(find.byKey(const Key('tempPassword')), findsNothing);
    expect(find.text(pw), findsNothing);
  });

  testWidgets('email_invite_calls_create_without_password', (tester) async {
    final api = await _open(tester);
    await _tap(tester, const Key('invitePeople'));
    await tester.enterText(find.byKey(const Key('inviteName')), 'Lee Mei');
    await _tap(tester, const Key('inviteModeEmail'));
    expect(find.byKey(const Key('inviteStaffId')), findsNothing);
    await tester.enterText(
      find.byKey(const Key('inviteEmail')),
      'mei@example.com',
    );
    await _tap(tester, const Key('inviteSubmit'));

    expect(api.creates, hasLength(1));
    final sent = api.creates.single;
    expect(sent.email, 'mei@example.com');
    expect(sent.tempPassword, isNull);
    expect(sent.staffId, isNull);
    expect(find.byKey(const Key('tempPassword')), findsNothing);
    expect(find.textContaining('mei@example.com'), findsWidgets);
  });

  testWidgets('reset_password_shows_temp_password_once', (tester) async {
    final api = await _open(tester);
    await _tap(tester, const Key('edit-u2'));
    await _tap(tester, const Key('resetPassword'));
    // It asks first: the collector's current password stops working.
    expect(api.resets, isEmpty);
    await _tap(tester, const Key('confirmReset'));

    expect(api.resets, hasLength(1));
    expect(api.resets.single.userId, 'u2');
    final pw = api.resets.single.password;
    expect(pw, hasLength(12));
    expect(_shownPassword(tester), pw);
    expect(find.byKey(const Key('copyTempPassword')), findsOneWidget);
    expect(find.byKey(const Key('resetFlagNotSet')), findsNothing);

    await _tap(tester, const Key('dialogDone'));
    expect(find.text(pw), findsNothing);
    await _tap(tester, const Key('edit-u2'));
    expect(find.text(pw), findsNothing);
    expect(find.byKey(const Key('tempPassword')), findsNothing);
  });

  testWidgets('reset_with_flag_not_set_still_shows_temp_password', (
    tester,
  ) async {
    final api = await _open(tester)
      ..resetOutcome = ResetOutcome.flagNotSet;
    await _tap(tester, const Key('edit-u2'));
    await _tap(tester, const Key('resetPassword'));
    await _tap(tester, const Key('confirmReset'));

    final pw = api.resets.single.password;
    expect(_shownPassword(tester), pw);
    expect(find.byKey(const Key('resetFlagNotSet')), findsOneWidget);
    expect(find.textContaining("won't be asked to change it"), findsOneWidget);
  });

  testWidgets('remove_member_confirms_first', (tester) async {
    final api = await _open(tester);
    await _tap(tester, const Key('edit-u3'));
    await _tap(tester, const Key('remove-p1'));
    expect(find.byKey(const Key('confirmRemove')), findsOneWidget);
    expect(api.removes, isEmpty);

    await _tap(tester, const Key('cancelRemove'));
    expect(api.removes, isEmpty);

    await _tap(tester, const Key('remove-p1'));
    await _tap(tester, const Key('confirmRemove'));
    expect(api.removes, [(projectId: 'p1', userId: 'u3')]);
    // Nurul is no longer in Alpha.
    expect(find.byKey(const Key('person-u3')), findsNothing);
  });

  testWidgets('filter_chips_count_roles', (tester) async {
    await _open(tester, me: _super, p: 'all');
    expect(find.text('Everyone 5'), findsOneWidget);
    expect(find.text('Super Admins 1'), findsOneWidget);
    expect(find.text('Admins 2'), findsOneWidget);
    expect(find.text('Users 3'), findsOneWidget);

    await _tap(tester, const Key('peopleChip-admin'));
    expect(find.byKey(const Key('person-u1')), findsOneWidget);
    expect(find.byKey(const Key('person-u4')), findsOneWidget);
    expect(find.byKey(const Key('person-u2')), findsNothing);
    expect(find.byKey(const Key('person-s1')), findsNothing);

    await _tap(tester, const Key('peopleChip-super'));
    expect(find.byKey(const Key('person-s1')), findsOneWidget);
    expect(find.byKey(const Key('person-u1')), findsNothing);
  });

  testWidgets('forbidden_shows_message', (tester) async {
    final api = await _open(tester)
      ..writeFailure = const ApiFailure('forbidden');
    await _tap(tester, const Key('edit-u2'));
    await _tap(tester, const Key('resetPassword'));
    await _tap(tester, const Key('confirmReset'));
    expect(api.resets, hasLength(1));
    expect(find.text("You can't change this person's access."), findsOneWidget);
    expect(find.byKey(const Key('tempPassword')), findsNothing);
  });

  testWidgets('taken_staff_id_shows_message', (tester) async {
    final api = await _open(tester)
      ..writeFailure = const ApiFailure('staff_id_taken');
    await _tap(tester, const Key('invitePeople'));
    await tester.enterText(find.byKey(const Key('inviteName')), 'Siti Nur');
    await tester.enterText(find.byKey(const Key('inviteStaffId')), 'AR01');
    await _tap(tester, const Key('inviteSubmit'));
    expect(api.creates, hasLength(1));
    expect(find.text('That staff ID is already in use.'), findsOneWidget);
    expect(find.byKey(const Key('tempPassword')), findsNothing);
  });

  testWidgets('super_admin_changes_role', (tester) async {
    final api = await _open(tester, me: _super, p: 'all');
    await _tap(tester, const Key('edit-u2'));
    await _tap(tester, const Key('role-p1'));
    await tester.tap(find.text('Admin').last);
    await tester.pumpAndSettle();
    expect(api.roleSets, [
      (projectId: 'p1', userId: 'u2', role: MemberRole.admin),
    ]);
  });

  testWidgets('admin_adds_someone_from_the_organisation', (tester) async {
    final api = await _open(tester);
    await _tap(tester, const Key('invitePeople'));
    await _tap(tester, const Key('inviteExisting'));
    await _tap(tester, const Key('candidate-u9'));
    await _tap(tester, const Key('inviteSubmit'));
    expect(api.adds, [(projectId: 'p1', userId: 'u9', role: MemberRole.user)]);
    expect(api.creates, isEmpty);
  });

  testWidgets('user_never_sees_people', (tester) async {
    await _open(tester, me: _user);
    expect(find.text('Users & access'), findsNothing);
    expect(find.byKey(const Key('invitePeople')), findsNothing);
    expect(find.byKey(const Key('person-u2')), findsNothing);
  });

  testWidgets('people_fits_1024', (tester) async {
    await _open(tester, me: _super, p: 'all', size: const Size(1024, 768));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('person-u4')), findsOneWidget);
    await _tap(tester, const Key('invitePeople'));
    expect(tester.takeException(), isNull);
  });
}
