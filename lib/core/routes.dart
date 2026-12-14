import 'package:mapskart_core/mapskart_core.dart';

/// Route paths, in one place.
abstract final class Routes {
  static const signIn = '/sign-in';
  static const changePassword = '/change-password';
  static const chooseProject = '/choose-project';
  static const home = '/';
  static const map = '/map';
  static const settings = '/settings';
  static const capturePhoto = '/capture/photo';
  static const captureMeasure = '/capture/measure';
  static const captureSpecies = '/capture/species';
  static const captureCondition = '/capture/condition';
  static const captureReview = '/capture/review';

  /// The photo measurement tool, pushed over Measure.
  static const captureMeasurePhoto = '/capture/measure/photo';

  static String measurePhoto(PhotoTarget target, PhotoKind photo) =>
      '$captureMeasurePhoto?target=${target.name}&photo=${photo.name}';

  static bool isCapture(String path) => path.startsWith('/capture/');
}
