import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/auth/change_password_screen.dart';
import 'package:mapskart_dashboard/features/auth/load_failed_screen.dart';
import 'package:mapskart_dashboard/features/auth/mfa_enrol_screen.dart';
import 'package:mapskart_dashboard/features/auth/mfa_screen.dart';
import 'package:mapskart_dashboard/features/auth/no_access_screen.dart';
import 'package:mapskart_dashboard/features/auth/reset_request_screen.dart';
import 'package:mapskart_dashboard/features/auth/set_password_screen.dart';
import 'package:mapskart_dashboard/features/auth/sign_in_screen.dart';
import 'package:mapskart_dashboard/features/shell/app_shell.dart';
import 'package:mapskart_dashboard/features/trees/trees_screen.dart';
import 'package:material_ui/material_ui.dart';

abstract final class Routes {
  static const home = '/';
  static const trees = '/trees';
  static const people = '/people';
  static const starting = '/starting';
  static const signIn = '/sign-in';
  static const reset = '/reset';
  static const setPassword = '/set-password';
  static const changePassword = '/change-password';
  static const mfa = '/mfa';
  static const mfaEnrol = '/mfa-enrol';
  static const noAccess = '/no-access';
  static const loadFailed = '/load-failed';

  /// One tree's review page.
  static String tree(String id) => '$trees/${Uri.encodeComponent(id)}';
}

/// Reachable in any stage.
const Set<String> _openRoutes = {Routes.reset, Routes.setPassword};

/// The screen each stage waits on.
String _gateFor(AuthStage stage) => switch (stage) {
  SignedOut() => Routes.signIn,
  MustChangePassword() => Routes.changePassword,
  NeedsMfaEnrol() => Routes.mfaEnrol,
  NeedsMfa() => Routes.mfa,
  NoAccess() => Routes.noAccess,
  LoadFailed() => Routes.loadFailed,
  Ready() => Routes.home,
};

const Set<String> _gateRoutes = {
  Routes.starting,
  Routes.signIn,
  Routes.changePassword,
  Routes.mfa,
  Routes.mfaEnrol,
  Routes.noAccess,
  Routes.loadFailed,
};

/// Where [location] should redirect for [stage], or null to stay.
String? redirectFor(AuthStage? stage, String location) {
  if (_openRoutes.contains(location)) return null;
  if (stage == null) {
    return location == Routes.starting ? null : Routes.starting;
  }
  final gate = _gateFor(stage);
  if (stage is Ready) {
    return _gateRoutes.contains(location) ? gate : null;
  }
  return location == gate ? null : gate;
}

GoRoute _route(String path, Widget Function(BuildContext) build) => GoRoute(
  path: path,
  pageBuilder: (context, state) =>
      NoTransitionPage(key: state.pageKey, child: build(context)),
);

/// The single app router. Every route but sign-in, reset and set-password
/// redirects by the sign-in stage.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref
    ..listen(authControllerProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);
  final router = GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) =>
        redirectFor(ref.read(authControllerProvider).value, state.uri.path),
    routes: [
      ShellRoute(
        pageBuilder: (context, state, child) =>
            NoTransitionPage(child: AppShell(child: child)),
        routes: [
          // Overview: Task 7.
          _route(
            Routes.home,
            (context) => Center(child: Text(context.l10n.homePlaceholder)),
          ),
          _route(Routes.trees, (_) => const TreesScreen()),
          // Tree review: Task 8.
          GoRoute(
            path: '${Routes.trees}/:id',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: Center(
                key: const Key('treePlaceholder'),
                child: Text(
                  context.l10n.treePlaceholder(state.pathParameters['id']!),
                ),
              ),
            ),
          ),
          // Users & access: Task 9.
          _route(
            Routes.people,
            (context) => Center(child: Text(context.l10n.screenComingSoon)),
          ),
        ],
      ),
      _route(
        Routes.starting,
        (_) => const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      _route(Routes.signIn, (_) => const SignInScreen()),
      _route(Routes.reset, (_) => const ResetRequestScreen()),
      _route(Routes.setPassword, (_) => const SetPasswordScreen()),
      _route(Routes.changePassword, (_) => const ChangePasswordScreen()),
      _route(Routes.mfa, (_) => const MfaScreen()),
      _route(Routes.mfaEnrol, (_) => const MfaEnrolScreen()),
      _route(Routes.noAccess, (_) => const NoAccessScreen()),
      _route(Routes.loadFailed, (_) => const LoadFailedScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
