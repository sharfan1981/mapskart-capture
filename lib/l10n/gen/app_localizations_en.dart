// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Mapskart Capture';

  @override
  String get appSubtitle => 'Tree Inventory · Field app';

  @override
  String get treeInventory => 'Tree Inventory';

  @override
  String get back => 'Back';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get dash => '—';

  @override
  String get fix => 'Fix';

  @override
  String get signInStaffIdLabel => 'Staff ID or email';

  @override
  String get signInStaffIdHint => 'e.g. name@mapskart.com';

  @override
  String get signInPasswordLabel => 'Password';

  @override
  String get signInPasswordHint => 'Enter password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get keepSignedIn => 'Keep me signed in';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get forgotPasswordInfo =>
      'Ask your project manager to reset your password.';

  @override
  String get signInButton => 'Sign in';

  @override
  String get signInOfflineNote =>
      'Sign in once with signal. After that the app works offline in the field and syncs when you\'re back online.';

  @override
  String get needAccount => 'Need an account? Ask your project manager.';

  @override
  String get companyVersion => 'Mapskart Technology Sdn. Bhd. · v1.0';

  @override
  String get signInMissing => 'Enter your staff ID and password.';

  @override
  String get signInFailed =>
      'Couldn\'t sign in. Check your details and try again.';

  @override
  String get signInInvalid => 'Wrong staff ID or password. Try again.';

  @override
  String get signInOffline => 'No connection. Sign in once with signal.';

  @override
  String get signInNoProjects =>
      'Your account isn\'t in any project yet. Ask your project manager.';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleUser => 'Data collector';

  @override
  String get chooseProjectTitle => 'Choose a project';

  @override
  String get chooseProjectSubtitle =>
      'Trees you capture are saved to this project.';

  @override
  String get chooseProjectEmpty =>
      'You\'re not in any project. Ask your project manager.';

  @override
  String get switchProject => 'Switch project';

  @override
  String get changePasswordTitle => 'Set a new password';

  @override
  String get changePasswordSubtitle =>
      'Choose your own password before you start.';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get confirmPasswordLabel => 'Confirm new password';

  @override
  String get passwordTooShort => 'Use at least 8 characters.';

  @override
  String get passwordMismatch => 'The passwords don\'t match.';

  @override
  String get savePassword => 'Save password';

  @override
  String get changePasswordFailed =>
      'Couldn\'t change the password. Try again.';

  @override
  String get settings => 'Settings';

  @override
  String toSync(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count to sync',
      one: '1 to sync',
    );
    return '$_temp0';
  }

  @override
  String get allSynced => 'All synced';

  @override
  String get project => 'Project';

  @override
  String get treesToday => 'Trees today';

  @override
  String get passedQc => 'Passed QC';

  @override
  String get needFix => 'Need a fix';

  @override
  String dailyProgress(int done, int target) {
    return '$done of $target daily target';
  }

  @override
  String get recentTrees => 'Recent trees';

  @override
  String get viewMap => 'View map';

  @override
  String get newTree => 'New tree';

  @override
  String get noTreesYet => 'No trees yet today. Tap New tree to start.';

  @override
  String get statusReady => 'Ready';

  @override
  String get statusFix => 'Fix';

  @override
  String get statusDraft => 'Draft';

  @override
  String heightShort(String value) {
    return 'H $value m';
  }

  @override
  String dbhShort(String value) {
    return 'DBH $value cm';
  }

  @override
  String get speciesNotSet => 'Species not set';

  @override
  String treeTitleNew(String tag) {
    return 'New tree · $tag';
  }

  @override
  String treeTitle(String tag) {
    return 'Tree · $tag';
  }

  @override
  String stepOf(int step, String name) {
    return 'Step $step of 5 · $name';
  }

  @override
  String get stepPhoto => 'Photo & location';

  @override
  String get stepMeasure => 'Measurements';

  @override
  String get stepSpecies => 'Genus & species';

  @override
  String get stepCondition => 'Condition & risk';

  @override
  String get stepReview => 'Check & save';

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
  String get photoNeed => 'Need';

  @override
  String get photoOptional => 'Optional';

  @override
  String takePhotoOf(String kind) {
    return 'Take $kind photo';
  }

  @override
  String capturePrompt(String kind) {
    return 'Take the $kind photo';
  }

  @override
  String get allPhotosTaken => 'All photos taken';

  @override
  String get noPhotoYet => 'No photo yet';

  @override
  String get cameraFailed =>
      'Camera isn\'t available. Check the camera permission.';

  @override
  String get gpsLocation => 'GPS location';

  @override
  String get gpsFromDevice => 'GPS fix';

  @override
  String get gpsTypedIn => 'Typed in';

  @override
  String gpsAccuracy(String meters, String required) {
    return 'Accuracy ±$meters m (needs ±$required m)';
  }

  @override
  String gpsAccuracyUnknown(String required) {
    return 'Accuracy unknown · take a GPS fix (needs ±$required m)';
  }

  @override
  String get gpsNone => 'No location yet';

  @override
  String get takeGpsFix => 'Take GPS fix';

  @override
  String get takingGpsFix => 'Getting GPS fix…';

  @override
  String get typeCoordinates => 'Type in';

  @override
  String get gpsServiceDisabled =>
      'Location is turned off. Turn it on and try again.';

  @override
  String get gpsPermissionDenied =>
      'Location permission denied. Allow it in the phone\'s settings.';

  @override
  String get gpsNoFix =>
      'Couldn\'t get a GPS fix. Move to open sky and try again.';

  @override
  String get typeCoordsTitle => 'Type in coordinates';

  @override
  String get latitude => 'Latitude';

  @override
  String get longitude => 'Longitude';

  @override
  String get invalidCoordinates =>
      'Enter latitude −90 to 90 and longitude −180 to 180.';

  @override
  String get nextMeasurements => 'Next: measurements';

  @override
  String get treeHeight => 'Tree height';

  @override
  String get heightMethod => 'Height method';

  @override
  String get methodClinometer => 'Clinometer';

  @override
  String get methodLaser => 'Laser';

  @override
  String get methodManual => 'Manual';

  @override
  String get methodPhoto => 'Photo';

  @override
  String get qcFromPhoto => ' · photo';

  @override
  String get measureOnPhoto => 'Measure on photo';

  @override
  String get measureAgain => 'Measure again';

  @override
  String get photoHeightHelp =>
      'Stand a reference of known length against the trunk.';

  @override
  String takePhotoFirst(String photo) {
    return 'Take the $photo photo first';
  }

  @override
  String get takePhotoAction => 'Take photo';

  @override
  String get dbhMethod => 'DBH method';

  @override
  String get dbhMethodGirth => 'Girth';

  @override
  String get dbhMethodPhoto => 'Photo';

  @override
  String get photoScaleTitle => 'Mark the ends of your reference';

  @override
  String get photoScaleHelp => 'Drag the handles to both ends of the reference';

  @override
  String get photoRefLength => 'Reference length (m)';

  @override
  String get photoMeasureHeight => 'Drag lines to the base and top';

  @override
  String get photoMeasureDbh => 'Drag lines to the trunk edges';

  @override
  String get photoMeasureCanopy => 'Drag lines to the crown edges';

  @override
  String get photoGuidance =>
      'Stand the reference upright against the trunk. Step back until the whole tree fits, and keep the phone level.';

  @override
  String get photoNext => 'Next';

  @override
  String get photoUse => 'Use';

  @override
  String get photoUseNs => 'Use for N–S';

  @override
  String get photoUseEw => 'Use for E–W';

  @override
  String photoBreastHeight(String value) {
    return 'Breast height $value m';
  }

  @override
  String get photoNoPhoto => 'No photo to measure on yet';

  @override
  String get photoLineBase => 'Base';

  @override
  String get photoLineTop => 'Top';

  @override
  String get photoLineLeft => 'Left';

  @override
  String get photoLineRight => 'Right';

  @override
  String get photoHandleReference => 'Reference end';

  @override
  String photoHandleLine(String name) {
    return 'Measurement line $name';
  }

  @override
  String get distanceM => 'Distance (m)';

  @override
  String get angleTop => 'Angle to top (°)';

  @override
  String get angleBase => 'Angle to base (°)';

  @override
  String readFromPhone(String point) {
    return 'Read angle from phone for $point';
  }

  @override
  String get targetTop => 'top';

  @override
  String get targetBase => 'base';

  @override
  String get clinometerHelp =>
      'Enter your distance from the trunk, then point the phone at the top and at the base.';

  @override
  String get laserHeightLabel => 'Height from laser (m)';

  @override
  String get manualHeightLabel => 'Height (m)';

  @override
  String get needed => 'Needed';

  @override
  String get canopySpread => 'Canopy spread';

  @override
  String get canopyNs => 'North–South (m)';

  @override
  String get canopyEw => 'East–West (m)';

  @override
  String dbhAt(String height) {
    return 'DBH at $height m';
  }

  @override
  String get girthLabel => 'Girth (cm)';

  @override
  String girthHelp(String height) {
    return 'Wrap a tape round the trunk at $height m.';
  }

  @override
  String get multiStem => 'Multi-stem';

  @override
  String valueM(String value) {
    return '$value m';
  }

  @override
  String valueCm(String value) {
    return '$value cm';
  }

  @override
  String get measureAllDone => 'All measurements done';

  @override
  String measureMissing(String items) {
    return 'Still to measure: $items';
  }

  @override
  String get itemHeight => 'height';

  @override
  String get itemCanopy => 'canopy';

  @override
  String get itemDbh => 'DBH';

  @override
  String get tiltUnavailable =>
      'No tilt sensor reading. Type the angle instead.';

  @override
  String get nextSpecies => 'Next: genus & species';

  @override
  String get identifyFromLeaf => 'Identify from leaf photo';

  @override
  String get retakeLeaf => 'Retake leaf photo & identify';

  @override
  String get identifying => 'Identifying…';

  @override
  String get plantNetSuggestions => 'Pl@ntNet suggestions';

  @override
  String get plantNetHint => 'Tap the right one';

  @override
  String get searchSpecies => 'Search species';

  @override
  String get searchSpeciesHint => 'Or search scientific / local name';

  @override
  String get genus => 'Genus';

  @override
  String get species => 'Species';

  @override
  String get unconfirmedFlagged => 'Unconfirmed · flagged for arborist';

  @override
  String get confirmedByCollector => 'Confirmed by collector';

  @override
  String get plantNetCredit =>
      'Species identification based on the Pl@ntNet recognition API';

  @override
  String get identifyNotConfigured =>
      'Photo ID needs a Pl@ntNet API key. Search the offline list instead.';

  @override
  String get identifyOffline =>
      'No signal for photo ID. Search the offline list instead.';

  @override
  String identifyFailed(String code) {
    return 'Photo ID failed ($code). Search the offline list instead.';
  }

  @override
  String get identifyNoMatch =>
      'No match found. Try a clearer leaf photo, or search.';

  @override
  String get noSearchResults => 'No match in the offline list';

  @override
  String percent(String value) {
    return '$value%';
  }

  @override
  String get nextCondition => 'Next: condition & risk';

  @override
  String get overallHealth => 'Overall health';

  @override
  String get healthGood => 'Good';

  @override
  String get healthFair => 'Fair';

  @override
  String get healthPoor => 'Poor';

  @override
  String get defectsSeen => 'Defects seen';

  @override
  String get tapAllThatApply => '· tap all that apply';

  @override
  String get defectLean => 'Lean';

  @override
  String get defectCavity => 'Cavity / decay';

  @override
  String get defectDead => 'Dead branches';

  @override
  String get defectCracks => 'Cracks / splits';

  @override
  String get defectRoots => 'Root damage';

  @override
  String get defectFungi => 'Fungi';

  @override
  String get defectPests => 'Termites / pests';

  @override
  String get defectWires => 'Touches wires';

  @override
  String get leanAngle => 'Lean angle (°)';

  @override
  String get leanAngleHint => 'Phone on trunk';

  @override
  String get readLeanFromPhone => 'Read lean from phone held flat on the trunk';

  @override
  String get leansTowards => 'Leans towards';

  @override
  String get leansTowardsHint => 'e.g. road';

  @override
  String get riskRating => 'Risk rating';

  @override
  String get riskLow => 'Low';

  @override
  String get riskModerate => 'Moderate';

  @override
  String get riskHigh => 'High';

  @override
  String get riskNoteLow => 'No urgent action.';

  @override
  String get riskNoteLowWires =>
      'No urgent action. Overhead cable noted for the utility owner.';

  @override
  String get riskNoteModerate => 'Schedule an inspection by an arborist.';

  @override
  String get riskNoteHigh =>
      'Flag for urgent arborist inspection before the next survey round.';

  @override
  String get suggestTiltSensor => 'Suggest a Pulse Tree Tilt sensor';

  @override
  String get nextReview => 'Next: check & save';

  @override
  String get onSiteChecks => 'On-site checks';

  @override
  String get heightLabel => 'Height';

  @override
  String get canopyLabel => 'Canopy';

  @override
  String get dbhLabel => 'DBH';

  @override
  String get qcPhotosOk => 'All required photos taken';

  @override
  String qcPhotosMissing(String kinds) {
    return 'Photos missing: $kinds';
  }

  @override
  String qcGpsGood(String meters) {
    return 'GPS ±$meters m';
  }

  @override
  String get qcGpsTyped => 'GPS typed in, accuracy unknown';

  @override
  String qcGpsCoarse(String meters, String required) {
    return 'GPS ±$meters m, needs ±$required m';
  }

  @override
  String get qcGpsMissing => 'No location recorded';

  @override
  String qcHeightOk(String value, String method) {
    return 'Height $value m · $method';
  }

  @override
  String qcCanopyOk(String value) {
    return 'Canopy $value m average';
  }

  @override
  String qcDbhOk(String value) {
    return 'DBH $value cm';
  }

  @override
  String qcMissing(String item) {
    return '$item not measured';
  }

  @override
  String qcOutOfRange(String item) {
    return '$item looks out of range';
  }

  @override
  String get qcProportion => 'DBH looks high for height';

  @override
  String get qcProportionConfirmed => 'Unusual DBH and height re-measured';

  @override
  String get confirmDims => 'I re-measured; the values are correct';

  @override
  String get qcSpeciesConfirmed => 'Species confirmed';

  @override
  String get qcSpeciesUnconfirmed => 'Species unconfirmed, flagged';

  @override
  String get qcSpeciesMissing => 'Species not set';

  @override
  String qcCondition(String health, String risk) {
    return 'Condition: $health · risk $risk';
  }

  @override
  String qcConditionWires(String health, String risk) {
    return 'Condition: $health · risk $risk (wires noted)';
  }

  @override
  String get qcConditionMissing => 'Overall health not set';

  @override
  String get saveDraft => 'Save as draft · finish on site';

  @override
  String get saveAndNext => 'Save and start next tree';

  @override
  String get saveBlocked =>
      'Fix the failed checks to save. You can still save a draft.';

  @override
  String treeSaved(String tag) {
    return '$tag saved';
  }

  @override
  String get draftSaved => 'Draft saved';

  @override
  String get saveFailed => 'Couldn\'t save on this phone. Try again.';

  @override
  String get deleteTree => 'Delete tree';

  @override
  String deleteTreeTitle(String tag) {
    return 'Delete $tag?';
  }

  @override
  String get deleteTreeBody =>
      'This tree and its photos are removed from this phone. This can\'t be undone.';

  @override
  String get deleteTreeConfirm => 'Delete';

  @override
  String get treeDeleted => 'Tree deleted';

  @override
  String get deleteTreeFailed => 'Couldn\'t delete this tree. Try again.';

  @override
  String get dataAndSync => 'Data & sync';

  @override
  String get autoSync => 'Auto-sync when online';

  @override
  String get wifiOnly => 'Upload photos on Wi-Fi only';

  @override
  String treesWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trees waiting',
      one: '1 tree waiting',
      zero: 'No trees waiting',
    );
    return '$_temp0';
  }

  @override
  String get syncStatusPending => 'Saved on this phone until synced';

  @override
  String get syncStatusClear => 'Everything is synced';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncNotConfigured =>
      'No sync server is set up yet. Records stay safe on this phone.';

  @override
  String syncDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trees synced',
      one: '1 tree synced',
    );
    return '$_temp0';
  }

  @override
  String syncFailed(String code) {
    return 'Sync failed ($code). Records stay safe on this phone.';
  }

  @override
  String get syncBusy => 'A sync is already running.';

  @override
  String get syncRunning => 'Syncing…';

  @override
  String get syncWaitingForWifi =>
      'Waiting for Wi-Fi to send photos. Records stay safe on this phone.';

  @override
  String get syncOffline =>
      'No connection. Records stay safe on this phone and sync when you\'re back online.';

  @override
  String get syncSignInAgain =>
      'Your session has ended. Sign in again to sync. Records stay safe on this phone.';

  @override
  String syncNeedsAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trees need attention before they can sync.',
      one: '1 tree needs attention before it can sync.',
    );
    return '$_temp0 Records stay safe on this phone.';
  }

  @override
  String get pillSyncing => 'Syncing';

  @override
  String get pillWaitingForWifi => 'Waiting for Wi-Fi';

  @override
  String get pillOffline => 'Offline';

  @override
  String get pillSignInAgain => 'Sign in again';

  @override
  String pillNeedsAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count need attention',
      one: '1 needs attention',
    );
    return '$_temp0';
  }

  @override
  String get rejectedDuplicateTag => 'Tag already used. Pick another tag.';

  @override
  String get rejectedInvalid =>
      'Server refused this record. Edit and save it to retry.';

  @override
  String get rejectedNotOwner => 'Belongs to another collector.';

  @override
  String get rejectedWrongProject => 'Saved under another project.';

  @override
  String get rejectedOther => 'Not accepted by the server.';

  @override
  String get fieldDefaults => 'Field defaults';

  @override
  String get dbhMeasuredAt => 'DBH measured at';

  @override
  String get requiredGpsAccuracy => 'Required GPS accuracy';

  @override
  String accuracyValue(String meters) {
    return '±$meters m';
  }

  @override
  String get qualityChecks => 'Quality checks';

  @override
  String get blockSave => 'Block save until checks pass';

  @override
  String get draftsStillAllowed => 'Drafts are still allowed';

  @override
  String get offlineSpeciesList => 'Offline species list';

  @override
  String speciesListInfo(int count, String date) {
    return '$count species · updated $date';
  }

  @override
  String get update => 'Update';

  @override
  String get speciesListBundled =>
      'The species list ships with the app and updates with it.';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutUnsyncedTitle => 'Sign out?';

  @override
  String signOutUnsyncedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trees not uploaded yet.',
      one: '1 tree not uploaded yet.',
    );
    return '$_temp0 They stay on this phone and upload when you sign in again.';
  }

  @override
  String get versionLine =>
      'Mapskart Capture v1.0 · Mapskart Technology Sdn. Bhd.';

  @override
  String get treeMap => 'Tree map';

  @override
  String filterAll(int count) {
    return 'All $count';
  }

  @override
  String filterReady(int count) {
    return 'Ready $count';
  }

  @override
  String filterFix(int count) {
    return 'Need a fix $count';
  }

  @override
  String get legendReady => 'Ready';

  @override
  String get legendFix => 'Needs a fix';

  @override
  String get openRecord => 'Open record';

  @override
  String get newTreeHere => 'New tree here';

  @override
  String get mapNoLocations => 'No trees with a location yet.';

  @override
  String get mapSelectHint => 'Tap a pin to see the tree';

  @override
  String get statusReadyLine => 'Ready · passed checks';

  @override
  String statusFixLine(String reason) {
    return 'Fix · $reason';
  }

  @override
  String statusDraftLine(String reason) {
    return 'Draft · $reason';
  }

  @override
  String treePinLabel(String tag, String status) {
    return '$tag, $status';
  }

  @override
  String exampleValue(String value) {
    return 'e.g. $value';
  }

  @override
  String get identifyQuota =>
      'Today\'s Pl@ntNet photo ID limit is used up. Search the offline list instead.';

  @override
  String get identifyBadKey =>
      'The Pl@ntNet API key was rejected. Check it at my.plantnet.org, then search the offline list for now.';

  @override
  String get identifyDomainNotAllowed =>
      'Pl@ntNet blocked this web address. Add it under Authorised domains at my.plantnet.org, then try again.';

  @override
  String get mapGroup => 'Map';

  @override
  String get baseMap => 'Base map';

  @override
  String get chooseBaseMap => 'Choose base map';

  @override
  String get baseMapOsm => 'OpenStreetMap';

  @override
  String get baseMapMapboxStreets => 'Mapbox Streets';

  @override
  String get baseMapMapboxSatellite => 'Mapbox Satellite';

  @override
  String get baseMapGoogleRoadmap => 'Google Maps';

  @override
  String get baseMapGoogleSatellite => 'Google Satellite';

  @override
  String get baseMapOfflineGrid => 'Offline grid';

  @override
  String get baseMapNeedsMapboxToken =>
      'Needs a Mapbox access token in this build';

  @override
  String get baseMapNeedsGoogleKey => 'Needs a Google Maps key in this build';

  @override
  String get baseMapNeedsSignal => 'Needs signal';

  @override
  String get baseMapNoSignal => 'Works with no signal';

  @override
  String mapUnavailable(String map, String code) {
    return '$map couldn\'t load ($code). Showing the offline grid.';
  }

  @override
  String get home => 'Home';

  @override
  String get photosTitle => 'Photos';

  @override
  String photoPosition(String kind, int index, int count) {
    return '$kind · $index of $count';
  }

  @override
  String get zoomHint => 'Pinch or double-tap to zoom';

  @override
  String get closePhoto => 'Close photo';

  @override
  String viewPhoto(String kind) {
    return 'View $kind photo';
  }

  @override
  String get previousPhoto => 'Previous photo';

  @override
  String get nextPhoto => 'Next photo';

  @override
  String get toFixTitle => 'To fix';

  @override
  String get reviewApproved => 'Approved';

  @override
  String get reviewSentBack => 'Sent back';

  @override
  String get reviewSentBackEdited => 'Sent back · edited';

  @override
  String get reviewResubmitted => 'Resubmitted';

  @override
  String sentBackAt(String when) {
    return 'Sent back $when';
  }

  @override
  String get sentBackNoNote => 'No note from the reviewer.';

  @override
  String get editApprovedTitle => 'Edit an approved record?';

  @override
  String get editApprovedBody =>
      'This record is approved. Saving changes sends it back to review.';

  @override
  String get editAnyway => 'Edit anyway';
}
