import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/photo_measure/photo_measure_screen.dart';
import 'package:mapskart_capture/features/trees/data/photo_storage_memory.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/features/trees/domain/measurements.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';
import '../helpers/test_png.dart';

/// Opens the tool for [target] over a launcher page and waits for the
/// 400×800 photo to decode.
Future<ProviderContainer> openTool(
  WidgetTester tester,
  PhotoTarget target, {
  TreeRecord Function(TreeRecord)? seed,
}) async {
  tester.view
    ..physicalSize = const Size(390 * 3, 844 * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final storage = MemoryPhotoStorage();
  final png = await testPng(tester, 400, 800);
  for (final k in PhotoKind.values) {
    await storage.save(png, 'a-${k.name}');
  }
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      clockProvider.overrideWithValue(FixedClock()),
      photoStorageProvider.overrideWithValue(storage),
    ],
  );
  addTearDown(container.dispose);
  var record = emptyTree().copyWith(
    photos: {
      for (final k in [PhotoKind.fullTree, PhotoKind.trunk, PhotoKind.canopy])
        k: 'a-${k.name}',
    },
  );
  if (seed != null) record = seed(record);
  // edit() needs an open record, so seed the state directly.
  container.read(captureProvider.notifier).state = record;

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PhotoMeasureScreen(
                      target: target,
                      photo: target.defaultPhoto,
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pump();
  await tester.pump();
  // Photo bytes and image size load asynchronously (real decoding).
  for (
    var i = 0;
    i < 300 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
    i++
  ) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
  return container;
}

String valueText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('measure-value'))).data!;

Future<void> tapButton(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(FilledButton, label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('height: defaults with a 1 m reference give 4.0 m; Use stores '
      'the photo method', (tester) async {
    final container = await openTool(tester, PhotoTarget.height);
    expect(find.text('Mark the ends of your reference'), findsOneWidget);
    await tapButton(tester, 'Next');
    expect(valueText(tester), '4.0 m');
    await tapButton(tester, 'Use');
    final r = container.read(captureProvider)!;
    expect(r.height.method, HeightMethod.photo);
    expect(r.heightM, closeTo(4.0, 1e-6));
    expect(find.text('open'), findsOneWidget); // back on the launcher
  });

  testWidgets('Next is disabled when the reference handles overlap', (
    tester,
  ) async {
    await openTool(tester, PhotoTarget.height);
    final a = tester.getCenter(find.byKey(const Key('handle-refA')));
    final b = tester.getCenter(find.byKey(const Key('handle-refB')));
    await tester.drag(find.byKey(const Key('handle-refB')), a - b);
    await tester.pumpAndSettle();
    final next = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Next'),
    );
    expect(next.onPressed, isNull);
    expect(
      find.text('Drag the handles to both ends of the reference'),
      findsOneWidget,
    );
  });

  testWidgets('dragging a line updates the value', (tester) async {
    await openTool(tester, PhotoTarget.height);
    await tapButton(tester, 'Next');
    await tester.drag(
      find.byKey(const Key('handle-lineA')),
      const Offset(0, 100),
    );
    await tester.pumpAndSettle();
    final meters = double.parse(valueText(tester).split(' ').first);
    expect(meters, lessThan(4.0));
    expect(meters, greaterThan(0));
  });

  testWidgets('DBH shows centimetres and stores the photo DBH method', (
    tester,
  ) async {
    final container = await openTool(tester, PhotoTarget.dbh);
    await tapButton(tester, 'Next');
    expect(valueText(tester), '75.0 cm');
    await tapButton(tester, 'Use');
    final r = container.read(captureProvider)!;
    expect(r.dbhMethod, DbhMethod.photo);
    expect(r.dbhCm, closeTo(75, 1e-6));
  });

  testWidgets('canopy Use for E–W fills canopyEastWestMeters only', (
    tester,
  ) async {
    final container = await openTool(tester, PhotoTarget.canopyNs);
    await tapButton(tester, 'Next');
    await tapButton(tester, 'Use for E–W');
    final r = container.read(captureProvider)!;
    expect(r.canopyEastWestMeters, closeTo(0.75, 1e-6));
    expect(r.canopyNorthSouthMeters, isNull);
    expect(r.photoMeasures.keys, [PhotoTarget.canopyEw]);
  });

  testWidgets('reopening shows saved marks on the measure step', (
    tester,
  ) async {
    final saved = await openTool(tester, PhotoTarget.height);
    await tapButton(tester, 'Next');
    await tester.drag(
      find.byKey(const Key('handle-lineA')),
      const Offset(0, 100),
    );
    await tester.pumpAndSettle();
    final shown = valueText(tester);
    await tapButton(tester, 'Use');
    final measure = saved.read(captureProvider)!.photoMeasures;

    await openTool(
      tester,
      PhotoTarget.height,
      seed: (r) => r.copyWith(photoMeasures: measure),
    );
    expect(find.byKey(const Key('measure-value')), findsOneWidget);
    expect(valueText(tester), shown);
  });

  testWidgets('a typed reference length rescales the value', (tester) async {
    await openTool(tester, PhotoTarget.height);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('ref-length')),
        matching: find.byType(TextField),
      ),
      '2',
    );
    await tester.pump();
    await tapButton(tester, 'Next');
    expect(valueText(tester), '8.0 m');
  });
}
