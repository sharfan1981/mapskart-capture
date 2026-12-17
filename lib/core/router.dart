import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/auth/presentation/change_password_screen.dart';
import 'package:mapskart_capture/features/auth/presentation/choose_project_screen.dart';
import 'package:mapskart_capture/features/auth/presentation/sign_in_screen.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/condition_screen.dart';
import 'package:mapskart_capture/features/capture/presentation/measure_screen.dart';
import 'package:mapskart_capture/features/capture/presentation/photo_gps_screen.dart';
import 'package:mapskart_capture/features/capture/presentation/photo_measure/photo_measure_screen.dart';
import 'package:mapskart_capture/features/capture/presentation/review_screen.dart';
import 'package:mapskart_capture/features/capture/presentation/species_screen.dart';
import 'package:mapskart_capture/features/home/home_screen.dart';
import 'package:mapskart_capture/features/map/map_screen.dart';
import 'package:mapskart_capture/features/settings/presentation/settings_screen.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:material_ui/material_ui.dart';

/// The single app router. In order: signed-out users go to sign-in, a
/// forced password change comes next, then choosing a project; capture
/// steps need an open record.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref
    ..listen(sessionProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);

  GoRoute route(String path, Widget screen) => GoRoute(
    path: path,
    pageBuilder: (_, state) =>
        NoTransitionPage(key: state.pageKey, child: screen),
  );

  final router = GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final path = state.matchedLocation;
      String? only(String route) => path == route ? null : route;
      if (session == null) return only(Routes.signIn);
      if (session.mustChangePassword) return only(Routes.changePassword);
      if (session.activeProjectId == null) return only(Routes.chooseProject);
      if (path == Routes.signIn || path == Routes.changePassword) {
        return Routes.home;
      }
      if (Routes.isCapture(path) && ref.read(captureProvider) == null) {
        return Routes.home;
      }
      return null;
    },
    routes: [
      route(Routes.signIn, const SignInScreen()),
      route(Routes.changePassword, const ChangePasswordScreen()),
      route(Routes.chooseProject, const ChooseProjectScreen()),
      route(Routes.home, const HomeScreen()),
      route(Routes.map, const MapScreen()),
      route(Routes.settings, const SettingsScreen()),
      route(Routes.capturePhoto, const PhotoGpsScreen()),
      route(Routes.captureMeasure, const MeasureScreen()),
      route(Routes.captureSpecies, const SpeciesScreen()),
      route(Routes.captureCondition, const ConditionScreen()),
      route(Routes.captureReview, const ReviewScreen()),
      GoRoute(
        path: Routes.captureMeasurePhoto,
        builder: (_, state) {
          final query = state.uri.queryParameters;
          final target =
              PhotoTarget.values.asNameMap()[query['target']] ??
              PhotoTarget.height;
          return PhotoMeasureScreen(
            target: target,
            photo:
                PhotoKind.values.asNameMap()[query['photo']] ??
                target.defaultPhoto,
          );
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
