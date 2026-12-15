import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/trees/trees_providers.dart';

import '../../helpers/fake_auth_api.dart';
import '../../helpers/fake_trees_api.dart';

Me _person(String id) => Me(
  userId: id,
  displayName: id,
  isSuperAdmin: false,
  mustChangePassword: false,
  memberships: const [
    Membership(projectId: 'p1', projectName: 'Alpha', role: 'user'),
  ],
);

void main() {
  test('data_read_for_one_person_is_not_kept_for_the_next', () async {
    final auth = FakeAuthApi(account: _person('u1'))..signedIn = true;
    final trees = FakeTreesApi();
    final container = ProviderContainer(
      overrides: [
        authApiProvider.overrideWithValue(auth),
        treesApiProvider.overrideWithValue(trees),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authControllerProvider.future);

    // Kept alive, as a mounted screen would.
    final sub = container.listen(collectorsProvider('p1'), (_, _) {});
    addTearDown(sub.close);
    await container.read(collectorsProvider('p1').future);
    await container.read(collectorsProvider('p1').future);
    expect(trees.collectorsCalls, 1, reason: 'cached for the same person');

    final controller = container.read(authControllerProvider.notifier);
    await controller.signOut();
    auth.account = _person('u2');
    await controller.signIn('u2@example.com', 'secret-pass');

    await container.read(collectorsProvider('p1').future);
    expect(trees.collectorsCalls, 2, reason: 'read again for u2');
  });
}
