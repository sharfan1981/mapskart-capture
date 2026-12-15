import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/supabase/supabase_client_provider.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/people/people_api.dart';
import 'package:mapskart_dashboard/features/people/supabase_people_api.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';

final peopleApiProvider = Provider<PeopleApi>(
  (ref) => SupabasePeopleApi(ref.watch(supabaseClientProvider)),
);

/// The people of a scope. Read again each time the screen opens and after
/// every change.
final FutureProviderFamily<Result<List<Person>, ApiFailure>, ProjectScope>
peopleProvider = FutureProvider.autoDispose
    .family<Result<List<Person>, ApiFailure>, ProjectScope>((ref, scope) {
      ref.watch(sessionUserIdProvider);
      return ref.watch(peopleApiProvider).list(scope);
    });

/// The ids of the projects [me] may add people to: all of them for a
/// Super Admin (null), else the ones they are Admin of.
Set<String>? managedProjects(Me me) => me.isSuperAdmin
    ? null
    : {
        for (final m in me.memberships)
          if (m.isAdmin) m.projectId,
      };

/// Whether [me] may edit [person]: a Super Admin anyone but themselves;
/// an Admin only a person who is no Admin or Super Admin anywhere they can
/// see, and who is a User in a project the Admin runs. The database and
/// `admin_users` enforce the same.
bool canEditPerson(Me me, Person person) {
  if (person.userId == me.userId) return false;
  if (me.isSuperAdmin) return true;
  if (person.isSuperAdmin || person.isAdminSomewhere) return false;
  final mine = managedProjects(me)!;
  return person.roles.any(
    (r) => r.role == MemberRole.user && mine.contains(r.projectId),
  );
}

/// The roles [me] may remove [person] from: a Super Admin any; an Admin
/// only User roles in projects they run.
List<ProjectRole> removableRoles(Me me, Person person) {
  final mine = managedProjects(me);
  return [
    for (final r in person.roles)
      if (mine == null ||
          (r.role == MemberRole.user && mine.contains(r.projectId)))
        r,
  ];
}

/// The roles [me] may grant when adding someone: Admin only for a Super
/// Admin.
List<MemberRole> grantableRoles(Me me) => me.isSuperAdmin
    ? const [MemberRole.user, MemberRole.admin]
    : const [MemberRole.user];
