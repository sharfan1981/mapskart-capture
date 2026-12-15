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

  @override
  String get brandTagline => 'Tree Inventory';

  @override
  String get navOverview => 'Overview';

  @override
  String get navRecords => 'Map & tree records';

  @override
  String get navReviewQueue => 'Review queue';

  @override
  String get navMyFixes => 'My fixes';

  @override
  String get navPeople => 'Users & access';

  @override
  String get navMain => 'Main';

  @override
  String get scopeLabelAll => 'Scope';

  @override
  String get scopeLabelProject => 'Project';

  @override
  String get scopeAllProjects => 'All projects';

  @override
  String get roleSuperAdmin => 'Super Admin';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleUser => 'User';

  @override
  String roleInScope(String role, String scope) {
    return '$role · $scope';
  }

  @override
  String get statusApproved => 'Approved';

  @override
  String get statusNew => 'New';

  @override
  String get statusQcFlag => 'QC flag';

  @override
  String get statusSentBack => 'Sent back';

  @override
  String chipAll(int count) {
    return 'All $count';
  }

  @override
  String chipStatus(String label, int count) {
    return '$label $count';
  }

  @override
  String get recordsTitle => 'Tree records';

  @override
  String reviewQueueSubtitle(String scope) {
    return '$scope · waiting for review, oldest synced first';
  }

  @override
  String recordsSubtitle(String scope, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString trees',
      one: '1 tree',
    );
    return '$scope · $_temp0';
  }

  @override
  String get filterZone => 'Zone';

  @override
  String get allZones => 'All zones';

  @override
  String get filterCollector => 'Collector';

  @override
  String get allCollectors => 'All collectors';

  @override
  String get filterPeriod => 'Period';

  @override
  String get periodAllTime => 'All time';

  @override
  String get periodLast14Days => 'Last 14 days';

  @override
  String get periodLast30Days => 'Last 30 days';

  @override
  String get colTag => 'Tag';

  @override
  String get colSpecies => 'Species';

  @override
  String get colHeight => 'Height';

  @override
  String get colDbh => 'DBH';

  @override
  String get colCollector => 'Collector';

  @override
  String get colSynced => 'Synced';

  @override
  String get colStatus => 'Status';

  @override
  String heightValue(String metres) {
    return '$metres m';
  }

  @override
  String dbhValue(String cm) {
    return '$cm cm';
  }

  @override
  String get noValue => '—';

  @override
  String pagerShowing(int from, int to, int total) {
    final intl.NumberFormat fromNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String fromString = fromNumberFormat.format(from);
    final intl.NumberFormat toNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String toString = toNumberFormat.format(to);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Showing $fromString–$toString of $totalString';
  }

  @override
  String pagerPage(int page, int pages) {
    return 'Page $page of $pages';
  }

  @override
  String get pagerPrevious => 'Previous page';

  @override
  String get pagerNext => 'Next page';

  @override
  String get recordsEmpty => 'No trees match these filters.';

  @override
  String get loadRetry => 'Try again';

  @override
  String mapCapNote(int shown, int total) {
    final intl.NumberFormat shownNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String shownString = shownNumberFormat.format(shown);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Showing $shownString of $totalString on the map';
  }

  @override
  String get mapLayersButton => 'Basemap and layers';

  @override
  String get basemapTitle => 'Basemap';

  @override
  String get basemapOsm => 'OpenStreetMap';

  @override
  String get basemapOsmNote => 'Free · no key';

  @override
  String get basemapOsmShort => 'Streets';

  @override
  String get basemapMapboxStreets => 'Mapbox Streets';

  @override
  String get basemapMapboxSatellite => 'Mapbox Satellite';

  @override
  String get basemapGoogleRoadmap => 'Google Roadmap';

  @override
  String get basemapGoogleSatellite => 'Google Satellite';

  @override
  String get basemapDrone => 'Project drone imagery';

  @override
  String get basemapGrid => 'Plain grid';

  @override
  String get basemapGridNote => 'No tiles · fastest';

  @override
  String get basemapGridShort => 'Grid';

  @override
  String get basemapNeedsKey =>
      'Needs the organisation key, coming in a later update';

  @override
  String get mapShowOn => 'Show on map';

  @override
  String get mapZoneOutlines => 'Zone outlines';

  @override
  String get mapTreeTags => 'Tree tags';

  @override
  String get treeOpen => 'Open';

  @override
  String treeMeasures(String height, String dbh, String collector) {
    return 'H $height · DBH $dbh · $collector';
  }

  @override
  String treePinLabel(String tag, String status) {
    return '$tag, $status';
  }

  @override
  String treePlaceholder(String id) {
    return 'Tree $id';
  }

  @override
  String get screenComingSoon => 'This screen arrives in a later update.';

  @override
  String overviewTitleUser(String project) {
    return 'My work · $project';
  }

  @override
  String overviewSubAll(int projects, int trees) {
    final intl.NumberFormat treesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String treesString = treesNumberFormat.format(trees);

    String _temp0 = intl.Intl.pluralLogic(
      projects,
      locale: localeName,
      other: '$projects projects',
      one: '1 project',
    );
    String _temp1 = intl.Intl.pluralLogic(
      trees,
      locale: localeName,
      other: '$treesString trees',
      one: '1 tree',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String overviewSubAdmin(int zones, int collectors) {
    String _temp0 = intl.Intl.pluralLogic(
      zones,
      locale: localeName,
      other: '$zones zones',
      one: '1 zone',
    );
    String _temp1 = intl.Intl.pluralLogic(
      collectors,
      locale: localeName,
      other: '$collectors collectors',
      one: '1 collector',
    );
    return 'Project overview · $_temp0 · $_temp1';
  }

  @override
  String overviewSubUser(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'You have $n trees sent back to fix',
      one: 'You have 1 tree sent back to fix',
      zero: 'Nothing is sent back to you',
    );
    return '$_temp0';
  }

  @override
  String get kpiCaptured => 'Trees captured';

  @override
  String get kpiWaiting => 'Waiting for review';

  @override
  String get kpiNotSynced => 'Records not synced';

  @override
  String get kpiMyCaptured => 'Trees I captured';

  @override
  String get kpiMySentBack => 'Sent back to fix';

  @override
  String get kpiMyWaiting => 'Waiting on my phone';

  @override
  String kpiNoteWeekAdmin(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '+$nString this week';
  }

  @override
  String kpiNoteWeekUser(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString this week';
  }

  @override
  String kpiNotePercent(String percent) {
    return '$percent% of captured';
  }

  @override
  String kpiNoteFlagged(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString flagged by QC';
  }

  @override
  String get kpiNoteOnPhones => 'Still on phones';

  @override
  String get kpiNoteApprovedUser => 'Approved by your Admin';

  @override
  String get kpiNoteOpenOnPhone => 'Open on your phone';

  @override
  String get kpiNoteAllSynced => 'All synced';

  @override
  String get kpiNoteSyncSoon => 'Open the app to sync';

  @override
  String chartTitle(String scope) {
    return 'Trees captured per day · $scope';
  }

  @override
  String get chartScopeAll => 'all projects';

  @override
  String get chartScopeProject => 'this project';

  @override
  String get chartScopeMine => 'my trees';

  @override
  String get chartSubtitle => 'Last 14 days · today highlighted';

  @override
  String chartBarLabel(String day, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n trees',
      one: '1 tree',
    );
    return '$day: $_temp0';
  }

  @override
  String get chartEmpty => 'No trees captured yet.';

  @override
  String get attentionTitle => 'Needs attention';

  @override
  String get attentionTitleUser => 'Sent back to me';

  @override
  String get attentionEmpty => 'Nothing needs attention right now.';

  @override
  String get attentionEmptyUser => 'Nothing is sent back to you.';

  @override
  String get mapPreviewTitle => 'Map';

  @override
  String get mapOpen => 'Open map';

  @override
  String get tableProjects => 'Projects';

  @override
  String get tableCollectors => 'Collectors';

  @override
  String get tableColProject => 'Project';

  @override
  String get tableColCollector => 'Collector';

  @override
  String get tableColTrees => 'Trees';

  @override
  String get tableColFixes => 'To fix';

  @override
  String get tableColSynced => 'Last sync';

  @override
  String projectOrgZones(String organisation, int zones) {
    String _temp0 = intl.Intl.pluralLogic(
      zones,
      locale: localeName,
      other: '$zones zones',
      one: '1 zone',
    );
    return '$organisation · $_temp0';
  }

  @override
  String projectZonesOnly(int zones) {
    String _temp0 = intl.Intl.pluralLogic(
      zones,
      locale: localeName,
      other: '$zones zones',
      one: '1 zone',
    );
    return '$_temp0';
  }

  @override
  String get syncNever => 'Never';

  @override
  String get syncJustNow => 'Just now';

  @override
  String syncMinutes(int n) {
    return '$n min ago';
  }

  @override
  String syncHours(int n) {
    return '$n h ago';
  }

  @override
  String syncDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get overviewCtaMyFixes => 'Open my fixes';
}
