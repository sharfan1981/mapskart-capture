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
  String get setPasswordCodeBody =>
      'Your account uses 2-step sign-in. Enter the 6-digit code from your authenticator app to save your new password.';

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

  @override
  String get listSeparator => ' · ';

  @override
  String reviewHeading(String tag, String species) {
    return '$tag · $species';
  }

  @override
  String reviewCapturedBy(String name) {
    return 'captured by $name';
  }

  @override
  String reviewCapturedByOn(String name, String device) {
    return 'captured by $name on $device';
  }

  @override
  String reviewOnDevice(String device) {
    return 'on $device';
  }

  @override
  String reviewSynced(String time) {
    return 'synced $time';
  }

  @override
  String reviewQueuePosition(int n, int total) {
    return '$n of $total in queue';
  }

  @override
  String reviewQueueCount(int total) {
    return '$total in queue';
  }

  @override
  String get reviewStale => 'This tree changed. It was reloaded.';

  @override
  String get reviewNotFoundTitle => 'Tree not found';

  @override
  String get reviewNotFoundBody =>
      'It may have been removed, or it belongs to a project you can\'t see.';

  @override
  String get reviewBackToRecords => 'Back to tree records';

  @override
  String get reviewLoadFailed => 'Couldn\'t load this tree.';

  @override
  String get photosTitle => 'Photos';

  @override
  String get photoFullTree => 'Full tree';

  @override
  String get photoTrunk => 'Trunk';

  @override
  String get photoCanopy => 'Canopy';

  @override
  String get photoTag => 'Tag';

  @override
  String get photoLeaf => 'Leaf';

  @override
  String get photoBark => 'Bark';

  @override
  String get photoUnavailable => 'Photo unavailable';

  @override
  String get photoNone => 'No photos synced yet.';

  @override
  String photoOpen(String kind) {
    return 'Open $kind photo';
  }

  @override
  String get photoClose => 'Close';

  @override
  String get speciesTitle => 'Species check · Pl@ntNet';

  @override
  String get speciesCollectorChose => 'Collector chose';

  @override
  String speciesRecheck(String organs) {
    return 'Check again with $organs';
  }

  @override
  String get organLeaf => 'leaf';

  @override
  String get organBark => 'bark';

  @override
  String organsBoth(String first, String second) {
    return '$first + $second';
  }

  @override
  String get speciesRecheckNeedsPhoto => 'Needs a leaf or bark photo';

  @override
  String get speciesNotConfigured =>
      'Species check isn\'t set up on the server';

  @override
  String get speciesRetry => 'Couldn\'t run the species check. Try again.';

  @override
  String get speciesNoMatch => 'No match';

  @override
  String speciesCheckedHere(String time, String organs) {
    return 'Checked again here · $time · $organs';
  }

  @override
  String speciesCheckedPhone(String time, String organs) {
    return 'Run on the collector\'s phone · $time · $organs';
  }

  @override
  String get speciesFromPlantNet => 'Chosen on the phone from a Pl@ntNet match';

  @override
  String get speciesFromSearch => 'Chosen on the phone from the species list';

  @override
  String get speciesNone => 'No species recorded.';

  @override
  String get speciesDifferent =>
      'Different from the collector: added to the send-back note.';

  @override
  String speciesAgrees(String percent) {
    return 'The check agrees with the collector ($percent).';
  }

  @override
  String get speciesDisagrees =>
      'The top match differs from the collector\'s choice.';

  @override
  String get speciesAttribution =>
      'Species identification based on the Pl@ntNet recognition API · Malesia flora';

  @override
  String percentValue(int n) {
    return '$n%';
  }

  @override
  String speciesNoteLine(String sci, String local) {
    return 'Species: please check against $sci ($local).';
  }

  @override
  String speciesNoteLineNoLocal(String sci) {
    return 'Species: please check against $sci.';
  }

  @override
  String speciesPick(String sci) {
    return 'Pick $sci';
  }

  @override
  String get measurementsTitle => 'Measurements';

  @override
  String get measureHeight => 'Height';

  @override
  String get measureDbh => 'DBH';

  @override
  String get measureCanopyNs => 'Canopy N–S';

  @override
  String get measureCanopyEw => 'Canopy E–W';

  @override
  String get heightByClinometer => 'Clinometer';

  @override
  String get heightByLaser => 'Laser rangefinder';

  @override
  String get heightByManual => 'Typed in';

  @override
  String get measuredOnPhoto => 'Measured on photo';

  @override
  String dbhFromGirth(String cm) {
    return 'From girth $cm cm';
  }

  @override
  String get qcTitle => 'QC checks from the phone';

  @override
  String get qcNone => 'No QC results.';

  @override
  String get qcPhotos => 'Required photos';

  @override
  String get qcGps => 'GPS accuracy';

  @override
  String get qcHeight => 'Height';

  @override
  String get qcCanopy => 'Canopy';

  @override
  String get qcDbh => 'DBH';

  @override
  String get qcProportion => 'DBH vs height';

  @override
  String get qcSpecies => 'Species';

  @override
  String get qcCondition => 'Condition';

  @override
  String get qcPassed => 'Passed';

  @override
  String qcMissingPhotos(String kinds) {
    return 'Missing: $kinds';
  }

  @override
  String get qcDetailMissing => 'Missing';

  @override
  String get qcDetailOutOfRange => 'Outside the expected range';

  @override
  String get qcDetailTyped => 'Typed in, not from GPS';

  @override
  String get qcDetailTooCoarse => 'Not accurate enough';

  @override
  String get qcDetailConfirmed => 'Confirmed by the collector';

  @override
  String get qcDetailUnconfirmed => 'Not confirmed by the collector';

  @override
  String get conditionTitle => 'Condition & location';

  @override
  String conditionHealth(String value) {
    return 'Health: $value';
  }

  @override
  String conditionRisk(String value) {
    return 'Risk: $value';
  }

  @override
  String get healthGood => 'Good';

  @override
  String get healthFair => 'Fair';

  @override
  String get healthPoor => 'Poor';

  @override
  String get riskLow => 'Low';

  @override
  String get riskModerate => 'Moderate';

  @override
  String get riskHigh => 'High';

  @override
  String get defectLean => 'Lean';

  @override
  String get defectCavity => 'Cavity';

  @override
  String get defectDeadBranches => 'Dead branches';

  @override
  String get defectCracks => 'Cracks';

  @override
  String get defectRootDamage => 'Root damage';

  @override
  String get defectFungi => 'Fungi';

  @override
  String get defectPests => 'Pests';

  @override
  String get defectTouchesWires => 'Touches wires';

  @override
  String conditionLean(String deg, String toward) {
    return 'Lean $deg° to $toward';
  }

  @override
  String conditionLeanNoDirection(String deg) {
    return 'Lean $deg°';
  }

  @override
  String locationWithAccuracy(String lat, String lng, String accuracy) {
    return '$lat, $lng · ±$accuracy m';
  }

  @override
  String locationOnly(String lat, String lng) {
    return '$lat, $lng';
  }

  @override
  String get locationNone => 'No location recorded';

  @override
  String get decisionTitle => 'Your decision';

  @override
  String get decisionApprove => 'Approve';

  @override
  String decisionSendBackTo(String name) {
    return 'Send back to $name';
  }

  @override
  String get decisionSendBackCollector => 'Send back to the collector';

  @override
  String get decisionNoteLabel => 'What should the collector fix?';

  @override
  String get decisionNoteRequired => 'Write what the collector should fix.';

  @override
  String decisionNoteHelpNamed(String name) {
    return 'It appears on $name\'s phone as a task at next sync. The field data is never changed here.';
  }

  @override
  String get decisionNoteHelp =>
      'It appears on the collector\'s phone as a task at next sync. The field data is never changed here.';

  @override
  String get decisionConfirmApprove => 'Approve tree';

  @override
  String get decisionConfirmSendBack => 'Send back';

  @override
  String get decisionDoneApproved =>
      'Approved · it now counts in reports and exports.';

  @override
  String decisionDoneSentBackTo(String name) {
    return 'Sent back to $name · it appears on their phone at next sync.';
  }

  @override
  String get decisionDoneSentBack =>
      'Sent back · it appears on the collector\'s phone at next sync.';

  @override
  String get decisionNext => 'Next in queue';

  @override
  String get decisionQueueEmpty => 'Nothing else is waiting for review.';

  @override
  String get decisionForbidden => 'You can\'t review trees in this project.';

  @override
  String get decisionNeedsAal2 => 'Sign in again with 2-step to review.';

  @override
  String get latestNoteTitle => 'Note from your Admin';

  @override
  String get historyTitle => 'Record history';

  @override
  String historyCaptured(String name, String time) {
    return 'Captured by $name · $time';
  }

  @override
  String historyApp(String version) {
    return 'App v$version';
  }

  @override
  String historySynced(int n, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n photos',
      one: '1 photo',
      zero: 'no photos',
    );
    return 'Synced with $_temp0 · $time';
  }

  @override
  String historyQcFlag(String check) {
    return 'QC flag · $check';
  }

  @override
  String historyApproved(String name, String time) {
    return 'Approved by $name · $time';
  }

  @override
  String historySentBack(String name, String time) {
    return 'Sent back by $name · $time';
  }

  @override
  String historyResubmitted(String time) {
    return 'Fixed on the phone and synced again · $time';
  }

  @override
  String historyNew(String time) {
    return 'Marked new · $time';
  }

  @override
  String get historyReviewerUnknown => 'an Admin';

  @override
  String get historyCollectorUnknown => 'the collector';

  @override
  String historySpeciesHere(String name, String organs, String time) {
    return 'Species checked again by $name · $organs · $time';
  }

  @override
  String historySpeciesPhone(String organs, String time) {
    return 'Species checked on the phone · $organs · $time';
  }

  @override
  String historySpeciesTop(String sci, String percent) {
    return 'Top match: $sci ($percent)';
  }

  @override
  String get historyWaiting => 'Waiting for Admin review';

  @override
  String get peopleTitle => 'Users & access';

  @override
  String get peopleSubtitle =>
      'A person gets one role per project. The same login works on the phone app and here.';

  @override
  String get peopleInvite => 'Invite people';

  @override
  String peopleChipEveryone(int n) {
    return 'Everyone $n';
  }

  @override
  String peopleChipSuperAdmins(int n) {
    return 'Super Admins $n';
  }

  @override
  String peopleChipAdmins(int n) {
    return 'Admins $n';
  }

  @override
  String peopleChipUsers(int n) {
    return 'Users $n';
  }

  @override
  String get peopleColPerson => 'Person';

  @override
  String get peopleColRoles => 'Projects and role';

  @override
  String get peopleColLastActive => 'Last active';

  @override
  String get peopleColStatus => 'Status';

  @override
  String get peopleColActions => 'Actions';

  @override
  String peopleRoleChip(String project, String role) {
    return '$project · $role';
  }

  @override
  String get peopleSuperAdminChip => 'Super Admin · all projects';

  @override
  String get peopleNoProject => 'No project';

  @override
  String get peopleStatusActive => 'Active';

  @override
  String get peopleStatusInvited => 'Invited';

  @override
  String get peopleEdit => 'Edit';

  @override
  String peopleEditPerson(String name) {
    return 'Edit $name';
  }

  @override
  String get peopleEmpty => 'Nobody here yet.';

  @override
  String get peopleEmptyFilter => 'Nobody with this role.';

  @override
  String get peopleNotForYou => 'Only Admins manage people.';

  @override
  String peopleStaffId(String id) {
    return 'Staff ID $id';
  }

  @override
  String get matrixTitle => 'What each role can do';

  @override
  String get matrixPermission => 'Permission';

  @override
  String get matrixSeeProjects => 'See projects';

  @override
  String get matrixCapture => 'Capture trees on the phone';

  @override
  String get matrixSeeRecords => 'See tree records';

  @override
  String get matrixApprove => 'Approve or send back records';

  @override
  String get matrixExport => 'Export CSV, GIS files, PDF reports';

  @override
  String get matrixInvite => 'Invite and remove people';

  @override
  String get matrixSetup => 'Set zones, species list, QC rules';

  @override
  String get matrixCreateProjects => 'Create projects and organisations';

  @override
  String get matrixMakeAdmin => 'Make someone an Admin';

  @override
  String get matrixAudit => 'Audit log, all devices, delete data';

  @override
  String get matrixAll => 'All';

  @override
  String get matrixAssigned => 'Assigned';

  @override
  String get matrixYes => 'Yes';

  @override
  String get matrixNo => 'No';

  @override
  String get matrixProject => 'Project';

  @override
  String get matrixOwnPlusMap => 'Own + project map';

  @override
  String get matrixAnyone => 'Anyone';

  @override
  String get matrixUsersInProject => 'Users in project';

  @override
  String get inviteTitle => 'Invite people';

  @override
  String get inviteNameLabel => 'Name';

  @override
  String get inviteHowLabel => 'How they sign in';

  @override
  String get inviteModeStaff => 'Staff ID + temporary password';

  @override
  String get inviteModeStaffHelp =>
      'For collectors with no email. You give them the password; they change it at first sign-in.';

  @override
  String get inviteModeEmail => 'Email invite';

  @override
  String get inviteModeEmailHelp =>
      'They get an email link and choose their own password.';

  @override
  String get inviteStaffIdLabel => 'Staff ID';

  @override
  String get inviteStaffIdHint => 'e.g. AR01';

  @override
  String get inviteStaffIdInvalid =>
      'Use 2 to 64 letters or digits, with no spaces or @.';

  @override
  String get inviteEmailLabel => 'Email';

  @override
  String get inviteEmailInvalid => 'Enter a valid email.';

  @override
  String get inviteProjectLabel => 'Project';

  @override
  String get inviteRoleLabel => 'Role';

  @override
  String get inviteSubmit => 'Invite';

  @override
  String get inviteExistingLink => 'Add someone already in your organisation';

  @override
  String get inviteNewLink => 'Invite someone new';

  @override
  String get inviteExistingTitle => 'Add from your organisation';

  @override
  String get inviteNoCandidates =>
      'Everyone in your organisation is already in this project.';

  @override
  String get inviteAdd => 'Add to project';

  @override
  String get invitePickPerson => 'Pick a person.';

  @override
  String get dialogCancel => 'Cancel';

  @override
  String get dialogDone => 'Done';

  @override
  String createdStaffTitle(String name) {
    return '$name can sign in now';
  }

  @override
  String get createdStaffBody =>
      'Give them their staff ID and this temporary password. It is shown only once: they choose a new one at first sign-in.';

  @override
  String get createdEmailTitle => 'Invitation sent';

  @override
  String createdEmailBody(String email) {
    return '$email gets a link to choose a password.';
  }

  @override
  String createdCode(String code) {
    return 'Collector code: $code';
  }

  @override
  String addedTitle(String name) {
    return '$name was added';
  }

  @override
  String get tempPasswordLabel => 'Temporary password';

  @override
  String get copyPassword => 'Copy';

  @override
  String get copiedPassword => 'Copied';

  @override
  String get personProjectsTitle => 'Projects';

  @override
  String get personRemove => 'Remove';

  @override
  String personRemoveFrom(String project) {
    return 'Remove from $project';
  }

  @override
  String personRemoveTitle(String name, String project) {
    return 'Remove $name from $project?';
  }

  @override
  String get personRemoveBody =>
      'They can no longer see or capture trees in this project. The trees they captured stay.';

  @override
  String get personResetPassword => 'Reset password';

  @override
  String personResetTitle(String name) {
    return 'Reset $name\'s password?';
  }

  @override
  String get personResetBody =>
      'Their current password stops working. You get a temporary password to give them, and they change it at next sign-in.';

  @override
  String get personResetDoneTitle => 'New temporary password';

  @override
  String personResetDoneBody(String name) {
    return 'Give it to $name. It is shown only once: they choose a new one at next sign-in.';
  }

  @override
  String personResetFlagNotSet(String name) {
    return 'The password is set, but $name won\'t be asked to change it. Ask them to change it themselves after they sign in.';
  }

  @override
  String personRoleIn(String project) {
    return 'Role in $project';
  }

  @override
  String get personClose => 'Close';

  @override
  String get peopleErrForbidden => 'You can\'t change this person\'s access.';

  @override
  String get peopleErrNeedsAal2 =>
      'Confirm 2-step sign-in again, then try once more.';

  @override
  String get peopleErrStaffIdTaken => 'That staff ID is already in use.';

  @override
  String get peopleErrEmailTaken =>
      'Someone already has an account with that email.';

  @override
  String get peopleErrAlreadyMember => 'This person is already in the project.';

  @override
  String get peopleErrCodeConflict =>
      'Couldn\'t give this person a collector code. Try again.';

  @override
  String get peopleErrInvalid => 'Check the details and try again.';

  @override
  String get peopleErrNotFound => 'That person or project no longer exists.';

  @override
  String get peopleErrUnauthorized => 'Your session ended. Sign in again.';
}
