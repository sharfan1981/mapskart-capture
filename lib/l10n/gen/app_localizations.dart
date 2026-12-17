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
  /// **'Mapskart Capture'**
  String get appName;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tree Inventory · Field app'**
  String get appSubtitle;

  /// No description provided for @treeInventory.
  ///
  /// In en, this message translates to:
  /// **'Tree Inventory'**
  String get treeInventory;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @dash.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get dash;

  /// No description provided for @fix.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get fix;

  /// No description provided for @signInStaffIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Staff ID or email'**
  String get signInStaffIdLabel;

  /// No description provided for @signInStaffIdHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. name@mapskart.com'**
  String get signInStaffIdHint;

  /// No description provided for @signInPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get signInPasswordLabel;

  /// No description provided for @signInPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter password'**
  String get signInPasswordHint;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @keepSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Keep me signed in'**
  String get keepSignedIn;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @forgotPasswordInfo.
  ///
  /// In en, this message translates to:
  /// **'Ask your project manager to reset your password.'**
  String get forgotPasswordInfo;

  /// No description provided for @signInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInButton;

  /// No description provided for @signInOfflineNote.
  ///
  /// In en, this message translates to:
  /// **'Sign in once with signal. After that the app works offline in the field and syncs when you\'re back online.'**
  String get signInOfflineNote;

  /// No description provided for @needAccount.
  ///
  /// In en, this message translates to:
  /// **'Need an account? Ask your project manager.'**
  String get needAccount;

  /// No description provided for @companyVersion.
  ///
  /// In en, this message translates to:
  /// **'Mapskart Technology Sdn. Bhd. · v1.0'**
  String get companyVersion;

  /// No description provided for @signInMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter your staff ID and password.'**
  String get signInMissing;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign in. Check your details and try again.'**
  String get signInFailed;

  /// No description provided for @signInInvalid.
  ///
  /// In en, this message translates to:
  /// **'Wrong staff ID or password. Try again.'**
  String get signInInvalid;

  /// No description provided for @signInOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Sign in once with signal.'**
  String get signInOffline;

  /// No description provided for @signInNoProjects.
  ///
  /// In en, this message translates to:
  /// **'Your account isn\'t in any project yet. Ask your project manager.'**
  String get signInNoProjects;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @roleUser.
  ///
  /// In en, this message translates to:
  /// **'Data collector'**
  String get roleUser;

  /// No description provided for @chooseProjectTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a project'**
  String get chooseProjectTitle;

  /// No description provided for @chooseProjectSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Trees you capture are saved to this project.'**
  String get chooseProjectSubtitle;

  /// No description provided for @chooseProjectEmpty.
  ///
  /// In en, this message translates to:
  /// **'You\'re not in any project. Ask your project manager.'**
  String get chooseProjectEmpty;

  /// No description provided for @switchProject.
  ///
  /// In en, this message translates to:
  /// **'Switch project'**
  String get switchProject;

  /// No description provided for @changePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your own password before you start.'**
  String get changePasswordSubtitle;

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

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords don\'t match.'**
  String get passwordMismatch;

  /// No description provided for @savePassword.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get savePassword;

  /// No description provided for @changePasswordFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change the password. Try again.'**
  String get changePasswordFailed;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @toSync.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 to sync} other{{count} to sync}}'**
  String toSync(int count);

  /// No description provided for @allSynced.
  ///
  /// In en, this message translates to:
  /// **'All synced'**
  String get allSynced;

  /// No description provided for @project.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get project;

  /// No description provided for @treesToday.
  ///
  /// In en, this message translates to:
  /// **'Trees today'**
  String get treesToday;

  /// No description provided for @passedQc.
  ///
  /// In en, this message translates to:
  /// **'Passed QC'**
  String get passedQc;

  /// No description provided for @needFix.
  ///
  /// In en, this message translates to:
  /// **'Need a fix'**
  String get needFix;

  /// No description provided for @dailyProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {target} daily target'**
  String dailyProgress(int done, int target);

  /// No description provided for @recentTrees.
  ///
  /// In en, this message translates to:
  /// **'Recent trees'**
  String get recentTrees;

  /// No description provided for @viewMap.
  ///
  /// In en, this message translates to:
  /// **'View map'**
  String get viewMap;

  /// No description provided for @newTree.
  ///
  /// In en, this message translates to:
  /// **'New tree'**
  String get newTree;

  /// No description provided for @noTreesYet.
  ///
  /// In en, this message translates to:
  /// **'No trees yet today. Tap New tree to start.'**
  String get noTreesYet;

  /// No description provided for @statusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get statusReady;

  /// No description provided for @statusFix.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get statusFix;

  /// No description provided for @statusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get statusDraft;

  /// No description provided for @heightShort.
  ///
  /// In en, this message translates to:
  /// **'H {value} m'**
  String heightShort(String value);

  /// No description provided for @dbhShort.
  ///
  /// In en, this message translates to:
  /// **'DBH {value} cm'**
  String dbhShort(String value);

  /// No description provided for @speciesNotSet.
  ///
  /// In en, this message translates to:
  /// **'Species not set'**
  String get speciesNotSet;

  /// No description provided for @treeTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New tree · {tag}'**
  String treeTitleNew(String tag);

  /// No description provided for @treeTitle.
  ///
  /// In en, this message translates to:
  /// **'Tree · {tag}'**
  String treeTitle(String tag);

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 5 · {name}'**
  String stepOf(int step, String name);

  /// No description provided for @stepPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo & location'**
  String get stepPhoto;

  /// No description provided for @stepMeasure.
  ///
  /// In en, this message translates to:
  /// **'Measurements'**
  String get stepMeasure;

  /// No description provided for @stepSpecies.
  ///
  /// In en, this message translates to:
  /// **'Genus & species'**
  String get stepSpecies;

  /// No description provided for @stepCondition.
  ///
  /// In en, this message translates to:
  /// **'Condition & risk'**
  String get stepCondition;

  /// No description provided for @stepReview.
  ///
  /// In en, this message translates to:
  /// **'Check & save'**
  String get stepReview;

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

  /// No description provided for @photoNeed.
  ///
  /// In en, this message translates to:
  /// **'Need'**
  String get photoNeed;

  /// No description provided for @photoOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get photoOptional;

  /// No description provided for @takePhotoOf.
  ///
  /// In en, this message translates to:
  /// **'Take {kind} photo'**
  String takePhotoOf(String kind);

  /// No description provided for @capturePrompt.
  ///
  /// In en, this message translates to:
  /// **'Take the {kind} photo'**
  String capturePrompt(String kind);

  /// No description provided for @allPhotosTaken.
  ///
  /// In en, this message translates to:
  /// **'All photos taken'**
  String get allPhotosTaken;

  /// No description provided for @noPhotoYet.
  ///
  /// In en, this message translates to:
  /// **'No photo yet'**
  String get noPhotoYet;

  /// No description provided for @cameraFailed.
  ///
  /// In en, this message translates to:
  /// **'Camera isn\'t available. Check the camera permission.'**
  String get cameraFailed;

  /// No description provided for @gpsLocation.
  ///
  /// In en, this message translates to:
  /// **'GPS location'**
  String get gpsLocation;

  /// No description provided for @gpsFromDevice.
  ///
  /// In en, this message translates to:
  /// **'GPS fix'**
  String get gpsFromDevice;

  /// No description provided for @gpsTypedIn.
  ///
  /// In en, this message translates to:
  /// **'Typed in'**
  String get gpsTypedIn;

  /// No description provided for @gpsAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Accuracy ±{meters} m (needs ±{required} m)'**
  String gpsAccuracy(String meters, String required);

  /// No description provided for @gpsAccuracyUnknown.
  ///
  /// In en, this message translates to:
  /// **'Accuracy unknown · take a GPS fix (needs ±{required} m)'**
  String gpsAccuracyUnknown(String required);

  /// No description provided for @gpsNone.
  ///
  /// In en, this message translates to:
  /// **'No location yet'**
  String get gpsNone;

  /// No description provided for @takeGpsFix.
  ///
  /// In en, this message translates to:
  /// **'Take GPS fix'**
  String get takeGpsFix;

  /// No description provided for @takingGpsFix.
  ///
  /// In en, this message translates to:
  /// **'Getting GPS fix…'**
  String get takingGpsFix;

  /// No description provided for @typeCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Type in'**
  String get typeCoordinates;

  /// No description provided for @gpsServiceDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location is turned off. Turn it on and try again.'**
  String get gpsServiceDisabled;

  /// No description provided for @gpsPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission denied. Allow it in the phone\'s settings.'**
  String get gpsPermissionDenied;

  /// No description provided for @gpsNoFix.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get a GPS fix. Move to open sky and try again.'**
  String get gpsNoFix;

  /// No description provided for @typeCoordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Type in coordinates'**
  String get typeCoordsTitle;

  /// No description provided for @latitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get latitude;

  /// No description provided for @longitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get longitude;

  /// No description provided for @invalidCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Enter latitude −90 to 90 and longitude −180 to 180.'**
  String get invalidCoordinates;

  /// No description provided for @nextMeasurements.
  ///
  /// In en, this message translates to:
  /// **'Next: measurements'**
  String get nextMeasurements;

  /// No description provided for @treeHeight.
  ///
  /// In en, this message translates to:
  /// **'Tree height'**
  String get treeHeight;

  /// No description provided for @heightMethod.
  ///
  /// In en, this message translates to:
  /// **'Height method'**
  String get heightMethod;

  /// No description provided for @methodClinometer.
  ///
  /// In en, this message translates to:
  /// **'Clinometer'**
  String get methodClinometer;

  /// No description provided for @methodLaser.
  ///
  /// In en, this message translates to:
  /// **'Laser'**
  String get methodLaser;

  /// No description provided for @methodManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get methodManual;

  /// No description provided for @methodPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get methodPhoto;

  /// No description provided for @qcFromPhoto.
  ///
  /// In en, this message translates to:
  /// **' · photo'**
  String get qcFromPhoto;

  /// No description provided for @measureOnPhoto.
  ///
  /// In en, this message translates to:
  /// **'Measure on photo'**
  String get measureOnPhoto;

  /// No description provided for @measureAgain.
  ///
  /// In en, this message translates to:
  /// **'Measure again'**
  String get measureAgain;

  /// No description provided for @photoHeightHelp.
  ///
  /// In en, this message translates to:
  /// **'Stand a reference of known length against the trunk.'**
  String get photoHeightHelp;

  /// No description provided for @takePhotoFirst.
  ///
  /// In en, this message translates to:
  /// **'Take the {photo} photo first'**
  String takePhotoFirst(String photo);

  /// No description provided for @takePhotoAction.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhotoAction;

  /// No description provided for @dbhMethod.
  ///
  /// In en, this message translates to:
  /// **'DBH method'**
  String get dbhMethod;

  /// No description provided for @dbhMethodGirth.
  ///
  /// In en, this message translates to:
  /// **'Girth'**
  String get dbhMethodGirth;

  /// No description provided for @dbhMethodPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get dbhMethodPhoto;

  /// No description provided for @photoScaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark the ends of your reference'**
  String get photoScaleTitle;

  /// No description provided for @photoScaleHelp.
  ///
  /// In en, this message translates to:
  /// **'Drag the handles to both ends of the reference'**
  String get photoScaleHelp;

  /// No description provided for @photoRefLength.
  ///
  /// In en, this message translates to:
  /// **'Reference length (m)'**
  String get photoRefLength;

  /// No description provided for @photoMeasureHeight.
  ///
  /// In en, this message translates to:
  /// **'Drag lines to the base and top'**
  String get photoMeasureHeight;

  /// No description provided for @photoMeasureDbh.
  ///
  /// In en, this message translates to:
  /// **'Drag lines to the trunk edges'**
  String get photoMeasureDbh;

  /// No description provided for @photoMeasureCanopy.
  ///
  /// In en, this message translates to:
  /// **'Drag lines to the crown edges'**
  String get photoMeasureCanopy;

  /// No description provided for @photoGuidance.
  ///
  /// In en, this message translates to:
  /// **'Stand the reference upright against the trunk. Step back until the whole tree fits, and keep the phone level.'**
  String get photoGuidance;

  /// No description provided for @photoNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get photoNext;

  /// No description provided for @photoUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get photoUse;

  /// No description provided for @photoUseNs.
  ///
  /// In en, this message translates to:
  /// **'Use for N–S'**
  String get photoUseNs;

  /// No description provided for @photoUseEw.
  ///
  /// In en, this message translates to:
  /// **'Use for E–W'**
  String get photoUseEw;

  /// No description provided for @photoBreastHeight.
  ///
  /// In en, this message translates to:
  /// **'Breast height {value} m'**
  String photoBreastHeight(String value);

  /// No description provided for @photoNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'No photo to measure on yet'**
  String get photoNoPhoto;

  /// No description provided for @photoLineBase.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get photoLineBase;

  /// No description provided for @photoLineTop.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get photoLineTop;

  /// No description provided for @photoLineLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get photoLineLeft;

  /// No description provided for @photoLineRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get photoLineRight;

  /// No description provided for @photoHandleReference.
  ///
  /// In en, this message translates to:
  /// **'Reference end'**
  String get photoHandleReference;

  /// No description provided for @photoHandleLine.
  ///
  /// In en, this message translates to:
  /// **'Measurement line {name}'**
  String photoHandleLine(String name);

  /// No description provided for @distanceM.
  ///
  /// In en, this message translates to:
  /// **'Distance (m)'**
  String get distanceM;

  /// No description provided for @angleTop.
  ///
  /// In en, this message translates to:
  /// **'Angle to top (°)'**
  String get angleTop;

  /// No description provided for @angleBase.
  ///
  /// In en, this message translates to:
  /// **'Angle to base (°)'**
  String get angleBase;

  /// No description provided for @readFromPhone.
  ///
  /// In en, this message translates to:
  /// **'Read angle from phone for {point}'**
  String readFromPhone(String point);

  /// No description provided for @targetTop.
  ///
  /// In en, this message translates to:
  /// **'top'**
  String get targetTop;

  /// No description provided for @targetBase.
  ///
  /// In en, this message translates to:
  /// **'base'**
  String get targetBase;

  /// No description provided for @clinometerHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter your distance from the trunk, then point the phone at the top and at the base.'**
  String get clinometerHelp;

  /// No description provided for @laserHeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Height from laser (m)'**
  String get laserHeightLabel;

  /// No description provided for @manualHeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Height (m)'**
  String get manualHeightLabel;

  /// No description provided for @needed.
  ///
  /// In en, this message translates to:
  /// **'Needed'**
  String get needed;

  /// No description provided for @canopySpread.
  ///
  /// In en, this message translates to:
  /// **'Canopy spread'**
  String get canopySpread;

  /// No description provided for @canopyNs.
  ///
  /// In en, this message translates to:
  /// **'North–South (m)'**
  String get canopyNs;

  /// No description provided for @canopyEw.
  ///
  /// In en, this message translates to:
  /// **'East–West (m)'**
  String get canopyEw;

  /// No description provided for @dbhAt.
  ///
  /// In en, this message translates to:
  /// **'DBH at {height} m'**
  String dbhAt(String height);

  /// No description provided for @girthLabel.
  ///
  /// In en, this message translates to:
  /// **'Girth (cm)'**
  String get girthLabel;

  /// No description provided for @girthHelp.
  ///
  /// In en, this message translates to:
  /// **'Wrap a tape round the trunk at {height} m.'**
  String girthHelp(String height);

  /// No description provided for @multiStem.
  ///
  /// In en, this message translates to:
  /// **'Multi-stem'**
  String get multiStem;

  /// No description provided for @valueM.
  ///
  /// In en, this message translates to:
  /// **'{value} m'**
  String valueM(String value);

  /// No description provided for @valueCm.
  ///
  /// In en, this message translates to:
  /// **'{value} cm'**
  String valueCm(String value);

  /// No description provided for @measureAllDone.
  ///
  /// In en, this message translates to:
  /// **'All measurements done'**
  String get measureAllDone;

  /// No description provided for @measureMissing.
  ///
  /// In en, this message translates to:
  /// **'Still to measure: {items}'**
  String measureMissing(String items);

  /// No description provided for @itemHeight.
  ///
  /// In en, this message translates to:
  /// **'height'**
  String get itemHeight;

  /// No description provided for @itemCanopy.
  ///
  /// In en, this message translates to:
  /// **'canopy'**
  String get itemCanopy;

  /// No description provided for @itemDbh.
  ///
  /// In en, this message translates to:
  /// **'DBH'**
  String get itemDbh;

  /// No description provided for @tiltUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No tilt sensor reading. Type the angle instead.'**
  String get tiltUnavailable;

  /// No description provided for @nextSpecies.
  ///
  /// In en, this message translates to:
  /// **'Next: genus & species'**
  String get nextSpecies;

  /// No description provided for @identifyFromLeaf.
  ///
  /// In en, this message translates to:
  /// **'Identify from leaf photo'**
  String get identifyFromLeaf;

  /// No description provided for @retakeLeaf.
  ///
  /// In en, this message translates to:
  /// **'Retake leaf photo & identify'**
  String get retakeLeaf;

  /// No description provided for @identifying.
  ///
  /// In en, this message translates to:
  /// **'Identifying…'**
  String get identifying;

  /// No description provided for @plantNetSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Pl@ntNet suggestions'**
  String get plantNetSuggestions;

  /// No description provided for @plantNetHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the right one'**
  String get plantNetHint;

  /// No description provided for @searchSpecies.
  ///
  /// In en, this message translates to:
  /// **'Search species'**
  String get searchSpecies;

  /// No description provided for @searchSpeciesHint.
  ///
  /// In en, this message translates to:
  /// **'Or search scientific / local name'**
  String get searchSpeciesHint;

  /// No description provided for @genus.
  ///
  /// In en, this message translates to:
  /// **'Genus'**
  String get genus;

  /// No description provided for @species.
  ///
  /// In en, this message translates to:
  /// **'Species'**
  String get species;

  /// No description provided for @unconfirmedFlagged.
  ///
  /// In en, this message translates to:
  /// **'Unconfirmed · flagged for arborist'**
  String get unconfirmedFlagged;

  /// No description provided for @confirmedByCollector.
  ///
  /// In en, this message translates to:
  /// **'Confirmed by collector'**
  String get confirmedByCollector;

  /// No description provided for @plantNetCredit.
  ///
  /// In en, this message translates to:
  /// **'Species identification based on the Pl@ntNet recognition API'**
  String get plantNetCredit;

  /// No description provided for @identifyNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Photo ID needs a Pl@ntNet API key. Search the offline list instead.'**
  String get identifyNotConfigured;

  /// No description provided for @identifyOffline.
  ///
  /// In en, this message translates to:
  /// **'No signal for photo ID. Search the offline list instead.'**
  String get identifyOffline;

  /// No description provided for @identifyFailed.
  ///
  /// In en, this message translates to:
  /// **'Photo ID failed ({code}). Search the offline list instead.'**
  String identifyFailed(String code);

  /// No description provided for @identifyNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No match found. Try a clearer leaf photo, or search.'**
  String get identifyNoMatch;

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No match in the offline list'**
  String get noSearchResults;

  /// No description provided for @percent.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String percent(String value);

  /// No description provided for @nextCondition.
  ///
  /// In en, this message translates to:
  /// **'Next: condition & risk'**
  String get nextCondition;

  /// No description provided for @overallHealth.
  ///
  /// In en, this message translates to:
  /// **'Overall health'**
  String get overallHealth;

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

  /// No description provided for @defectsSeen.
  ///
  /// In en, this message translates to:
  /// **'Defects seen'**
  String get defectsSeen;

  /// No description provided for @tapAllThatApply.
  ///
  /// In en, this message translates to:
  /// **'· tap all that apply'**
  String get tapAllThatApply;

  /// No description provided for @defectLean.
  ///
  /// In en, this message translates to:
  /// **'Lean'**
  String get defectLean;

  /// No description provided for @defectCavity.
  ///
  /// In en, this message translates to:
  /// **'Cavity / decay'**
  String get defectCavity;

  /// No description provided for @defectDead.
  ///
  /// In en, this message translates to:
  /// **'Dead branches'**
  String get defectDead;

  /// No description provided for @defectCracks.
  ///
  /// In en, this message translates to:
  /// **'Cracks / splits'**
  String get defectCracks;

  /// No description provided for @defectRoots.
  ///
  /// In en, this message translates to:
  /// **'Root damage'**
  String get defectRoots;

  /// No description provided for @defectFungi.
  ///
  /// In en, this message translates to:
  /// **'Fungi'**
  String get defectFungi;

  /// No description provided for @defectPests.
  ///
  /// In en, this message translates to:
  /// **'Termites / pests'**
  String get defectPests;

  /// No description provided for @defectWires.
  ///
  /// In en, this message translates to:
  /// **'Touches wires'**
  String get defectWires;

  /// No description provided for @leanAngle.
  ///
  /// In en, this message translates to:
  /// **'Lean angle (°)'**
  String get leanAngle;

  /// No description provided for @leanAngleHint.
  ///
  /// In en, this message translates to:
  /// **'Phone on trunk'**
  String get leanAngleHint;

  /// No description provided for @readLeanFromPhone.
  ///
  /// In en, this message translates to:
  /// **'Read lean from phone held flat on the trunk'**
  String get readLeanFromPhone;

  /// No description provided for @leansTowards.
  ///
  /// In en, this message translates to:
  /// **'Leans towards'**
  String get leansTowards;

  /// No description provided for @leansTowardsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. road'**
  String get leansTowardsHint;

  /// No description provided for @riskRating.
  ///
  /// In en, this message translates to:
  /// **'Risk rating'**
  String get riskRating;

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

  /// No description provided for @riskNoteLow.
  ///
  /// In en, this message translates to:
  /// **'No urgent action.'**
  String get riskNoteLow;

  /// No description provided for @riskNoteLowWires.
  ///
  /// In en, this message translates to:
  /// **'No urgent action. Overhead cable noted for the utility owner.'**
  String get riskNoteLowWires;

  /// No description provided for @riskNoteModerate.
  ///
  /// In en, this message translates to:
  /// **'Schedule an inspection by an arborist.'**
  String get riskNoteModerate;

  /// No description provided for @riskNoteHigh.
  ///
  /// In en, this message translates to:
  /// **'Flag for urgent arborist inspection before the next survey round.'**
  String get riskNoteHigh;

  /// No description provided for @suggestTiltSensor.
  ///
  /// In en, this message translates to:
  /// **'Suggest a Pulse Tree Tilt sensor'**
  String get suggestTiltSensor;

  /// No description provided for @nextReview.
  ///
  /// In en, this message translates to:
  /// **'Next: check & save'**
  String get nextReview;

  /// No description provided for @onSiteChecks.
  ///
  /// In en, this message translates to:
  /// **'On-site checks'**
  String get onSiteChecks;

  /// No description provided for @heightLabel.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get heightLabel;

  /// No description provided for @canopyLabel.
  ///
  /// In en, this message translates to:
  /// **'Canopy'**
  String get canopyLabel;

  /// No description provided for @dbhLabel.
  ///
  /// In en, this message translates to:
  /// **'DBH'**
  String get dbhLabel;

  /// No description provided for @qcPhotosOk.
  ///
  /// In en, this message translates to:
  /// **'All required photos taken'**
  String get qcPhotosOk;

  /// No description provided for @qcPhotosMissing.
  ///
  /// In en, this message translates to:
  /// **'Photos missing: {kinds}'**
  String qcPhotosMissing(String kinds);

  /// No description provided for @qcGpsGood.
  ///
  /// In en, this message translates to:
  /// **'GPS ±{meters} m'**
  String qcGpsGood(String meters);

  /// No description provided for @qcGpsTyped.
  ///
  /// In en, this message translates to:
  /// **'GPS typed in, accuracy unknown'**
  String get qcGpsTyped;

  /// No description provided for @qcGpsCoarse.
  ///
  /// In en, this message translates to:
  /// **'GPS ±{meters} m, needs ±{required} m'**
  String qcGpsCoarse(String meters, String required);

  /// No description provided for @qcGpsMissing.
  ///
  /// In en, this message translates to:
  /// **'No location recorded'**
  String get qcGpsMissing;

  /// No description provided for @qcHeightOk.
  ///
  /// In en, this message translates to:
  /// **'Height {value} m · {method}'**
  String qcHeightOk(String value, String method);

  /// No description provided for @qcCanopyOk.
  ///
  /// In en, this message translates to:
  /// **'Canopy {value} m average'**
  String qcCanopyOk(String value);

  /// No description provided for @qcDbhOk.
  ///
  /// In en, this message translates to:
  /// **'DBH {value} cm'**
  String qcDbhOk(String value);

  /// No description provided for @qcMissing.
  ///
  /// In en, this message translates to:
  /// **'{item} not measured'**
  String qcMissing(String item);

  /// No description provided for @qcOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'{item} looks out of range'**
  String qcOutOfRange(String item);

  /// No description provided for @qcProportion.
  ///
  /// In en, this message translates to:
  /// **'DBH looks high for height'**
  String get qcProportion;

  /// No description provided for @qcProportionConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Unusual DBH and height re-measured'**
  String get qcProportionConfirmed;

  /// No description provided for @confirmDims.
  ///
  /// In en, this message translates to:
  /// **'I re-measured; the values are correct'**
  String get confirmDims;

  /// No description provided for @qcSpeciesConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Species confirmed'**
  String get qcSpeciesConfirmed;

  /// No description provided for @qcSpeciesUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Species unconfirmed, flagged'**
  String get qcSpeciesUnconfirmed;

  /// No description provided for @qcSpeciesMissing.
  ///
  /// In en, this message translates to:
  /// **'Species not set'**
  String get qcSpeciesMissing;

  /// No description provided for @qcCondition.
  ///
  /// In en, this message translates to:
  /// **'Condition: {health} · risk {risk}'**
  String qcCondition(String health, String risk);

  /// No description provided for @qcConditionWires.
  ///
  /// In en, this message translates to:
  /// **'Condition: {health} · risk {risk} (wires noted)'**
  String qcConditionWires(String health, String risk);

  /// No description provided for @qcConditionMissing.
  ///
  /// In en, this message translates to:
  /// **'Overall health not set'**
  String get qcConditionMissing;

  /// No description provided for @saveDraft.
  ///
  /// In en, this message translates to:
  /// **'Save as draft · finish on site'**
  String get saveDraft;

  /// No description provided for @saveAndNext.
  ///
  /// In en, this message translates to:
  /// **'Save and start next tree'**
  String get saveAndNext;

  /// No description provided for @saveBlocked.
  ///
  /// In en, this message translates to:
  /// **'Fix the failed checks to save. You can still save a draft.'**
  String get saveBlocked;

  /// No description provided for @treeSaved.
  ///
  /// In en, this message translates to:
  /// **'{tag} saved'**
  String treeSaved(String tag);

  /// No description provided for @draftSaved.
  ///
  /// In en, this message translates to:
  /// **'Draft saved'**
  String get draftSaved;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save on this phone. Try again.'**
  String get saveFailed;

  /// No description provided for @deleteTree.
  ///
  /// In en, this message translates to:
  /// **'Delete tree'**
  String get deleteTree;

  /// No description provided for @deleteTreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {tag}?'**
  String deleteTreeTitle(String tag);

  /// No description provided for @deleteTreeBody.
  ///
  /// In en, this message translates to:
  /// **'This tree and its photos are removed from this phone. This can\'t be undone.'**
  String get deleteTreeBody;

  /// No description provided for @deleteTreeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteTreeConfirm;

  /// No description provided for @treeDeleted.
  ///
  /// In en, this message translates to:
  /// **'Tree deleted'**
  String get treeDeleted;

  /// No description provided for @deleteTreeFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete this tree. Try again.'**
  String get deleteTreeFailed;

  /// No description provided for @dataAndSync.
  ///
  /// In en, this message translates to:
  /// **'Data & sync'**
  String get dataAndSync;

  /// No description provided for @autoSync.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync when online'**
  String get autoSync;

  /// No description provided for @wifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Upload photos on Wi-Fi only'**
  String get wifiOnly;

  /// No description provided for @treesWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No trees waiting} =1{1 tree waiting} other{{count} trees waiting}}'**
  String treesWaiting(int count);

  /// No description provided for @syncStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone until synced'**
  String get syncStatusPending;

  /// No description provided for @syncStatusClear.
  ///
  /// In en, this message translates to:
  /// **'Everything is synced'**
  String get syncStatusClear;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'No sync server is set up yet. Records stay safe on this phone.'**
  String get syncNotConfigured;

  /// No description provided for @syncDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tree synced} other{{count} trees synced}}'**
  String syncDone(int count);

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed ({code}). Records stay safe on this phone.'**
  String syncFailed(String code);

  /// No description provided for @syncBusy.
  ///
  /// In en, this message translates to:
  /// **'A sync is already running.'**
  String get syncBusy;

  /// No description provided for @syncRunning.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncRunning;

  /// No description provided for @syncWaitingForWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi to send photos. Records stay safe on this phone.'**
  String get syncWaitingForWifi;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Records stay safe on this phone and sync when you\'re back online.'**
  String get syncOffline;

  /// No description provided for @syncSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Sign in again to sync. Records stay safe on this phone.'**
  String get syncSignInAgain;

  /// No description provided for @syncNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tree needs attention before it can sync.} other{{count} trees need attention before they can sync.}} Records stay safe on this phone.'**
  String syncNeedsAttention(int count);

  /// No description provided for @pillSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get pillSyncing;

  /// No description provided for @pillWaitingForWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi'**
  String get pillWaitingForWifi;

  /// No description provided for @pillOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get pillOffline;

  /// No description provided for @pillSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get pillSignInAgain;

  /// No description provided for @pillNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 needs attention} other{{count} need attention}}'**
  String pillNeedsAttention(int count);

  /// No description provided for @rejectedDuplicateTag.
  ///
  /// In en, this message translates to:
  /// **'Tag already used. Pick another tag.'**
  String get rejectedDuplicateTag;

  /// No description provided for @rejectedInvalid.
  ///
  /// In en, this message translates to:
  /// **'Server refused this record. Edit and save it to retry.'**
  String get rejectedInvalid;

  /// No description provided for @rejectedNotOwner.
  ///
  /// In en, this message translates to:
  /// **'Belongs to another collector.'**
  String get rejectedNotOwner;

  /// No description provided for @rejectedWrongProject.
  ///
  /// In en, this message translates to:
  /// **'Saved under another project.'**
  String get rejectedWrongProject;

  /// No description provided for @rejectedOther.
  ///
  /// In en, this message translates to:
  /// **'Not accepted by the server.'**
  String get rejectedOther;

  /// No description provided for @fieldDefaults.
  ///
  /// In en, this message translates to:
  /// **'Field defaults'**
  String get fieldDefaults;

  /// No description provided for @dbhMeasuredAt.
  ///
  /// In en, this message translates to:
  /// **'DBH measured at'**
  String get dbhMeasuredAt;

  /// No description provided for @requiredGpsAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Required GPS accuracy'**
  String get requiredGpsAccuracy;

  /// No description provided for @accuracyValue.
  ///
  /// In en, this message translates to:
  /// **'±{meters} m'**
  String accuracyValue(String meters);

  /// No description provided for @qualityChecks.
  ///
  /// In en, this message translates to:
  /// **'Quality checks'**
  String get qualityChecks;

  /// No description provided for @blockSave.
  ///
  /// In en, this message translates to:
  /// **'Block save until checks pass'**
  String get blockSave;

  /// No description provided for @draftsStillAllowed.
  ///
  /// In en, this message translates to:
  /// **'Drafts are still allowed'**
  String get draftsStillAllowed;

  /// No description provided for @offlineSpeciesList.
  ///
  /// In en, this message translates to:
  /// **'Offline species list'**
  String get offlineSpeciesList;

  /// No description provided for @speciesListInfo.
  ///
  /// In en, this message translates to:
  /// **'{count} species · updated {date}'**
  String speciesListInfo(int count, String date);

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @speciesListBundled.
  ///
  /// In en, this message translates to:
  /// **'The species list ships with the app and updates with it.'**
  String get speciesListBundled;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutUnsyncedTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutUnsyncedTitle;

  /// No description provided for @signOutUnsyncedBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tree not uploaded yet.} other{{count} trees not uploaded yet.}} They stay on this phone and upload when you sign in again.'**
  String signOutUnsyncedBody(int count);

  /// No description provided for @versionLine.
  ///
  /// In en, this message translates to:
  /// **'Mapskart Capture v1.0 · Mapskart Technology Sdn. Bhd.'**
  String get versionLine;

  /// No description provided for @treeMap.
  ///
  /// In en, this message translates to:
  /// **'Tree map'**
  String get treeMap;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String filterAll(int count);

  /// No description provided for @filterReady.
  ///
  /// In en, this message translates to:
  /// **'Ready {count}'**
  String filterReady(int count);

  /// No description provided for @filterFix.
  ///
  /// In en, this message translates to:
  /// **'Need a fix {count}'**
  String filterFix(int count);

  /// No description provided for @legendReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get legendReady;

  /// No description provided for @legendFix.
  ///
  /// In en, this message translates to:
  /// **'Needs a fix'**
  String get legendFix;

  /// No description provided for @openRecord.
  ///
  /// In en, this message translates to:
  /// **'Open record'**
  String get openRecord;

  /// No description provided for @newTreeHere.
  ///
  /// In en, this message translates to:
  /// **'New tree here'**
  String get newTreeHere;

  /// No description provided for @mapNoLocations.
  ///
  /// In en, this message translates to:
  /// **'No trees with a location yet.'**
  String get mapNoLocations;

  /// No description provided for @mapSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a pin to see the tree'**
  String get mapSelectHint;

  /// No description provided for @statusReadyLine.
  ///
  /// In en, this message translates to:
  /// **'Ready · passed checks'**
  String get statusReadyLine;

  /// No description provided for @statusFixLine.
  ///
  /// In en, this message translates to:
  /// **'Fix · {reason}'**
  String statusFixLine(String reason);

  /// No description provided for @statusDraftLine.
  ///
  /// In en, this message translates to:
  /// **'Draft · {reason}'**
  String statusDraftLine(String reason);

  /// No description provided for @treePinLabel.
  ///
  /// In en, this message translates to:
  /// **'{tag}, {status}'**
  String treePinLabel(String tag, String status);

  /// No description provided for @exampleValue.
  ///
  /// In en, this message translates to:
  /// **'e.g. {value}'**
  String exampleValue(String value);

  /// No description provided for @identifyQuota.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Pl@ntNet photo ID limit is used up. Search the offline list instead.'**
  String get identifyQuota;

  /// No description provided for @identifyBadKey.
  ///
  /// In en, this message translates to:
  /// **'The Pl@ntNet API key was rejected. Check it at my.plantnet.org, then search the offline list for now.'**
  String get identifyBadKey;

  /// No description provided for @identifyDomainNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Pl@ntNet blocked this web address. Add it under Authorised domains at my.plantnet.org, then try again.'**
  String get identifyDomainNotAllowed;

  /// No description provided for @mapGroup.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get mapGroup;

  /// No description provided for @baseMap.
  ///
  /// In en, this message translates to:
  /// **'Base map'**
  String get baseMap;

  /// No description provided for @chooseBaseMap.
  ///
  /// In en, this message translates to:
  /// **'Choose base map'**
  String get chooseBaseMap;

  /// No description provided for @baseMapOsm.
  ///
  /// In en, this message translates to:
  /// **'OpenStreetMap'**
  String get baseMapOsm;

  /// No description provided for @baseMapMapboxStreets.
  ///
  /// In en, this message translates to:
  /// **'Mapbox Streets'**
  String get baseMapMapboxStreets;

  /// No description provided for @baseMapMapboxSatellite.
  ///
  /// In en, this message translates to:
  /// **'Mapbox Satellite'**
  String get baseMapMapboxSatellite;

  /// No description provided for @baseMapGoogleRoadmap.
  ///
  /// In en, this message translates to:
  /// **'Google Maps'**
  String get baseMapGoogleRoadmap;

  /// No description provided for @baseMapGoogleSatellite.
  ///
  /// In en, this message translates to:
  /// **'Google Satellite'**
  String get baseMapGoogleSatellite;

  /// No description provided for @baseMapOfflineGrid.
  ///
  /// In en, this message translates to:
  /// **'Offline grid'**
  String get baseMapOfflineGrid;

  /// No description provided for @baseMapNeedsMapboxToken.
  ///
  /// In en, this message translates to:
  /// **'Needs a Mapbox access token in this build'**
  String get baseMapNeedsMapboxToken;

  /// No description provided for @baseMapNeedsGoogleKey.
  ///
  /// In en, this message translates to:
  /// **'Needs a Google Maps key in this build'**
  String get baseMapNeedsGoogleKey;

  /// No description provided for @baseMapNeedsSignal.
  ///
  /// In en, this message translates to:
  /// **'Needs signal'**
  String get baseMapNeedsSignal;

  /// No description provided for @baseMapNoSignal.
  ///
  /// In en, this message translates to:
  /// **'Works with no signal'**
  String get baseMapNoSignal;

  /// No description provided for @mapUnavailable.
  ///
  /// In en, this message translates to:
  /// **'{map} couldn\'t load ({code}). Showing the offline grid.'**
  String mapUnavailable(String map, String code);

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @photosTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get photosTitle;

  /// No description provided for @photoPosition.
  ///
  /// In en, this message translates to:
  /// **'{kind} · {index} of {count}'**
  String photoPosition(String kind, int index, int count);

  /// No description provided for @zoomHint.
  ///
  /// In en, this message translates to:
  /// **'Pinch or double-tap to zoom'**
  String get zoomHint;

  /// No description provided for @closePhoto.
  ///
  /// In en, this message translates to:
  /// **'Close photo'**
  String get closePhoto;

  /// No description provided for @viewPhoto.
  ///
  /// In en, this message translates to:
  /// **'View {kind} photo'**
  String viewPhoto(String kind);

  /// No description provided for @previousPhoto.
  ///
  /// In en, this message translates to:
  /// **'Previous photo'**
  String get previousPhoto;

  /// No description provided for @nextPhoto.
  ///
  /// In en, this message translates to:
  /// **'Next photo'**
  String get nextPhoto;

  /// No description provided for @toFixTitle.
  ///
  /// In en, this message translates to:
  /// **'To fix'**
  String get toFixTitle;

  /// No description provided for @reviewApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get reviewApproved;

  /// No description provided for @reviewSentBack.
  ///
  /// In en, this message translates to:
  /// **'Sent back'**
  String get reviewSentBack;

  /// No description provided for @reviewSentBackEdited.
  ///
  /// In en, this message translates to:
  /// **'Sent back · edited'**
  String get reviewSentBackEdited;

  /// No description provided for @reviewResubmitted.
  ///
  /// In en, this message translates to:
  /// **'Resubmitted'**
  String get reviewResubmitted;

  /// No description provided for @sentBackAt.
  ///
  /// In en, this message translates to:
  /// **'Sent back {when}'**
  String sentBackAt(String when);

  /// No description provided for @sentBackNoNote.
  ///
  /// In en, this message translates to:
  /// **'No note from the reviewer.'**
  String get sentBackNoNote;

  /// No description provided for @editApprovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit an approved record?'**
  String get editApprovedTitle;

  /// No description provided for @editApprovedBody.
  ///
  /// In en, this message translates to:
  /// **'This record is approved. Saving changes sends it back to review.'**
  String get editApprovedBody;

  /// No description provided for @editAnyway.
  ///
  /// In en, this message translates to:
  /// **'Edit anyway'**
  String get editAnyway;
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
