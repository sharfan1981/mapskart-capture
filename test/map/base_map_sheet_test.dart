import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/features/map/data/map_keys.dart';
import 'package:mapskart_capture/features/map/domain/base_map.dart';
import 'package:mapskart_capture/features/map/widgets/base_map_sheet.dart';
import 'package:mapskart_capture/features/settings/data/settings_repository.dart';
import 'package:mapskart_capture/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The '' keys look redundant to the analyzer but keep these tests independent
// of keys a build may be given.
// ignore_for_file: avoid_redundant_argument_values

void main() {
  Future<ProviderContainer> pumpSheet(WidgetTester tester, MapKeys keys) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
        mapKeysProvider.overrideWithValue(keys),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showBaseMapSheet(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('picking a map saves it and closes the sheet', (tester) async {
    final container = await pumpSheet(
      tester,
      const MapKeys(mapboxAccessToken: '', googleMapsApiKey: ''),
    );
    expect(find.text('Choose base map'), findsOneWidget);

    await tester.tap(find.text('Offline grid'));
    await tester.pumpAndSettle();

    expect(container.read(settingsProvider).baseMap, BaseMap.offlineGrid);
    expect(find.text('Choose base map'), findsNothing);
  });

  testWidgets('maps without a key are shown but cannot be picked', (
    tester,
  ) async {
    final container = await pumpSheet(
      tester,
      const MapKeys(mapboxAccessToken: '', googleMapsApiKey: ''),
    );
    expect(
      find.text('Needs a Google Maps key in this build'),
      findsNWidgets(2),
    );

    await tester.tap(find.text('Google Maps'));
    await tester.pumpAndSettle();

    expect(container.read(settingsProvider).baseMap, BaseMap.osm);
    expect(find.text('Choose base map'), findsOneWidget);
  });

  testWidgets('with a Mapbox token, Mapbox can be picked', (tester) async {
    final container = await pumpSheet(
      tester,
      const MapKeys(mapboxAccessToken: 'pk.test', googleMapsApiKey: ''),
    );
    await tester.tap(find.text('Mapbox Satellite'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).baseMap, BaseMap.mapboxSatellite);
  });
}
