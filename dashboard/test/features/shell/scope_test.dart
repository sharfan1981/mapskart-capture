import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth_api.dart';
import '../../helpers/fake_trees_api.dart';
import '../../helpers/pump_router_app.dart';

Me _me({bool superAdmin = false, List<Membership> memberships = const []}) =>
    Me(
      userId: 'u1',
      displayName: 'Farah Kamal',
      isSuperAdmin: superAdmin,
      mustChangePassword: false,
      memberships: memberships,
    );

const _alpha = Membership(projectId: 'p1', projectName: 'Alpha', role: 'user');
const _beta = Membership(projectId: 'p2', projectName: 'Beta', role: 'admin');

FakeAuthApi _signedIn(Me me) => FakeAuthApi(account: me, factorId: 'f1')
  ..signedIn = true
  ..aal2 = true;

void main() {
  test('scope_defaults_to_first_membership_or_all', () {
    expect(
      resolveScope(_me(memberships: const [_alpha, _beta]), null),
      const ProjectScope.project('p1'),
    );
    expect(resolveScope(_me(superAdmin: true), null), ProjectScope.all);
    expect(
      resolveScope(_me(superAdmin: true), 'p9'),
      const ProjectScope.project('p9'),
    );
    // Not a member of p9: back to the default.
    expect(
      resolveScope(_me(memberships: const [_alpha, _beta]), 'p9'),
      const ProjectScope.project('p1'),
    );
    expect(
      resolveScope(_me(memberships: const [_alpha, _beta]), 'p2'),
      const ProjectScope.project('p2'),
    );
    // Only a Super Admin may see every project.
    expect(
      resolveScope(_me(memberships: const [_alpha]), 'all'),
      const ProjectScope.project('p1'),
    );
  });

  test('role_follows_scope', () {
    final me = _me(memberships: const [_alpha, _beta]);
    expect(roleIn(me, const ProjectScope.project('p1')), Role.user);
    expect(roleIn(me, const ProjectScope.project('p2')), Role.admin);
    expect(
      roleIn(_me(superAdmin: true), const ProjectScope.project('p1')),
      Role.superAdmin,
    );
    expect(roleIn(_me(superAdmin: true), ProjectScope.all), Role.superAdmin);
  });

  testWidgets('super_admin_scope_includes_all_projects', (tester) async {
    final trees = FakeTreesApi(
      allProjects: const [
        ProjectRef(id: 'p1', name: 'Alpha'),
        ProjectRef(id: 'p2', name: 'Beta'),
        ProjectRef(id: 'p3', name: 'Gamma'),
      ],
    );
    await pumpRouterApp(tester, _signedIn(_me(superAdmin: true)), trees: trees);
    expect(find.text('Scope'), findsOneWidget);
    await tester.tap(find.byKey(const Key('scopePicker')));
    await tester.pumpAndSettle();
    for (final name in ['All projects', 'Alpha', 'Beta', 'Gamma']) {
      expect(find.text(name), findsWidgets, reason: name);
    }

    await tester.tap(find.text('Gamma').last);
    await tester.pumpAndSettle();
    expect(currentUri(tester).queryParameters['p'], 'p3');
  });

  testWidgets('member_scope_lists_memberships_only', (tester) async {
    final trees = FakeTreesApi(
      allProjects: const [ProjectRef(id: 'p3', name: 'Gamma')],
    );
    await pumpRouterApp(
      tester,
      _signedIn(_me(memberships: const [_alpha, _beta])),
      trees: trees,
    );
    expect(find.text('Project'), findsOneWidget);
    await tester.tap(find.byKey(const Key('scopePicker')));
    await tester.pumpAndSettle();
    expect(find.text('Beta'), findsWidgets);
    expect(find.text('Gamma'), findsNothing);
    expect(find.text('All projects'), findsNothing);
    expect(trees.projectsCalls, 0);
  });
}
