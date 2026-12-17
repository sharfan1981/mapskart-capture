import 'dart:async';

import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';

/// An in-memory [AuthApi] that behaves like the server: it knows one
/// account and tracks whether the session passed 2-step.
class FakeAuthApi implements AuthApi {
  FakeAuthApi({
    this.account = const Me(
      userId: 'u1',
      displayName: 'Farah',
      isSuperAdmin: false,
      mustChangePassword: false,
      memberships: [
        Membership(projectId: 'p1', projectName: 'Alpha', role: 'user'),
      ],
    ),
    this.password = 'secret-pass',
    this.factorId,
    this.code = '123456',
  });

  /// The account that signs in. Edit [account] before pumping.
  Me account;
  final String password;

  /// The verified TOTP factor, or null for none yet.
  String? factorId;

  /// The correct 6-digit code.
  final String code;

  bool signedIn = false;
  bool aal2 = false;
  ApiFailure? meFailure;
  ApiFailure? totpFailure;

  /// When set, the next [signOut] clears the session then throws, once.
  Exception? signOutError;
  ApiFailure? changePasswordFailure;

  final List<String> signInLogins = [];
  final List<String> resetEmails = [];
  final List<String> newPasswords = [];
  int enrolCalls = 0;
  final _changes = StreamController<AuthSignal>.broadcast();

  @override
  Future<Result<void, ApiFailure>> signIn(String login, String pw) async {
    signInLogins.add(login);
    if (pw != password) return const Err(ApiFailure('unauthorized'));
    signedIn = true;
    aal2 = false;
    return const Ok(null);
  }

  @override
  Future<void> signOut() async {
    signedIn = false;
    aal2 = false;
    if (signOutError case final e?) {
      signOutError = null;
      throw e;
    }
  }

  @override
  Future<Result<Me, ApiFailure>> me() async {
    if (meFailure case final f?) return Err(f);
    if (!signedIn) return const Err(ApiFailure('unauthorized'));
    return Ok(account);
  }

  @override
  Future<Result<void, ApiFailure>> changePassword(String pw) async {
    if (changePasswordFailure case final f?) return Err(f);
    // GoTrue refuses a password change at aal1 once a factor is verified.
    if (factorId != null && !aal2) {
      return const Err(ApiFailure('needs_aal2'));
    }
    newPasswords.add(pw);
    account = Me(
      userId: account.userId,
      displayName: account.displayName,
      isSuperAdmin: account.isSuperAdmin,
      mustChangePassword: false,
      memberships: account.memberships,
    );
    return const Ok(null);
  }

  @override
  Future<Result<void, ApiFailure>> sendReset(String email) async {
    resetEmails.add(email);
    return const Ok(null);
  }

  @override
  Aal aal() => aal2
      ? (current: 'aal2', next: 'aal2')
      : (current: 'aal1', next: factorId == null ? 'aal1' : 'aal2');

  @override
  Future<Result<TotpEnrolment, ApiFailure>> enrolTotp() async {
    enrolCalls++;
    return const Ok((
      factorId: 'f-new',
      uri: 'otpauth://totp/Mapskart:farah?secret=ABCDEF',
      secret: 'ABCDEF',
    ));
  }

  @override
  Future<Result<void, ApiFailure>> verifyTotp(String id, String c) async {
    if (c != code) return const Err(ApiFailure('unauthorized'));
    factorId = id;
    aal2 = true;
    return const Ok(null);
  }

  @override
  Future<Result<String?, ApiFailure>> totpFactorId() async {
    if (totpFailure case final f?) return Err(f);
    return Ok(factorId);
  }

  @override
  Stream<AuthSignal> get authChanges => _changes.stream;

  void emit(AuthSignal signal) => _changes.add(signal);
}
