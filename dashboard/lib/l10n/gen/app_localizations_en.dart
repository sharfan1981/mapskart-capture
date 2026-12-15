// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Mapskart Capture dashboard';

  @override
  String get unconfiguredTitle => 'This build has no server configured';

  @override
  String get unconfiguredBody =>
      'Build the dashboard with SUPABASE_URL and SUPABASE_ANON_KEY defined, for example with --dart-define-from-file=../config/secrets.json.';

  @override
  String get homePlaceholder => 'Dashboard';

  @override
  String get brandName => 'Mapskart Capture';

  @override
  String get brandSubtitle => 'Tree Inventory dashboard';

  @override
  String get brandHeadline =>
      'Every tree your field teams capture, reviewed in one place.';

  @override
  String get brandBody =>
      'Records from the Capture app arrive here when phones sync: photos, measurements, species and condition, by project.';

  @override
  String get authFooter => 'Mapskart Pulse';

  @override
  String get signInTitle => 'Sign in';

  @override
  String get signInSubtitle => 'Use the same account as the Capture app.';

  @override
  String get loginLabel => 'Email or staff ID';

  @override
  String get loginHint => 'name@company.com or AR01';

  @override
  String get passwordLabel => 'Password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get signInButton => 'Sign in';

  @override
  String get signInHelp =>
      'Invited to a project? Open the invite email to set your password. No account? Ask your project Admin.';

  @override
  String get fieldRequired => 'Required';

  @override
  String get errWrongLogin => 'Wrong email, staff ID or password. Try again.';

  @override
  String get errOffline =>
      'Can\'t reach the server. Check your connection and try again.';

  @override
  String get errGeneric => 'Something went wrong. Try again.';

  @override
  String get errSamePassword =>
      'Choose a password different from your current one.';

  @override
  String get errWeakPassword =>
      'That password is too easy to guess. Choose a stronger one.';

  @override
  String get loadFailedTitle => 'Couldn\'t load your account';

  @override
  String get loadFailedRetry => 'Try again';

  @override
  String get mfaTitle => 'Check your phone';

  @override
  String get mfaBody =>
      'Admins use 2-step sign-in. Enter the 6-digit code from your authenticator app.';

  @override
  String get mfaCodeLabel => '6-digit code';

  @override
  String get mfaCodeHint => '000000';

  @override
  String get mfaVerify => 'Verify and continue';

  @override
  String get mfaWrongCode =>
      'That code didn\'t work. Check your app and try again.';

  @override
  String get useDifferentAccount => 'Use a different account';

  @override
  String get mfaEnrolTitle => 'Set up 2-step sign-in';

  @override
  String get mfaEnrolBody =>
      'Admins sign in with a code from an authenticator app. Scan this QR code with the app, then enter the 6-digit code it shows.';

  @override
  String get mfaEnrolSecretLabel => 'Can\'t scan? Type this key into your app';

  @override
  String get mfaEnrolFailed => 'Couldn\'t start the set-up. Try again.';

  @override
  String get mfaEnrolRetry => 'Try again';

  @override
  String get changePasswordTitle => 'Choose a new password';

  @override
  String get changePasswordBody =>
      'Your password was set for you. Choose your own to continue. It works on the Capture app too.';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get confirmPasswordLabel => 'Confirm new password';

  @override
  String get passwordTooShort => 'Use at least 8 characters.';

  @override
  String get passwordsDontMatch => 'The two passwords don\'t match.';

  @override
  String get savePassword => 'Save password';

  @override
  String get resetTitle => 'Reset your password';

  @override
  String get resetBody =>
      'We\'ll email you a link. The new password works on the Capture app too.';

  @override
  String get resetEmailLabel => 'Email';

  @override
  String get resetNoEmailHint =>
      'No email on your account? Ask your project Admin to reset your password.';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String get resetSent =>
      'If an account exists for that email, a reset link is on its way.';

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get setPasswordTitle => 'Set your password';

  @override
  String get setPasswordBody => 'Choose the password you will use from now on.';

  @override
  String get setPasswordLinkExpired =>
      'This link has expired or was already used. Ask for a new one.';

  @override
  String get noAccessTitle => 'No project access yet';

  @override
  String get noAccessBody =>
      'Your account isn\'t on any project. Ask a project Admin to add you.';

  @override
  String get signOut => 'Sign out';
}
