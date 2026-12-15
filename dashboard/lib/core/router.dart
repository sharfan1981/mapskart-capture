import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/auth/change_password_screen.dart';
import 'package:mapskart_dashboard/features/auth/load_failed_screen.dart';
import 'package:mapskart_dashboard/features/auth/mfa_enrol_screen.dart';
import 'package:mapskart_dashboard/features/auth/mfa_screen.dart';
import 'package:mapskart_dashboard/features/auth/no_access_screen.dart';
import 'package:mapskart_dashboard/features/auth/reset_request_screen.dart';
import 'package:mapskart_dashboard/features/auth/set_password_screen.dart';
import 'package:mapskart_dashboard/features/auth/sign_in_screen.dart';
import 'package:mapskart_dashboard/features/overview/overview_screen.dart';
import 'package:mapskart_dashboard/features/people/people_screen.dart';
import 'package:mapskart_dashboard/features/review/review_screen.dart';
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

/// The query parameter that carries the page a person asked for through
/// the sign-in gates.
const fromParam = 'from';

/// [gate], remembering [from] (null or home: nothing to remember).
String _gateWith(String gate, String? from) =>
    from == null || from == Routes.home
    ? gate
    : Uri(path: gate, queryParameters: {fromParam: from}).toString();

/// [from] when it is a page of this app a Ready person may land on, else
/// null. Only same-app paths: no scheme, no host, no `//` or `\`, and not
/// a gate or open route (so no loops and no open redirect).
String? safeFrom(String? from) {
  if (from == null || !from.startsWith('/') || from.startsWith('//')) {
    return null;
  }
  if (from.contains(r'\')) return null;
  final Uri uri;
  try {
    uri = Uri.parse(from);
  } on FormatException {
    return null;
  }
  if (uri.hasScheme || uri.hasAuthority) return null;
  if (_gateRoutes.contains(uri.path) || _openRoutes.contains(uri.path)) {
    return null;
  }
  return uri.toString();
}

/// Where [uri] should redirect for [stage], or null to stay.
///
/// A page asked for before the dashboard is Ready (a deep link, a reload)
/// rides along through `/starting` and every gate as `?from=`, and the
/// person lands on it once Ready. A session that runs out keeps it; an
/// explicit sign-out drops it, so the next person to sign in starts on
/// the default page, not the previous person's.
String? redirectFor(AuthStage? stage, Uri uri) {
  final path = uri.path;
  if (_openRoutes.contains(path)) return null;
  final atGate = _gateRoutes.contains(path);
  if (stage case SignedOut(explicit: true)) {
    return path == Routes.signIn && !uri.queryParameters.containsKey(fromParam)
        ? null
        : Routes.signIn;
  }
  final from = atGate ? safeFrom(uri.queryParameters[fromParam]) : '$uri';
  if (stage == null) {
    return path == Routes.starting ? null : _gateWith(Routes.starting, from);
  }
  if (stage is Ready) return atGate ? (from ?? Routes.home) : null;
  final gate = _gateFor(stage);
  return path == gate ? null : _gateWith(gate, from);
}

/// Where the router starts. On the web the browser's URL wins; tests
/// override this to cold-load a deep link.
final initialLocationProvider = Provider<String>((ref) => Routes.home);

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
    initialLocation: ref.read(initialLocationProvider),
    refreshListenable: refresh,
    redirect: (context, state) =>
        redirectFor(ref.read(authControllerProvider).value, state.uri),
    routes: [
      ShellRoute(
        pageBuilder: (context, state, child) =>
            NoTransitionPage(child: AppShell(child: child)),
        routes: [
          _route(Routes.home, (_) => const OverviewScreen()),
          _route(Routes.trees, (_) => const TreesScreen()),
          GoRoute(
            path: '${Routes.trees}/:id',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: ReviewScreen(treeId: state.pathParameters['id']!),
            ),
          ),
          _route(Routes.people, (_) => const PeopleScreen()),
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
