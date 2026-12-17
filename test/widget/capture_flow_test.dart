import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/app.dart';
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/services/camera_service.dart';
import 'package:mapskart_capture/features/capture/services/location_service.dart';
import 'package:mapskart_capture/features/capture/services/tilt_service.dart';
import 'package:mapskart_capture/features/trees/data/photo_storage_memory.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';

/// A stored session in the stub's single project.
final String _signedIn = jsonEncode({
  'userId': 'local',
  'displayName': 'a',
  'staffId': 'a',
  'memberships': [
    {
      'projectId': '00000000-0000-4000-8000-000000000001',
      'projectName': 'POC Nilai',
      'role': 'user',
      'tagPrefix': 'T-',
      'collectorCode': 'XX',
    },
  ],
  'activeProjectId': '00000000-0000-4000-8000-000000000001',
  'mustChangePassword': false,
});

/// A 1×1 PNG, so Image.memory has something real to decode.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwAD'
  'hgGAWjR9awAAAABJRU5ErkJggg==',
);

class FakeCamera implements CameraService {
  @override
  Future<Result<Uint8List?, CameraFailure>> takePhoto() async => Ok(_png);
}

class FakeLocation implements LocationService {
  @override
  Future<Result<GpsFix, LocationFailure>> takeFix({
    required double targetAccuracyMeters,
    Duration timeout = Duration.zero,
  }) async => const Ok(
    GpsFix(
      latitude: 2.83648,
      longitude: 101.78966,
      accuracyMeters: 3.4,
      source: GpsSource.device,
    ),
  );
}

class FakeTilt implements TiltService {
  @override
  Future<Result<double, TiltFailure>> readElevationDegrees() async =>
      const Ok(38);
  @override
  Future<Result<double, TiltFailure>> readTiltFromVerticalDegrees() async =>
      const Ok(12);
}

