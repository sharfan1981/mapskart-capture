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

  /// No description provided for @setPasswordCodeBody.
  ///
  /// In en, this message translates to:
  /// **'Your account uses 2-step sign-in. Enter the 6-digit code from your authenticator app to save your new password.'**
  String get setPasswordCodeBody;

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

  /// No description provided for @brandTagline.
  ///
  /// In en, this message translates to:
  /// **'Tree Inventory'**
  String get brandTagline;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navRecords.
  ///
  /// In en, this message translates to:
  /// **'Map & tree records'**
  String get navRecords;

  /// No description provided for @navReviewQueue.
  ///
  /// In en, this message translates to:
  /// **'Review queue'**
  String get navReviewQueue;

  /// No description provided for @navMyFixes.
  ///
  /// In en, this message translates to:
  /// **'My fixes'**
  String get navMyFixes;

  /// No description provided for @navPeople.
  ///
  /// In en, this message translates to:
  /// **'Users & access'**
  String get navPeople;

  /// No description provided for @navMain.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get navMain;

  /// No description provided for @scopeLabelAll.
  ///
  /// In en, this message translates to:
  /// **'Scope'**
  String get scopeLabelAll;

  /// No description provided for @scopeLabelProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get scopeLabelProject;

  /// No description provided for @scopeAllProjects.
  ///
  /// In en, this message translates to:
  /// **'All projects'**
  String get scopeAllProjects;

  /// No description provided for @roleSuperAdmin.
  ///
  /// In en, this message translates to:
  /// **'Super Admin'**
  String get roleSuperAdmin;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @roleUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get roleUser;

  /// No description provided for @roleInScope.
  ///
  /// In en, this message translates to:
  /// **'{role} · {scope}'**
  String roleInScope(String role, String scope);

  /// No description provided for @statusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statusApproved;

  /// No description provided for @statusNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get statusNew;

  /// No description provided for @statusQcFlag.
  ///
  /// In en, this message translates to:
  /// **'QC flag'**
  String get statusQcFlag;

  /// No description provided for @statusSentBack.
  ///
  /// In en, this message translates to:
  /// **'Sent back'**
  String get statusSentBack;

  /// No description provided for @chipAll.
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String chipAll(int count);

  /// No description provided for @chipStatus.
  ///
  /// In en, this message translates to:
  /// **'{label} {count}'**
  String chipStatus(String label, int count);

  /// No description provided for @recordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tree records'**
  String get recordsTitle;

  /// No description provided for @reviewQueueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{scope} · waiting for review, oldest synced first'**
  String reviewQueueSubtitle(String scope);

  /// No description provided for @recordsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{scope} · {count, plural, =1{1 tree} other{{count} trees}}'**
  String recordsSubtitle(String scope, int count);

  /// No description provided for @filterZone.
  ///
  /// In en, this message translates to:
  /// **'Zone'**
  String get filterZone;

  /// No description provided for @allZones.
  ///
  /// In en, this message translates to:
  /// **'All zones'**
  String get allZones;

  /// No description provided for @filterCollector.
  ///
  /// In en, this message translates to:
  /// **'Collector'**
  String get filterCollector;

  /// No description provided for @allCollectors.
  ///
  /// In en, this message translates to:
  /// **'All collectors'**
  String get allCollectors;

  /// No description provided for @filterPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get filterPeriod;

  /// No description provided for @periodAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get periodAllTime;

  /// No description provided for @periodLast14Days.
  ///
  /// In en, this message translates to:
  /// **'Last 14 days'**
  String get periodLast14Days;

  /// No description provided for @periodLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get periodLast30Days;

  /// No description provided for @colTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get colTag;

  /// No description provided for @colSpecies.
  ///
  /// In en, this message translates to:
  /// **'Species'**
  String get colSpecies;

  /// No description provided for @colHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get colHeight;

  /// No description provided for @colDbh.
  ///
  /// In en, this message translates to:
  /// **'DBH'**
  String get colDbh;

  /// No description provided for @colCollector.
  ///
  /// In en, this message translates to:
  /// **'Collector'**
  String get colCollector;

  /// No description provided for @colSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get colSynced;

  /// No description provided for @colStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get colStatus;

  /// No description provided for @heightValue.
  ///
  /// In en, this message translates to:
  /// **'{metres} m'**
  String heightValue(String metres);

  /// No description provided for @dbhValue.
  ///
  /// In en, this message translates to:
  /// **'{cm} cm'**
  String dbhValue(String cm);

  /// No description provided for @noValue.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get noValue;

  /// No description provided for @pagerShowing.
  ///
  /// In en, this message translates to:
  /// **'Showing {from}–{to} of {total}'**
  String pagerShowing(int from, int to, int total);

  /// No description provided for @pagerPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {pages}'**
  String pagerPage(int page, int pages);

  /// No description provided for @pagerPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get pagerPrevious;

  /// No description provided for @pagerNext.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get pagerNext;

  /// No description provided for @recordsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No trees match these filters.'**
  String get recordsEmpty;

  /// No description provided for @loadRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get loadRetry;

  /// No description provided for @mapCapNote.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total} on the map'**
  String mapCapNote(int shown, int total);

  /// No description provided for @mapLayersButton.
  ///
  /// In en, this message translates to:
  /// **'Basemap and layers'**
  String get mapLayersButton;

  /// No description provided for @basemapTitle.
  ///
  /// In en, this message translates to:
  /// **'Basemap'**
  String get basemapTitle;

  /// No description provided for @basemapOsm.
  ///
  /// In en, this message translates to:
  /// **'OpenStreetMap'**
  String get basemapOsm;

  /// No description provided for @basemapOsmNote.
  ///
  /// In en, this message translates to:
  /// **'Free · no key'**
  String get basemapOsmNote;

  /// No description provided for @basemapOsmShort.
  ///
  /// In en, this message translates to:
  /// **'Streets'**
  String get basemapOsmShort;

  /// No description provided for @basemapMapboxStreets.
  ///
  /// In en, this message translates to:
  /// **'Mapbox Streets'**
  String get basemapMapboxStreets;

  /// No description provided for @basemapMapboxSatellite.
  ///
  /// In en, this message translates to:
  /// **'Mapbox Satellite'**
  String get basemapMapboxSatellite;

  /// No description provided for @basemapGoogleRoadmap.
  ///
  /// In en, this message translates to:
  /// **'Google Roadmap'**
  String get basemapGoogleRoadmap;

  /// No description provided for @basemapGoogleSatellite.
  ///
  /// In en, this message translates to:
  /// **'Google Satellite'**
  String get basemapGoogleSatellite;

  /// No description provided for @basemapDrone.
  ///
  /// In en, this message translates to:
  /// **'Project drone imagery'**
  String get basemapDrone;

  /// No description provided for @basemapGrid.
  ///
  /// In en, this message translates to:
  /// **'Plain grid'**
  String get basemapGrid;

  /// No description provided for @basemapGridNote.
  ///
  /// In en, this message translates to:
  /// **'No tiles · fastest'**
  String get basemapGridNote;

  /// No description provided for @basemapGridShort.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get basemapGridShort;

  /// No description provided for @basemapNeedsKey.
  ///
  /// In en, this message translates to:
  /// **'Needs the organisation key, coming in a later update'**
  String get basemapNeedsKey;

  /// No description provided for @mapShowOn.
  ///
  /// In en, this message translates to:
  /// **'Show on map'**
  String get mapShowOn;

  /// No description provided for @mapZoneOutlines.
  ///
  /// In en, this message translates to:
  /// **'Zone outlines'**
  String get mapZoneOutlines;

  /// No description provided for @mapTreeTags.
  ///
  /// In en, this message translates to:
  /// **'Tree tags'**
  String get mapTreeTags;

  /// No description provided for @treeOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get treeOpen;

  /// No description provided for @treeMeasures.
  ///
  /// In en, this message translates to:
  /// **'H {height} · DBH {dbh} · {collector}'**
  String treeMeasures(String height, String dbh, String collector);

  /// No description provided for @treePinLabel.
  ///
  /// In en, this message translates to:
  /// **'{tag}, {status}'**
  String treePinLabel(String tag, String status);

  /// No description provided for @overviewTitleUser.
  ///
  /// In en, this message translates to:
  /// **'My work · {project}'**
  String overviewTitleUser(String project);

  /// No description provided for @overviewSubAll.
  ///
  /// In en, this message translates to:
  /// **'{projects, plural, =1{1 project} other{{projects} projects}} · {trees, plural, =1{1 tree} other{{trees} trees}}'**
  String overviewSubAll(int projects, int trees);

  /// No description provided for @overviewSubAdmin.
  ///
  /// In en, this message translates to:
  /// **'Project overview · {zones, plural, =1{1 zone} other{{zones} zones}} · {collectors, plural, =1{1 collector} other{{collectors} collectors}}'**
  String overviewSubAdmin(int zones, int collectors);

  /// No description provided for @overviewSubUser.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Nothing is sent back to you} =1{You have 1 tree sent back to fix} other{You have {n} trees sent back to fix}}'**
  String overviewSubUser(int n);

  /// No description provided for @kpiCaptured.
  ///
  /// In en, this message translates to:
  /// **'Trees captured'**
  String get kpiCaptured;

  /// No description provided for @kpiWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for review'**
  String get kpiWaiting;

  /// No description provided for @kpiNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Records not synced'**
  String get kpiNotSynced;

  /// No description provided for @kpiMyCaptured.
  ///
  /// In en, this message translates to:
  /// **'Trees I captured'**
  String get kpiMyCaptured;

  /// No description provided for @kpiMySentBack.
  ///
  /// In en, this message translates to:
  /// **'Sent back to fix'**
  String get kpiMySentBack;

  /// No description provided for @kpiMyWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting on my phone'**
  String get kpiMyWaiting;

  /// No description provided for @kpiNoteWeekAdmin.
  ///
  /// In en, this message translates to:
  /// **'+{n} this week'**
  String kpiNoteWeekAdmin(int n);

  /// No description provided for @kpiNoteWeekUser.
  ///
  /// In en, this message translates to:
  /// **'{n} this week'**
  String kpiNoteWeekUser(int n);

  /// No description provided for @kpiNotePercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of captured'**
  String kpiNotePercent(String percent);

  /// No description provided for @kpiNoteFlagged.
  ///
  /// In en, this message translates to:
  /// **'{n} flagged by QC'**
  String kpiNoteFlagged(int n);

  /// No description provided for @kpiNoteOnPhones.
  ///
  /// In en, this message translates to:
  /// **'Still on phones'**
  String get kpiNoteOnPhones;

  /// No description provided for @kpiNoteApprovedUser.
  ///
  /// In en, this message translates to:
  /// **'Approved by your Admin'**
  String get kpiNoteApprovedUser;

  /// No description provided for @kpiNoteOpenOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Open on your phone'**
  String get kpiNoteOpenOnPhone;

  /// No description provided for @kpiNoteAllSynced.
  ///
  /// In en, this message translates to:
  /// **'All synced'**
  String get kpiNoteAllSynced;

  /// No description provided for @kpiNoteSyncSoon.
  ///
  /// In en, this message translates to:
  /// **'Open the app to sync'**
  String get kpiNoteSyncSoon;

  /// No description provided for @chartTitle.
  ///
  /// In en, this message translates to:
  /// **'Trees captured per day · {scope}'**
  String chartTitle(String scope);

  /// No description provided for @chartScopeAll.
  ///
  /// In en, this message translates to:
  /// **'all projects'**
  String get chartScopeAll;

  /// No description provided for @chartScopeProject.
  ///
  /// In en, this message translates to:
  /// **'this project'**
  String get chartScopeProject;

  /// No description provided for @chartScopeMine.
  ///
  /// In en, this message translates to:
  /// **'my trees'**
  String get chartScopeMine;

  /// No description provided for @chartSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Last 14 days · today highlighted'**
  String get chartSubtitle;

  /// No description provided for @chartBarLabel.
  ///
  /// In en, this message translates to:
  /// **'{day}: {n, plural, =1{1 tree} other{{n} trees}}'**
  String chartBarLabel(String day, int n);

  /// No description provided for @chartEmpty.
  ///
  /// In en, this message translates to:
  /// **'No trees captured yet.'**
  String get chartEmpty;

  /// No description provided for @attentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get attentionTitle;

  /// No description provided for @attentionTitleUser.
  ///
  /// In en, this message translates to:
  /// **'Sent back to me'**
  String get attentionTitleUser;

  /// No description provided for @attentionEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing needs attention right now.'**
  String get attentionEmpty;

  /// No description provided for @attentionEmptyUser.
  ///
  /// In en, this message translates to:
  /// **'Nothing is sent back to you.'**
  String get attentionEmptyUser;

  /// No description provided for @mapPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get mapPreviewTitle;

  /// No description provided for @mapOpen.
  ///
  /// In en, this message translates to:
  /// **'Open map'**
  String get mapOpen;

  /// No description provided for @tableProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get tableProjects;

  /// No description provided for @tableCollectors.
  ///
  /// In en, this message translates to:
  /// **'Collectors'**
  String get tableCollectors;

  /// No description provided for @tableColProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get tableColProject;

  /// No description provided for @tableColCollector.
  ///
  /// In en, this message translates to:
  /// **'Collector'**
  String get tableColCollector;

  /// No description provided for @tableColTrees.
  ///
  /// In en, this message translates to:
  /// **'Trees'**
  String get tableColTrees;

  /// No description provided for @tableColFixes.
  ///
  /// In en, this message translates to:
  /// **'To fix'**
  String get tableColFixes;

  /// No description provided for @tableColSynced.
  ///
  /// In en, this message translates to:
  /// **'Last sync'**
  String get tableColSynced;

  /// No description provided for @projectOrgZones.
  ///
  /// In en, this message translates to:
  /// **'{organisation} · {zones, plural, =1{1 zone} other{{zones} zones}}'**
  String projectOrgZones(String organisation, int zones);

  /// No description provided for @projectZonesOnly.
  ///
  /// In en, this message translates to:
  /// **'{zones, plural, =1{1 zone} other{{zones} zones}}'**
  String projectZonesOnly(int zones);

  /// No description provided for @syncNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get syncNever;

  /// No description provided for @syncJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get syncJustNow;

  /// No description provided for @syncMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n} min ago'**
  String syncMinutes(int n);

  /// No description provided for @syncHours.
  ///
  /// In en, this message translates to:
  /// **'{n} h ago'**
  String syncHours(int n);

  /// No description provided for @syncDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day ago} other{{n} days ago}}'**
  String syncDays(int n);

  /// No description provided for @overviewCtaMyFixes.
  ///
  /// In en, this message translates to:
  /// **'Open my fixes'**
  String get overviewCtaMyFixes;

  /// No description provided for @listSeparator.
  ///
  /// In en, this message translates to:
  /// **' · '**
  String get listSeparator;

  /// No description provided for @reviewHeading.
  ///
  /// In en, this message translates to:
  /// **'{tag} · {species}'**
  String reviewHeading(String tag, String species);

  /// No description provided for @reviewCapturedBy.
  ///
  /// In en, this message translates to:
  /// **'captured by {name}'**
  String reviewCapturedBy(String name);

  /// No description provided for @reviewCapturedByOn.
  ///
  /// In en, this message translates to:
  /// **'captured by {name} on {device}'**
  String reviewCapturedByOn(String name, String device);

  /// No description provided for @reviewOnDevice.
  ///
  /// In en, this message translates to:
  /// **'on {device}'**
  String reviewOnDevice(String device);

  /// No description provided for @reviewSynced.
  ///
  /// In en, this message translates to:
  /// **'synced {time}'**
  String reviewSynced(String time);

  /// No description provided for @reviewQueuePosition.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total} in queue'**
  String reviewQueuePosition(int n, int total);

  /// No description provided for @reviewQueueCount.
  ///
  /// In en, this message translates to:
  /// **'{total} in queue'**
  String reviewQueueCount(int total);

  /// No description provided for @reviewStale.
  ///
  /// In en, this message translates to:
  /// **'This tree changed. It was reloaded.'**
  String get reviewStale;

  /// No description provided for @reviewNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Tree not found'**
  String get reviewNotFoundTitle;

  /// No description provided for @reviewNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'It may have been removed, or it belongs to a project you can\'t see.'**
  String get reviewNotFoundBody;

  /// No description provided for @reviewBackToRecords.
  ///
  /// In en, this message translates to:
  /// **'Back to tree records'**
  String get reviewBackToRecords;

  /// No description provided for @reviewLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this tree.'**
  String get reviewLoadFailed;

  /// No description provided for @photosTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get photosTitle;

  /// No description provided for @photoFullTree.
  ///
  /// In en, this message translates to:
  /// **'Full tree'**
  String get photoFullTree;

  /// No description provided for @photoTrunk.
  ///
  /// In en, this message translates to:
  /// **'Trunk'**
  String get photoTrunk;

  /// No description provided for @photoCanopy.
  ///
  /// In en, this message translates to:
  /// **'Canopy'**
  String get photoCanopy;

  /// No description provided for @photoTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get photoTag;

  /// No description provided for @photoLeaf.
  ///
  /// In en, this message translates to:
  /// **'Leaf'**
  String get photoLeaf;

  /// No description provided for @photoBark.
  ///
  /// In en, this message translates to:
  /// **'Bark'**
  String get photoBark;

  /// No description provided for @photoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Photo unavailable'**
  String get photoUnavailable;

  /// No description provided for @photoNone.
  ///
  /// In en, this message translates to:
  /// **'No photos synced yet.'**
  String get photoNone;

  /// No description provided for @photoOpen.
  ///
  /// In en, this message translates to:
  /// **'Open {kind} photo'**
  String photoOpen(String kind);

  /// No description provided for @photoClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get photoClose;

  /// No description provided for @speciesTitle.
  ///
  /// In en, this message translates to:
  /// **'Species check · Pl@ntNet'**
  String get speciesTitle;

  /// No description provided for @speciesCollectorChose.
  ///
  /// In en, this message translates to:
  /// **'Collector chose'**
  String get speciesCollectorChose;

  /// No description provided for @speciesRecheck.
  ///
  /// In en, this message translates to:
  /// **'Check again with {organs}'**
  String speciesRecheck(String organs);

  /// No description provided for @organLeaf.
  ///
  /// In en, this message translates to:
  /// **'leaf'**
  String get organLeaf;

  /// No description provided for @organBark.
  ///
  /// In en, this message translates to:
  /// **'bark'**
  String get organBark;

  /// No description provided for @organsBoth.
  ///
  /// In en, this message translates to:
  /// **'{first} + {second}'**
  String organsBoth(String first, String second);

  /// No description provided for @speciesRecheckNeedsPhoto.
  ///
  /// In en, this message translates to:
  /// **'Needs a leaf or bark photo'**
  String get speciesRecheckNeedsPhoto;

  /// No description provided for @speciesNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Species check isn\'t set up on the server'**
  String get speciesNotConfigured;

  /// No description provided for @speciesRetry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t run the species check. Try again.'**
  String get speciesRetry;

  /// No description provided for @speciesNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No match'**
  String get speciesNoMatch;

  /// No description provided for @speciesCheckedHere.
  ///
  /// In en, this message translates to:
  /// **'Checked again here · {time} · {organs}'**
  String speciesCheckedHere(String time, String organs);

  /// No description provided for @speciesCheckedPhone.
  ///
  /// In en, this message translates to:
  /// **'Run on the collector\'s phone · {time} · {organs}'**
  String speciesCheckedPhone(String time, String organs);

  /// No description provided for @speciesFromPlantNet.
  ///
  /// In en, this message translates to:
  /// **'Chosen on the phone from a Pl@ntNet match'**
  String get speciesFromPlantNet;

  /// No description provided for @speciesFromSearch.
  ///
  /// In en, this message translates to:
  /// **'Chosen on the phone from the species list'**
  String get speciesFromSearch;

  /// No description provided for @speciesNone.
  ///
  /// In en, this message translates to:
  /// **'No species recorded.'**
  String get speciesNone;

  /// No description provided for @speciesDifferent.
  ///
  /// In en, this message translates to:
  /// **'Different from the collector: added to the send-back note.'**
  String get speciesDifferent;

  /// No description provided for @speciesAgrees.
  ///
  /// In en, this message translates to:
  /// **'The check agrees with the collector ({percent}).'**
  String speciesAgrees(String percent);

  /// No description provided for @speciesDisagrees.
  ///
  /// In en, this message translates to:
  /// **'The top match differs from the collector\'s choice.'**
  String get speciesDisagrees;

  /// No description provided for @speciesAttribution.
  ///
  /// In en, this message translates to:
  /// **'Species identification based on the Pl@ntNet recognition API · Malesia flora'**
  String get speciesAttribution;

  /// No description provided for @percentValue.
  ///
  /// In en, this message translates to:
  /// **'{n}%'**
  String percentValue(int n);

  /// No description provided for @speciesNoteLine.
  ///
  /// In en, this message translates to:
  /// **'Species: please check against {sci} ({local}).'**
  String speciesNoteLine(String sci, String local);

  /// No description provided for @speciesNoteLineNoLocal.
  ///
  /// In en, this message translates to:
  /// **'Species: please check against {sci}.'**
  String speciesNoteLineNoLocal(String sci);

  /// No description provided for @speciesPick.
  ///
  /// In en, this message translates to:
  /// **'Pick {sci}'**
  String speciesPick(String sci);

  /// No description provided for @measurementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Measurements'**
  String get measurementsTitle;

  /// No description provided for @measureHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get measureHeight;

  /// No description provided for @measureDbh.
  ///
  /// In en, this message translates to:
  /// **'DBH'**
  String get measureDbh;

  /// No description provided for @measureCanopyNs.
  ///
  /// In en, this message translates to:
  /// **'Canopy N–S'**
  String get measureCanopyNs;

  /// No description provided for @measureCanopyEw.
  ///
  /// In en, this message translates to:
  /// **'Canopy E–W'**
  String get measureCanopyEw;

  /// No description provided for @heightByClinometer.
  ///
  /// In en, this message translates to:
  /// **'Clinometer'**
  String get heightByClinometer;

  /// No description provided for @heightByLaser.
  ///
  /// In en, this message translates to:
  /// **'Laser rangefinder'**
  String get heightByLaser;

  /// No description provided for @heightByManual.
  ///
  /// In en, this message translates to:
  /// **'Typed in'**
  String get heightByManual;

  /// No description provided for @measuredOnPhoto.
  ///
  /// In en, this message translates to:
  /// **'Measured on photo'**
  String get measuredOnPhoto;

  /// No description provided for @dbhFromGirth.
  ///
  /// In en, this message translates to:
  /// **'From girth {cm} cm'**
  String dbhFromGirth(String cm);

  /// No description provided for @qcTitle.
  ///
  /// In en, this message translates to:
  /// **'QC checks from the phone'**
  String get qcTitle;

  /// No description provided for @qcNone.
  ///
  /// In en, this message translates to:
  /// **'No QC results.'**
  String get qcNone;

  /// No description provided for @qcPhotos.
  ///
  /// In en, this message translates to:
  /// **'Required photos'**
  String get qcPhotos;

  /// No description provided for @qcGps.
  ///
  /// In en, this message translates to:
  /// **'GPS accuracy'**
  String get qcGps;

  /// No description provided for @qcHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get qcHeight;

  /// No description provided for @qcCanopy.
  ///
  /// In en, this message translates to:
  /// **'Canopy'**
  String get qcCanopy;

  /// No description provided for @qcDbh.
  ///
  /// In en, this message translates to:
  /// **'DBH'**
  String get qcDbh;

  /// No description provided for @qcProportion.
  ///
  /// In en, this message translates to:
  /// **'DBH vs height'**
  String get qcProportion;

  /// No description provided for @qcSpecies.
  ///
  /// In en, this message translates to:
  /// **'Species'**
  String get qcSpecies;

  /// No description provided for @qcCondition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get qcCondition;

  /// No description provided for @qcPassed.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get qcPassed;

  /// No description provided for @qcMissingPhotos.
  ///
  /// In en, this message translates to:
  /// **'Missing: {kinds}'**
  String qcMissingPhotos(String kinds);

  /// No description provided for @qcDetailMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get qcDetailMissing;

  /// No description provided for @qcDetailOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Outside the expected range'**
  String get qcDetailOutOfRange;

  /// No description provided for @qcDetailTyped.
  ///
  /// In en, this message translates to:
  /// **'Typed in, not from GPS'**
  String get qcDetailTyped;

  /// No description provided for @qcDetailTooCoarse.
  ///
  /// In en, this message translates to:
  /// **'Not accurate enough'**
  String get qcDetailTooCoarse;

  /// No description provided for @qcDetailConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed by the collector'**
  String get qcDetailConfirmed;

  /// No description provided for @qcDetailUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed by the collector'**
  String get qcDetailUnconfirmed;

  /// No description provided for @conditionTitle.
  ///
  /// In en, this message translates to:
  /// **'Condition & location'**
  String get conditionTitle;

  /// No description provided for @conditionHealth.
  ///
  /// In en, this message translates to:
  /// **'Health: {value}'**
  String conditionHealth(String value);

  /// No description provided for @conditionRisk.
  ///
  /// In en, this message translates to:
  /// **'Risk: {value}'**
  String conditionRisk(String value);

  /// No description provided for @healthGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get healthGood;

  /// No description provided for @healthFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get healthFair;

  /// No description provided for @healthPoor.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get healthPoor;

  /// No description provided for @riskLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get riskLow;

  /// No description provided for @riskModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get riskModerate;

  /// No description provided for @riskHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get riskHigh;

  /// No description provided for @defectLean.
  ///
  /// In en, this message translates to:
  /// **'Lean'**
  String get defectLean;

  /// No description provided for @defectCavity.
  ///
  /// In en, this message translates to:
  /// **'Cavity'**
  String get defectCavity;

  /// No description provided for @defectDeadBranches.
  ///
  /// In en, this message translates to:
  /// **'Dead branches'**
  String get defectDeadBranches;

  /// No description provided for @defectCracks.
  ///
  /// In en, this message translates to:
  /// **'Cracks'**
  String get defectCracks;

  /// No description provided for @defectRootDamage.
  ///
  /// In en, this message translates to:
  /// **'Root damage'**
  String get defectRootDamage;

  /// No description provided for @defectFungi.
  ///
  /// In en, this message translates to:
  /// **'Fungi'**
  String get defectFungi;

  /// No description provided for @defectPests.
  ///
  /// In en, this message translates to:
  /// **'Pests'**
  String get defectPests;

  /// No description provided for @defectTouchesWires.
  ///
  /// In en, this message translates to:
  /// **'Touches wires'**
  String get defectTouchesWires;

  /// No description provided for @conditionLean.
  ///
  /// In en, this message translates to:
  /// **'Lean {deg}° to {toward}'**
  String conditionLean(String deg, String toward);

  /// No description provided for @conditionLeanNoDirection.
  ///
  /// In en, this message translates to:
  /// **'Lean {deg}°'**
  String conditionLeanNoDirection(String deg);

  /// No description provided for @locationWithAccuracy.
  ///
  /// In en, this message translates to:
  /// **'{lat}, {lng} · ±{accuracy} m'**
  String locationWithAccuracy(String lat, String lng, String accuracy);

  /// No description provided for @locationOnly.
  ///
  /// In en, this message translates to:
  /// **'{lat}, {lng}'**
  String locationOnly(String lat, String lng);

  /// No description provided for @locationNone.
  ///
  /// In en, this message translates to:
  /// **'No location recorded'**
  String get locationNone;

  /// No description provided for @decisionTitle.
  ///
  /// In en, this message translates to:
  /// **'Your decision'**
  String get decisionTitle;

  /// No description provided for @decisionApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get decisionApprove;

  /// No description provided for @decisionSendBackTo.
  ///
  /// In en, this message translates to:
  /// **'Send back to {name}'**
  String decisionSendBackTo(String name);

  /// No description provided for @decisionSendBackCollector.
  ///
  /// In en, this message translates to:
  /// **'Send back to the collector'**
  String get decisionSendBackCollector;

  /// No description provided for @decisionNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'What should the collector fix?'**
  String get decisionNoteLabel;

  /// No description provided for @decisionNoteRequired.
  ///
  /// In en, this message translates to:
  /// **'Write what the collector should fix.'**
  String get decisionNoteRequired;

  /// No description provided for @decisionNoteHelpNamed.
  ///
  /// In en, this message translates to:
  /// **'It appears on {name}\'s phone as a task at next sync. The field data is never changed here.'**
  String decisionNoteHelpNamed(String name);

  /// No description provided for @decisionNoteHelp.
  ///
  /// In en, this message translates to:
  /// **'It appears on the collector\'s phone as a task at next sync. The field data is never changed here.'**
  String get decisionNoteHelp;

  /// No description provided for @decisionConfirmApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve tree'**
  String get decisionConfirmApprove;

  /// No description provided for @decisionConfirmSendBack.
  ///
  /// In en, this message translates to:
  /// **'Send back'**
  String get decisionConfirmSendBack;

  /// No description provided for @decisionDoneApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved · it now counts in reports and exports.'**
  String get decisionDoneApproved;

  /// No description provided for @decisionDoneSentBackTo.
  ///
  /// In en, this message translates to:
  /// **'Sent back to {name} · it appears on their phone at next sync.'**
  String decisionDoneSentBackTo(String name);

  /// No description provided for @decisionDoneSentBack.
  ///
  /// In en, this message translates to:
  /// **'Sent back · it appears on the collector\'s phone at next sync.'**
  String get decisionDoneSentBack;

  /// No description provided for @decisionNext.
  ///
  /// In en, this message translates to:
  /// **'Next in queue'**
  String get decisionNext;

  /// No description provided for @decisionQueueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing else is waiting for review.'**
  String get decisionQueueEmpty;

  /// No description provided for @decisionForbidden.
  ///
  /// In en, this message translates to:
  /// **'You can\'t review trees in this project.'**
  String get decisionForbidden;

  /// No description provided for @decisionNeedsAal2.
  ///
  /// In en, this message translates to:
  /// **'Sign in again with 2-step to review.'**
  String get decisionNeedsAal2;

  /// No description provided for @latestNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Note from your Admin'**
  String get latestNoteTitle;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'Record history'**
  String get historyTitle;

  /// No description provided for @historyCaptured.
  ///
  /// In en, this message translates to:
  /// **'Captured by {name} · {time}'**
  String historyCaptured(String name, String time);

  /// No description provided for @historyApp.
  ///
  /// In en, this message translates to:
  /// **'App v{version}'**
  String historyApp(String version);

  /// No description provided for @historySynced.
  ///
  /// In en, this message translates to:
  /// **'Synced with {n, plural, =0{no photos} =1{1 photo} other{{n} photos}} · {time}'**
  String historySynced(int n, String time);

  /// No description provided for @historyQcFlag.
  ///
  /// In en, this message translates to:
  /// **'QC flag · {check}'**
  String historyQcFlag(String check);

  /// No description provided for @historyApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved by {name} · {time}'**
  String historyApproved(String name, String time);

  /// No description provided for @historySentBack.
  ///
  /// In en, this message translates to:
  /// **'Sent back by {name} · {time}'**
  String historySentBack(String name, String time);

  /// No description provided for @historyResubmitted.
  ///
  /// In en, this message translates to:
  /// **'Fixed on the phone and synced again · {time}'**
  String historyResubmitted(String time);

  /// No description provided for @historyNew.
  ///
  /// In en, this message translates to:
  /// **'Marked new · {time}'**
  String historyNew(String time);

  /// No description provided for @historyReviewerUnknown.
  ///
  /// In en, this message translates to:
  /// **'an Admin'**
  String get historyReviewerUnknown;

  /// No description provided for @historyCollectorUnknown.
  ///
  /// In en, this message translates to:
  /// **'the collector'**
  String get historyCollectorUnknown;

  /// No description provided for @historySpeciesHere.
  ///
  /// In en, this message translates to:
  /// **'Species checked again by {name} · {organs} · {time}'**
  String historySpeciesHere(String name, String organs, String time);

  /// No description provided for @historySpeciesPhone.
  ///
  /// In en, this message translates to:
  /// **'Species checked on the phone · {organs} · {time}'**
  String historySpeciesPhone(String organs, String time);

  /// No description provided for @historySpeciesTop.
  ///
  /// In en, this message translates to:
  /// **'Top match: {sci} ({percent})'**
  String historySpeciesTop(String sci, String percent);

  /// No description provided for @historyWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Admin review'**
  String get historyWaiting;

  /// No description provided for @peopleTitle.
  ///
  /// In en, this message translates to:
  /// **'Users & access'**
  String get peopleTitle;

  /// No description provided for @peopleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A person gets one role per project. The same login works on the phone app and here.'**
  String get peopleSubtitle;

  /// No description provided for @peopleInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite people'**
  String get peopleInvite;

  /// No description provided for @peopleChipEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone {n}'**
  String peopleChipEveryone(int n);

  /// No description provided for @peopleChipSuperAdmins.
  ///
  /// In en, this message translates to:
  /// **'Super Admins {n}'**
  String peopleChipSuperAdmins(int n);

  /// No description provided for @peopleChipAdmins.
  ///
  /// In en, this message translates to:
  /// **'Admins {n}'**
  String peopleChipAdmins(int n);

  /// No description provided for @peopleChipUsers.
  ///
  /// In en, this message translates to:
  /// **'Users {n}'**
  String peopleChipUsers(int n);

  /// No description provided for @peopleColPerson.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get peopleColPerson;

  /// No description provided for @peopleColRoles.
  ///
  /// In en, this message translates to:
  /// **'Projects and role'**
  String get peopleColRoles;

  /// No description provided for @peopleColLastActive.
  ///
  /// In en, this message translates to:
  /// **'Last active'**
  String get peopleColLastActive;

  /// No description provided for @peopleColStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get peopleColStatus;

  /// No description provided for @peopleColActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get peopleColActions;

  /// No description provided for @peopleRoleChip.
  ///
  /// In en, this message translates to:
  /// **'{project} · {role}'**
  String peopleRoleChip(String project, String role);

  /// No description provided for @peopleSuperAdminChip.
  ///
  /// In en, this message translates to:
  /// **'Super Admin · all projects'**
  String get peopleSuperAdminChip;

  /// No description provided for @peopleNoProject.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get peopleNoProject;

  /// No description provided for @peopleStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get peopleStatusActive;

  /// No description provided for @peopleStatusInvited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get peopleStatusInvited;

  /// No description provided for @peopleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get peopleEdit;

  /// No description provided for @peopleEditPerson.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String peopleEditPerson(String name);

  /// No description provided for @peopleEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nobody here yet.'**
  String get peopleEmpty;

  /// No description provided for @peopleEmptyFilter.
  ///
  /// In en, this message translates to:
  /// **'Nobody with this role.'**
  String get peopleEmptyFilter;

  /// No description provided for @peopleNotForYou.
  ///
  /// In en, this message translates to:
  /// **'Only Admins manage people.'**
  String get peopleNotForYou;

  /// No description provided for @peopleStaffId.
  ///
  /// In en, this message translates to:
  /// **'Staff ID {id}'**
  String peopleStaffId(String id);

  /// No description provided for @matrixTitle.
  ///
  /// In en, this message translates to:
  /// **'What each role can do'**
  String get matrixTitle;

  /// No description provided for @matrixPermission.
  ///
  /// In en, this message translates to:
  /// **'Permission'**
  String get matrixPermission;

  /// No description provided for @matrixSeeProjects.
  ///
  /// In en, this message translates to:
  /// **'See projects'**
  String get matrixSeeProjects;

  /// No description provided for @matrixCapture.
  ///
  /// In en, this message translates to:
  /// **'Capture trees on the phone'**
  String get matrixCapture;

  /// No description provided for @matrixSeeRecords.
  ///
  /// In en, this message translates to:
  /// **'See tree records'**
  String get matrixSeeRecords;

  /// No description provided for @matrixApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve or send back records'**
  String get matrixApprove;

  /// No description provided for @matrixExport.
  ///
  /// In en, this message translates to:
  /// **'Export CSV, GIS files, PDF reports'**
  String get matrixExport;

  /// No description provided for @matrixInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite and remove people'**
  String get matrixInvite;

  /// No description provided for @matrixSetup.
  ///
  /// In en, this message translates to:
  /// **'Set zones, species list, QC rules'**
  String get matrixSetup;

  /// No description provided for @matrixCreateProjects.
  ///
  /// In en, this message translates to:
  /// **'Create projects and organisations'**
  String get matrixCreateProjects;

  /// No description provided for @matrixMakeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make someone an Admin'**
  String get matrixMakeAdmin;

  /// No description provided for @matrixAudit.
  ///
  /// In en, this message translates to:
  /// **'Audit log, all devices, delete data'**
  String get matrixAudit;

  /// No description provided for @matrixAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get matrixAll;

  /// No description provided for @matrixAssigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned'**
  String get matrixAssigned;

  /// No description provided for @matrixYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get matrixYes;

  /// No description provided for @matrixNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get matrixNo;

  /// No description provided for @matrixProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get matrixProject;

  /// No description provided for @matrixOwnPlusMap.
  ///
  /// In en, this message translates to:
  /// **'Own + project map'**
  String get matrixOwnPlusMap;

  /// No description provided for @matrixAnyone.
  ///
  /// In en, this message translates to:
  /// **'Anyone'**
  String get matrixAnyone;

  /// No description provided for @matrixUsersInProject.
  ///
  /// In en, this message translates to:
  /// **'Users in project'**
  String get matrixUsersInProject;

  /// No description provided for @inviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite people'**
  String get inviteTitle;

  /// No description provided for @inviteNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get inviteNameLabel;

  /// No description provided for @inviteHowLabel.
  ///
  /// In en, this message translates to:
  /// **'How they sign in'**
  String get inviteHowLabel;

  /// No description provided for @inviteModeStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff ID + temporary password'**
  String get inviteModeStaff;

  /// No description provided for @inviteModeStaffHelp.
  ///
  /// In en, this message translates to:
  /// **'For collectors with no email. You give them the password; they change it at first sign-in.'**
  String get inviteModeStaffHelp;

  /// No description provided for @inviteModeEmail.
  ///
  /// In en, this message translates to:
  /// **'Email invite'**
  String get inviteModeEmail;

  /// No description provided for @inviteModeEmailHelp.
  ///
  /// In en, this message translates to:
  /// **'They get an email link and choose their own password.'**
  String get inviteModeEmailHelp;

  /// No description provided for @inviteStaffIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Staff ID'**
  String get inviteStaffIdLabel;

  /// No description provided for @inviteStaffIdHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. AR01'**
  String get inviteStaffIdHint;

  /// No description provided for @inviteStaffIdInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 2 to 64 letters or digits, with no spaces or @.'**
  String get inviteStaffIdInvalid;

  /// No description provided for @inviteEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get inviteEmailLabel;

  /// No description provided for @inviteEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email.'**
  String get inviteEmailInvalid;

  /// No description provided for @inviteProjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get inviteProjectLabel;

  /// No description provided for @inviteRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get inviteRoleLabel;

  /// No description provided for @inviteSubmit.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get inviteSubmit;

  /// No description provided for @inviteExistingLink.
  ///
  /// In en, this message translates to:
  /// **'Add someone already in your organisation'**
  String get inviteExistingLink;

  /// No description provided for @inviteNewLink.
  ///
  /// In en, this message translates to:
  /// **'Invite someone new'**
  String get inviteNewLink;

  /// No description provided for @inviteExistingTitle.
  ///
  /// In en, this message translates to:
  /// **'Add from your organisation'**
  String get inviteExistingTitle;

  /// No description provided for @inviteNoCandidates.
  ///
  /// In en, this message translates to:
  /// **'Everyone in your organisation is already in this project.'**
  String get inviteNoCandidates;

  /// No description provided for @inviteAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to project'**
  String get inviteAdd;

  /// No description provided for @invitePickPerson.
  ///
  /// In en, this message translates to:
  /// **'Pick a person.'**
  String get invitePickPerson;

  /// No description provided for @dialogCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dialogCancel;

  /// No description provided for @dialogDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get dialogDone;

  /// No description provided for @createdStaffTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} can sign in now'**
  String createdStaffTitle(String name);

  /// No description provided for @createdStaffBody.
  ///
  /// In en, this message translates to:
  /// **'Give them their staff ID and this temporary password. It is shown only once: they choose a new one at first sign-in.'**
  String get createdStaffBody;

  /// No description provided for @createdEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent'**
  String get createdEmailTitle;

  /// No description provided for @createdEmailBody.
  ///
  /// In en, this message translates to:
  /// **'{email} gets a link to choose a password.'**
  String createdEmailBody(String email);

  /// No description provided for @createdCode.
  ///
  /// In en, this message translates to:
  /// **'Collector code: {code}'**
  String createdCode(String code);

  /// No description provided for @addedTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} was added'**
  String addedTitle(String name);

  /// No description provided for @tempPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Temporary password'**
  String get tempPasswordLabel;

  /// No description provided for @copyPassword.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyPassword;

  /// No description provided for @copiedPassword.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copiedPassword;

  /// No description provided for @personProjectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get personProjectsTitle;

  /// No description provided for @personRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get personRemove;

  /// No description provided for @personRemoveFrom.
  ///
  /// In en, this message translates to:
  /// **'Remove from {project}'**
  String personRemoveFrom(String project);

  /// No description provided for @personRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from {project}?'**
  String personRemoveTitle(String name, String project);

  /// No description provided for @personRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'They can no longer see or capture trees in this project. The trees they captured stay.'**
  String get personRemoveBody;

  /// No description provided for @personResetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get personResetPassword;

  /// No description provided for @personResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset {name}\'s password?'**
  String personResetTitle(String name);

  /// No description provided for @personResetBody.
  ///
  /// In en, this message translates to:
  /// **'Their current password stops working. You get a temporary password to give them, and they change it at next sign-in.'**
  String get personResetBody;

  /// No description provided for @personResetDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'New temporary password'**
  String get personResetDoneTitle;

  /// No description provided for @personResetDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Give it to {name}. It is shown only once: they choose a new one at next sign-in.'**
  String personResetDoneBody(String name);

  /// No description provided for @personResetFlagNotSet.
  ///
  /// In en, this message translates to:
  /// **'The password is set, but {name} won\'t be asked to change it. Ask them to change it themselves after they sign in.'**
  String personResetFlagNotSet(String name);

  /// No description provided for @personRoleIn.
  ///
  /// In en, this message translates to:
  /// **'Role in {project}'**
  String personRoleIn(String project);

  /// No description provided for @personClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get personClose;

  /// No description provided for @peopleErrForbidden.
  ///
  /// In en, this message translates to:
  /// **'You can\'t change this person\'s access.'**
  String get peopleErrForbidden;

  /// No description provided for @peopleErrNeedsAal2.
  ///
  /// In en, this message translates to:
  /// **'Confirm 2-step sign-in again, then try once more.'**
  String get peopleErrNeedsAal2;

  /// No description provided for @peopleErrStaffIdTaken.
  ///
  /// In en, this message translates to:
  /// **'That staff ID is already in use.'**
  String get peopleErrStaffIdTaken;

  /// No description provided for @peopleErrEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'Someone already has an account with that email.'**
  String get peopleErrEmailTaken;

  /// No description provided for @peopleErrAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'This person is already in the project.'**
  String get peopleErrAlreadyMember;

  /// No description provided for @peopleErrCodeConflict.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t give this person a collector code. Try again.'**
  String get peopleErrCodeConflict;

  /// No description provided for @peopleErrInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the details and try again.'**
  String get peopleErrInvalid;

  /// No description provided for @peopleErrNotFound.
  ///
  /// In en, this message translates to:
  /// **'That person or project no longer exists.'**
  String get peopleErrNotFound;

  /// No description provided for @peopleErrUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your session ended. Sign in again.'**
  String get peopleErrUnauthorized;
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
