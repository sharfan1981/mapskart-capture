import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';

/// A role in one project (`project_members.role`).
enum MemberRole {
  admin('admin'),
  user('user');

  const MemberRole(this.param);

  /// The database value.
  final String param;

  static MemberRole? fromParam(String? param) {
    for (final r in values) {
      if (r.param == param) return r;
    }
    return null;
  }
}

/// A person's role in one project.
typedef ProjectRole = ({String projectId, String projectName, MemberRole role});

/// One person on the Users & access screen, from `profiles` and
/// `project_members` joined with `projects`, as row-level security allows.
class Person {
  const Person({
    required this.userId,
    required this.displayName,
    required this.roles,
    this.email,
    this.staffId,
    this.isSuperAdmin = false,
    this.lastActive,
    this.invited = false,
  });

  final String userId;
  final String displayName;
  final String? email;
  final String? staffId;

  /// The projects the caller can see this person in.
  final List<ProjectRole> roles;
  final bool isSuperAdmin;

  /// The latest `devices.last_sync_at`; null when no phone has synced.
  final DateTime? lastActive;

  /// See [isInvited].
  final bool invited;

  bool get isAdminSomewhere => roles.any((r) => r.role == MemberRole.admin);

  bool get isUserSomewhere => roles.any((r) => r.role == MemberRole.user);

  /// This person with [roles] instead.
  Person withRoles(List<ProjectRole> roles) => Person(
    userId: userId,
    displayName: displayName,
    roles: roles,
    email: email,
    staffId: staffId,
    isSuperAdmin: isSuperAdmin,
    lastActive: lastActive,
    invited: invited,
  );
}

/// Whether a person shows as "Invited": they have an email, no device has
/// ever synced, and `must_change_password` is still true (every new
/// profile starts with it set, invites included; it clears when they
/// choose a password). An approximation of "not signed in yet": clients
/// can't read `auth.users`.
bool isInvited({
  required String? email,
  required DateTime? lastActive,
  required bool mustChangePassword,
}) => email != null && lastActive == null && mustChangePassword;

/// A new account, made by the `admin_users` Edge Function. Exactly one of
/// [staffId] + [tempPassword] (a collector without a mailbox) or [email]
/// (an invitation by email) is set.
class NewPerson {
  const NewPerson.staff({
    required this.projectId,
    required this.displayName,
    required this.role,
    required String this.staffId,
    required String this.tempPassword,
  }) : email = null;

  const NewPerson.email({
    required this.projectId,
    required this.displayName,
    required this.role,
    required String this.email,
  }) : staffId = null,
       tempPassword = null;

  final String projectId;
  final String displayName;
  final MemberRole role;
  final String? staffId;
  final String? tempPassword;
  final String? email;
}

/// Someone of the project's organisation who is not in the project yet
/// (the `org_candidates` RPC).
class OrgCandidate {
  const OrgCandidate({
    required this.userId,
    required this.displayName,
    this.staffId,
  });

  final String userId;
  final String displayName;
  final String? staffId;
}

/// How a password reset ended.
enum ResetOutcome {
  /// The temporary password is set and the person must change it.
  done,

  /// The temporary password is set and works, but the "must change"
  /// flag couldn't be set: the person should change it at next sign-in.
  flagNotSet,
}

/// What Users & access reads and writes. Supabase implements it in
/// `supabase_people_api.dart`; tests use a fake. The database and the
/// `admin_users` function decide what is allowed; failures come back as
/// codes (`forbidden`, `needs_aal2`, `staff_id_taken`, `email_taken`,
/// `already_member`, `collector_code_conflict`, `invalid`, `not_found`,
/// `offline`, `server`).
abstract interface class PeopleApi {
  /// The people of [scope]: one project's members, or (Super Admin) every
  /// profile.
  Future<Result<List<Person>, ApiFailure>> list(ProjectScope scope);

  /// Makes the account and adds it to the project. Returns the new user's
  /// id and collector code.
  Future<Result<({String userId, String code}), ApiFailure>> createCollector(
    NewPerson person,
  );

  /// Adds an existing person of the organisation to [projectId]. Returns
  /// their collector code there.
  Future<Result<String, ApiFailure>> addExisting(
    String projectId,
    String userId,
    MemberRole role,
  );

  Future<Result<List<OrgCandidate>, ApiFailure>> orgCandidates(
    String projectId,
  );

  /// Super Admins only (row-level security).
  Future<Result<void, ApiFailure>> setRole(
    String projectId,
    String userId,
    MemberRole role,
  );

  Future<Result<void, ApiFailure>> remove(String projectId, String userId);

  /// Sets [tempPassword] and makes the person change it at next sign-in.
  /// [ResetOutcome.flagNotSet] when the password was set but the "must
  /// change" flag wasn't: the temporary password still works.
  Future<Result<ResetOutcome, ApiFailure>> resetPassword(
    String userId,
    String tempPassword,
  );
}
