/// Route paths, in one place.
abstract final class Routes {
  static const signIn = '/sign-in';
  static const home = '/';
  static const map = '/map';
  static const settings = '/settings';
  static const capturePhoto = '/capture/photo';
  static const captureMeasure = '/capture/measure';
  static const captureSpecies = '/capture/species';
  static const captureCondition = '/capture/condition';
  static const captureReview = '/capture/review';

  static bool isCapture(String path) => path.startsWith('/capture/');
}
