import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/core/router.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/overview/overview_providers.dart';
import 'package:mapskart_dashboard/features/people/people_providers.dart';
import 'package:mapskart_dashboard/features/review/review_providers.dart';
import 'package:mapskart_dashboard/features/trees/tree_map.dart';
import 'package:mapskart_dashboard/features/trees/trees_providers.dart';
import 'package:mapskart_dashboard/l10n/gen/app_localizations.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_auth_api.dart';
import 'fake_overview_api.dart';
import 'fake_people_api.dart';
import 'fake_review_api.dart';
import 'fake_trees_api.dart';

/// Pumps the real router over [api], so redirects by stage are tested.
/// The screens read trees from [trees] (a default fake when null),
/// reviews from [review] (by default one per tree of [trees]) and people
/// from [people]. Maps start on the plain grid so tests fetch no tiles.
/// [initialLocation] is the URL the app is cold-loaded at.
Future<void> pumpRouterApp(
  WidgetTester tester,
  FakeAuthApi api, {
  FakeTreesApi? trees,
  FakeOverviewApi? overview,
  FakeReviewApi? review,
  FakePeopleApi? people,
  String? initialLocation,
  Size size = const Size(1440, 900),
}) async {
  final treesApi = trees ?? FakeTreesApi();
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authApiProvider.overrideWithValue(api),
        treesApiProvider.overrideWithValue(treesApi),
        overviewApiProvider.overrideWithValue(overview ?? FakeOverviewApi()),
        reviewApiProvider.overrideWithValue(
          review ?? FakeReviewApi.fromTrees(treesApi.trees),
        ),
        peopleApiProvider.overrideWithValue(people ?? FakePeopleApi()),
        if (initialLocation != null)
          initialLocationProvider.overrideWithValue(initialLocation),
        baseMapProvider.overrideWith(
          () => BaseMapController(initial: BaseMap.offlineGrid),
        ),
      ],
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(
          theme: buildPulseTheme(),
          routerConfig: ref.watch(routerProvider),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Navigates the app pumped by [pumpRouterApp] to [location].
Future<void> goTo(WidgetTester tester, String location) async {
  ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
      .read(routerProvider)
      .go(location);
  await tester.pumpAndSettle();
}

/// The location the router shows now.
Uri currentUri(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
        .read(routerProvider)
        .routerDelegate
        .currentConfiguration
        .uri;