/// Starts the app already signed in, with fake camera, GPS and tilt.
Future<void> _pumpSignedIn(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(390 * 3, 844 * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'session.v2': _signedIn});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(FixedClock()),
        cameraServiceProvider.overrideWithValue(FakeCamera()),
        locationServiceProvider.overrideWithValue(FakeLocation()),
        tiltServiceProvider.overrideWithValue(FakeTilt()),
        photoStorageProvider.overrideWithValue(MemoryPhotoStorage()),
      ],
      child: const MapskartCaptureApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder.last);
  await tester.pumpAndSettle();
  await tester.tap(finder.last);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String label, String value) async {
  final field = find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byType(TextField),
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

void main() {
  testWidgets('sign in, capture a full tree, save it, see it on Home', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(FixedClock()),
          cameraServiceProvider.overrideWithValue(FakeCamera()),
          locationServiceProvider.overrideWithValue(FakeLocation()),
          tiltServiceProvider.overrideWithValue(FakeTilt()),
          photoStorageProvider.overrideWithValue(MemoryPhotoStorage()),
        ],
        child: const MapskartCaptureApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 0 · Sign in (stub accepts any credentials).
    expect(find.text('Sign in'), findsWidgets);
    await tester.enterText(find.byType(TextField).at(0), 'aina@mapskart.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret');
    await _tapText(tester, 'Sign in');

    // 1 · Home, empty.
    expect(find.text('POC Nilai'), findsOneWidget);
    expect(
      find.text('No trees yet today. Tap New tree to start.'),
      findsOneWidget,
    );
    await _tapText(tester, 'New tree');

    // 2 · Photos and GPS.
    expect(find.text('New tree · T-XX-00001'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(Icons.photo_camera_outlined));
      await tester.pumpAndSettle();
    }
    expect(find.text('All photos taken'), findsOneWidget);
    await _tapText(tester, 'Take GPS fix');
    expect(find.textContaining('Accuracy ±3.4 m'), findsOneWidget);
    await _tapText(tester, 'Next: measurements');

    // 3 · Measurements: clinometer with the tilt read for the top angle.
    await _enter(tester, 'Distance (m)', '15');
    final readTop = find.byTooltip('Read angle from phone for top');
    await tester.ensureVisible(readTop);
    await tester.pumpAndSettle();
    await tester.tap(readTop);
    await tester.pumpAndSettle();
    await _enter(tester, 'Angle to base (°)', '-6');
    await _enter(tester, 'North–South (m)', '11');
    await _enter(tester, 'East–West (m)', '10.5');
    await _enter(tester, 'Girth (cm)', '81');
    await tester.pumpAndSettle();
    expect(find.text('13.3 m'), findsOneWidget);
    expect(find.text('25.8 cm'), findsOneWidget);
    expect(find.text('All measurements done'), findsOneWidget);
    await _tapText(tester, 'Next: genus & species');

    // 4 · Species from the offline list, then confirm.
    await tester.enterText(find.byType(TextField).first, 'angsana');
    await tester.pumpAndSettle();
    await _tapText(tester, 'Pterocarpus indicus');
    expect(find.text('Pterocarpus'), findsOneWidget);
    await _tapText(tester, 'Unconfirmed · flagged for arborist');
    expect(find.text('Confirmed by collector'), findsOneWidget);
    await _tapText(tester, 'Next: condition & risk');

    // 5 · Condition.
    await _tapText(tester, 'Good');
    await _tapText(tester, 'Touches wires');
    expect(
      find.text(
        'No urgent action. Overhead cable noted for the utility owner.',
      ),
      findsOneWidget,
    );
    await _tapText(tester, 'Next: check & save');

    // 6 · Review: every check passes; save and start the next tree.
    expect(find.text('All required photos taken'), findsOneWidget);
    expect(find.text('Species confirmed'), findsOneWidget);
    await _tapText(tester, 'Save and start next tree');
    expect(find.text('T-XX-00001 saved'), findsOneWidget);
    expect(find.text('New tree · T-XX-00002'), findsOneWidget);

    // Back to Home: one ready tree waiting to sync.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('T-XX-00001 · Pterocarpus indicus'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
    expect(find.text('1 to sync'), findsOneWidget);

    // Open the saved record: its photos are listed and open full screen.
    await _tapText(tester, 'T-XX-00001 · Pterocarpus indicus');
    expect(find.text('Tree · T-XX-00001'), findsOneWidget);
    expect(find.text('Photos'), findsOneWidget);
    await _tapText(tester, 'Trunk');
    expect(find.text('Trunk · 2 of 3'), findsOneWidget);
    expect(find.text('Pinch or double-tap to zoom'), findsOneWidget);

    // Double-tap zooms in and locks paging so panning doesn't turn pages.
    final photo = find.byType(InteractiveViewer);
    double scale() => tester
        .widget<InteractiveViewer>(photo)
        .transformationController!
        .value
        .getMaxScaleOnAxis();
    PageView pages() => tester.widget<PageView>(find.byType(PageView));
    await tester.tap(photo);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(photo);
    await tester.pumpAndSettle();
    expect(scale(), closeTo(2.5, 0.01));
    expect(pages().physics, isA<NeverScrollableScrollPhysics>());

    // Double-tap again zooms out; then swipe to the next photo.
    await tester.tap(photo);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(photo);
    await tester.pumpAndSettle();
    expect(scale(), closeTo(1, 0.01));
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Canopy · 3 of 3'), findsOneWidget);

    // The arrow buttons page too (mouse users, screen readers).
    await tester.tap(find.byTooltip('Previous photo'));
    await tester.pumpAndSettle();
    expect(find.text('Trunk · 2 of 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Next photo'));
    await tester.pumpAndSettle();
    expect(find.text('Canopy · 3 of 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Close photo'));
    await tester.pumpAndSettle();
    expect(find.text('Tree · T-XX-00001'), findsOneWidget);

    // Home leaves the record unchanged.
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Recent trees'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
  });

  testWidgets('photo_step_shows_four_tiles', (tester) async {
    await _pumpSignedIn(tester);
    await _tapText(tester, 'New tree');

    for (final label in ['Full tree', 'Trunk', 'Canopy', 'Tag']) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('Leaf'), findsNothing);
  });

  testWidgets('Home mid-capture keeps the new tree as a draft', (tester) async {
    await _pumpSignedIn(tester);
    await _tapText(tester, 'New tree');
    await tester.tap(find.byIcon(Icons.photo_camera_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();

    expect(find.text('Recent trees'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    expect(find.textContaining('T-XX-00001'), findsOneWidget);
  });

  testWidgets('saving is blocked while checks fail; a draft is allowed', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'session.v2': _signedIn});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(FixedClock()),
        photoStorageProvider.overrideWithValue(MemoryPhotoStorage()),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MapskartCaptureApp(),
      ),
    );
    await tester.pumpAndSettle();
    await _tapText(tester, 'New tree');
    for (final next in [
      'Next: measurements',
      'Next: genus & species',
      'Next: condition & risk',
      'Next: check & save',
    ]) {
      await _tapText(tester, next);
    }
    await _tapText(tester, 'Save and start next tree');
    expect(
      find.text('Fix the failed checks to save. You can still save a draft.'),
      findsOneWidget,
    );
    await _tapText(tester, 'Save as draft · finish on site');
    expect(find.text('Draft'), findsOneWidget);
    expect(
      container.read(treeRepositoryProvider).all.single.status,
      RecordStatus.draft,
    );
  });

  test('retaking a photo drops the marks made on it', () async {
    // A new tree needs an active project.
    SharedPreferences.setMockInitialValues({'session.v2': _signedIn});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(FixedClock()),
        cameraServiceProvider.overrideWithValue(FakeCamera()),
        photoStorageProvider.overrideWithValue(MemoryPhotoStorage()),
      ],
    );
    addTearDown(container.dispose);
    const scale = PhotoScale(
      a: ImagePoint(0.5, 0.55),
      b: ImagePoint(0.5, 0.75),
      meters: 1,
      imageWidth: 400,
      imageHeight: 800,
    );
    PhotoMeasure on(PhotoKind k) => PhotoMeasure(
      photo: k,
      scale: scale,
      a: const ImagePoint(0.5, 0.1),
      b: const ImagePoint(0.5, 0.9),
    );
    final notifier = container.read(captureProvider.notifier)
      ..startNew()
      ..edit(
        (r) => r.copyWith(
          photoMeasures: {
            PhotoTarget.dbh: on(PhotoKind.trunk),
            PhotoTarget.height: on(PhotoKind.fullTree),
          },
        ),
      );
    await notifier.takePhoto(PhotoKind.trunk);
    expect(container.read(captureProvider)!.photoMeasures.keys, [
      PhotoTarget.height,
    ]);
  });

  group('Measure on photo', () {
    const scale = PhotoScale(
      a: ImagePoint(0.5, 0.55),
      b: ImagePoint(0.5, 0.75),
      meters: 1,
      imageWidth: 400,
      imageHeight: 800,
    );
    const canopyMarks = PhotoMeasure(
      photo: PhotoKind.canopy,
      scale: scale,
      a: ImagePoint(0.35, 0.5),
      b: ImagePoint(0.65, 0.5),
    );

    /// Signed in, a new tree open on the Measure step.
    Future<ProviderContainer> openMeasure(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'session.v2': _signedIn});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer.test(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(FixedClock()),
          cameraServiceProvider.overrideWithValue(FakeCamera()),
          photoStorageProvider.overrideWithValue(MemoryPhotoStorage()),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MapskartCaptureApp(),
        ),
      );
      await tester.pumpAndSettle();
      await _tapText(tester, 'New tree');
      await _tapText(tester, 'Next: measurements');
      return container;
    }

    /// Waits for the photo tool to finish loading its photo (real decoding,
    /// slower in a browser than on the VM).
    Future<void> settleAsync(WidgetTester tester) async {
      final ready = find.byKey(const Key('ref-length'));
      for (var i = 0; i < 300 && ready.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    testWidgets('Photo height method shows Measure on photo and opens the '
        'tool', (tester) async {
      final container = await openMeasure(tester);
      await tester.runAsync(
        () => container
            .read(captureProvider.notifier)
            .takePhoto(PhotoKind.fullTree),
      );
      await tester.pumpAndSettle();
      // The height picker comes before the DBH picker.
      await _tap(tester, find.text('Photo').first);
      expect(
        container.read(captureProvider)!.height.method,
        HeightMethod.photo,
      );
      expect(find.text('Distance (m)'), findsNothing);
      final open = find.byKey(const Key('measure-photo-height'));
      await tester.ensureVisible(open);
      await tester.pumpAndSettle();
      await tester.tap(open);
      await settleAsync(tester);
      expect(find.text('Mark the ends of your reference'), findsOneWidget);
    });

    testWidgets('a missing canopy photo is offered first, then the tool '
        'opens', (tester) async {
      final container = await openMeasure(tester);
      await _tap(tester, find.byKey(const Key('measure-photo-canopyNs')));
      expect(find.text('Take the canopy photo first'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Take photo'));
      await settleAsync(tester);
      expect(
        container.read(captureProvider)!.photos[PhotoKind.canopy],
        isNotNull,
      );
      expect(find.text('Mark the ends of your reference'), findsOneWidget);
    });

    testWidgets('typing canopy N–S drops its photo marks', (tester) async {
      final container = await openMeasure(tester);
      container
          .read(captureProvider.notifier)
          .edit(
            (r) => r.copyWith(
              canopyNorthSouthMeters: 7.5,
              photoMeasures: {PhotoTarget.canopyNs: canopyMarks},
            ),
          );
      await tester.pumpAndSettle();
      await _enter(tester, 'North–South (m)', '9');
      final r = container.read(captureProvider)!;
      expect(r.canopyNorthSouthMeters, 9);
      expect(r.photoMeasures, isEmpty);
    });

    testWidgets('switching DBH back to girth keeps the girth value', (
      tester,
    ) async {
      final container = await openMeasure(tester);
      await _enter(tester, 'Girth (cm)', '81');
      await _tap(tester, find.byKey(const Key('dbh-method-photo')));
      expect(container.read(captureProvider)!.dbhMethod, DbhMethod.photo);
      expect(find.text('Girth (cm)'), findsNothing);
      await _tap(tester, find.byKey(const Key('dbh-method-girth')));
      final r = container.read(captureProvider)!;
      expect(r.dbhMethod, DbhMethod.girth);
      expect(r.girthCm, 81);
      expect(find.text('25.8 cm'), findsOneWidget);
    });
  });
}
