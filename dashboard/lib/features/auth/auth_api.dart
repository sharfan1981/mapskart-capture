import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';

/// One project the person belongs to, with their role there.
class Membership {
  const Membership({
    required this.projectId,
    required this.projectName,
    required this.role,
  });

  final String projectId;
  final String projectName;

  /// `admin` or `user`.
  final String role;

  bool get isAdmin => role == 'admin';
}

/// The signed-in person, from `profiles` and `my_projects()`.
class Me {
  const Me({
    required this.userId,
    required this.displayName,
    required this.isSuperAdmin,
    required this.mustChangePassword,
    required this.memberships,
  });

  final String userId;
  final String displayName;
  final bool isSuperAdmin;
  final bool mustChangePassword;
  final List<Membership> memberships;

  /// Super Admins and project Admins must sign in with 2-step.
  bool get needsTwoStep => isSuperAdmin || memberships.any((m) => m.isAdmin);

  bool get hasAccess => isSuperAdmin || memberships.isNotEmpty;
}

/// What the auth layer reports when the session changes outside a call
/// the app made (token expiry, another tab, a reset link).
enum AuthSignal { signedOut, passwordRecovery }

/// The assurance level of the session. `aal2` means 2-step is done.
typedef Aal = ({String current, String next});

/// The TOTP factor just enrolled, to show as a QR and a typed key.
typedef TotpEnrolment = ({String factorId, String uri, String secret});

/// Everything sign-in needs from the server. Supabase implements it in
/// `supabase_auth_api.dart`; tests use a fake.
abstract interface class AuthApi {
  /// [email] is the login email: the controller maps a staff ID to one
  /// with `loginEmailFor` before it gets here.
  Future<Result<void, ApiFailure>> signIn(String email, String password);

  /// Never throws: offline, the local session is still cleared.
  Future<void> signOut();

  /// `unauthorized` when nobody is signed in.
  Future<Result<Me, ApiFailure>> me();

  Future<Result<void, ApiFailure>> changePassword(String password);

  Future<Result<void, ApiFailure>> sendReset(String email);

  Aal aal();

  /// Starts a fresh TOTP enrolment, clearing any abandoned one first.
  Future<Result<TotpEnrolment, ApiFailure>> enrolTotp();

  Future<Result<void, ApiFailure>> verifyTotp(String factorId, String code);

  /// The verified TOTP factor, or null when none is enrolled.
  Future<Result<String?, ApiFailure>> totpFactorId();

  Stream<AuthSignal> get authChanges;
}
