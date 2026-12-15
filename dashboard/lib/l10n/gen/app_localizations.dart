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

  /// No description provided for @treePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Tree {id}'**
  String treePlaceholder(String id);

  /// No description provided for @screenComingSoon.
  ///
  /// In en, this message translates to:
  /// **'This screen arrives in a later update.'**
  String get screenComingSoon;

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
