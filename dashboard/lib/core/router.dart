import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:material_ui/material_ui.dart';

abstract final class Routes {
  static const home = '/';
}

/// The single app router. Later tasks add sign-in and the screens.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: Routes.home,
    routes: [
      GoRoute(
        path: Routes.home,
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: Scaffold(
            body: Center(child: Text(context.l10n.homePlaceholder)),
          ),
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
