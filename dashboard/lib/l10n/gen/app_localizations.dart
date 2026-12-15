import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Mapskart Capture dashboard'**
  String get appName;

  /// No description provided for @unconfiguredTitle.
  ///
  /// In en, this message translates to:
  /// **'This build has no server configured'**
  String get unconfiguredTitle;

  /// No description provided for @unconfiguredBody.
  ///
  /// In en, this message translates to:
  /// **'Build the dashboard with SUPABASE_URL and SUPABASE_ANON_KEY defined, for example with --dart-define-from-file=../config/secrets.json.'**
  String get unconfiguredBody;

  /// No description provided for @homePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get homePlaceholder;

  /// No description provided for @brandName.
  ///
  /// In en, this message translates to:
  /// **'Mapskart Capture'**
  String get brandName;

  /// No description provided for @brandSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tree Inventory dashboard'**
  String get brandSubtitle;

  /// No description provided for @brandHeadline.
  ///
  /// In en, this message translates to:
  /// **'Every tree your field teams capture, reviewed in one place.'**
  String get brandHeadline;

  /// No description provided for @brandBody.
  ///
  /// In en, this message translates to:
  /// **'Records from the Capture app arrive here when phones sync: photos, measurements, species and condition, by project.'**
  String get brandBody;

  /// No description provided for @authFooter.
  ///
  /// In en, this message translates to:
  /// **'Mapskart Pulse'**
  String get authFooter;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use the same account as the Capture app.'**
  String get signInSubtitle;

  /// No description provided for @loginLabel.
  ///
  /// In en, this message translates to:
  /// **'Email or staff ID'**
  String get loginLabel;

  /// No description provided for @loginHint.
  ///
  /// In en, this message translates to:
  /// **'name@company.com or AR01'**
  String get loginHint;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @signInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInButton;

  /// No description provided for @signInHelp.
  ///
  /// In en, this message translates to:
  /// **'Invited to a project? Open the invite email to set your password. No account? Ask your project Admin.'**
  String get signInHelp;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get fieldRequired;

  /// No description provided for @errWrongLogin.
  ///
  /// In en, this message translates to:
  /// **'Wrong email, staff ID or password. Try again.'**
  String get errWrongLogin;

  /// No description provided for @errOffline.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server. Check your connection and try again.'**
  String get errOffline;

  /// No description provided for @errGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errGeneric;

  /// No description provided for @errSamePassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a password different from your current one.'**
  String get errSamePassword;

  /// No description provided for @errWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'That password is too easy to guess. Choose a stronger one.'**
  String get errWeakPassword;

  /// No description provided for @loadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your account'**
  String get loadFailedTitle;

  /// No description provided for @loadFailedRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get loadFailedRetry;

  /// No description provided for @mfaTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your phone'**
  String get mfaTitle;

  /// No description provided for @mfaBody.
  ///
  /// In en, this message translates to:
  /// **'Admins use 2-step sign-in. Enter the 6-digit code from your authenticator app.'**
  String get mfaBody;

  /// No description provided for @mfaCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get mfaCodeLabel;

  /// No description provided for @mfaCodeHint.
  ///
  /// In en, this message translates to:
  /// **'000000'**
  String get mfaCodeHint;

  /// No description provided for @mfaVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify and continue'**
  String get mfaVerify;

  /// No description provided for @mfaWrongCode.
  ///
  /// In en, this message translates to:
  /// **'That code didn\'t work. Check your app and try again.'**
  String get mfaWrongCode;

  /// No description provided for @useDifferentAccount.
  ///
  /// In en, this message translates to:
  /// **'Use a different account'**
  String get useDifferentAccount;

  /// No description provided for @mfaEnrolTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up 2-step sign-in'**
  String get mfaEnrolTitle;

  /// No description provided for @mfaEnrolBody.
  ///
  /// In en, this message translates to:
  /// **'Admins sign in with a code from an authenticator app. Scan this QR code with the app, then enter the 6-digit code it shows.'**
  String get mfaEnrolBody;

  /// No description provided for @mfaEnrolSecretLabel.
  ///
  /// In en, this message translates to:
  /// **'Can\'t scan? Type this key into your app'**
  String get mfaEnrolSecretLabel;

  /// No description provided for @mfaEnrolFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start the set-up. Try again.'**
  String get mfaEnrolFailed;

  /// No description provided for @mfaEnrolRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get mfaEnrolRetry;

  /// No description provided for @changePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Your password was set for you. Choose your own to continue. It works on the Capture app too.'**
  String get changePasswordBody;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmPasswordLabel;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get passwordTooShort;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'The two passwords don\'t match.'**
  String get passwordsDontMatch;

  /// No description provided for @savePassword.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get savePassword;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetTitle;

  /// No description provided for @resetBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll email you a link. The new password works on the Capture app too.'**
  String get resetBody;

  /// No description provided for @resetEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get resetEmailLabel;

  /// No description provided for @resetNoEmailHint.
  ///
  /// In en, this message translates to:
  /// **'No email on your account? Ask your project Admin to reset your password.'**
  String get resetNoEmailHint;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// No description provided for @resetSent.
  ///
  /// In en, this message translates to:
  /// **'If an account exists for that email, a reset link is on its way.'**
  String get resetSent;

  /// No description provided for @backToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignIn;

  /// No description provided for @setPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Set your password'**
  String get setPasswordTitle;

  /// No description provided for @setPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the password you will use from now on.'**
  String get setPasswordBody;

  /// No description provided for @setPasswordLinkExpired.
  ///
  /// In en, this message translates to:
  /// **'This link has expired or was already used. Ask for a new one.'**
  String get setPasswordLinkExpired;

  /// No description provided for @noAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'No project access yet'**
  String get noAccessTitle;

  /// No description provided for @noAccessBody.
  ///
  /// In en, this message translates to:
  /// **'Your account isn\'t on any project. Ask a project Admin to add you.'**
  String get noAccessBody;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
