import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/app.dart';
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_capture/features/trees/data/photo_storage_memory.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';
import '../helpers/fake_server_api.dart';

FakeServerApi _twoProjects() => FakeServerApi()
  ..projects = const [
    Membership(
      projectId: '11111111-1111-4111-8111-111111111111',
      projectName: 'POC Nilai',
      role: 'user',
      tagPrefix: 'T-',
      collectorCode: 'AR',
    ),
    Membership(
      projectId: '22222222-2222-4222-8222-222222222222',
      projectName: 'Putrajaya Park',
      role: 'user',
      tagPrefix: 'PJ-',
      collectorCode: 'AR',
    ),
  ];

Future<void> _pumpApp(WidgetTester tester, FakeServerApi api) async {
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
        photoStorageProvider.overrideWithValue(MemoryPhotoStorage()),
        serverConfigProvider.overrideWithValue(
          const ServerConfig(url: 'https://x.supabase.co', anonKey: 'k'),
        ),
        serverApiProvider.overrideWithValue(api),
      ],
      child: const MapskartCaptureApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _signIn(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).at(0), 'AR123');
  await tester.enterText(find.byType(TextField).at(1), 'secret');
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sign_in_then_choose_project_reaches_home', (tester) async {
    final api = _twoProjects();
    await _pumpApp(tester, api);

    await _signIn(tester);
    expect(api.calls.first.$1, 'signIn');
    expect(api.calls.first.$2, ['ar123@staff.mapskart.com.my', 'secret']);

    expect(find.text('Choose a project'), findsOneWidget);
    expect(find.text('POC Nilai'), findsOneWidget);
    await tester.tap(find.text('Putrajaya Park'));
    await tester.pumpAndSettle();

    expect(find.text('Recent trees'), findsOneWidget);
    expect(find.text('Putrajaya Park'), findsOneWidget);
  });

  testWidgets('must_change_password_blocks_home_until_changed', (tester) async {
    final api = _twoProjects()
      ..projects = [_twoProjects().projects.first]
      ..profile = const Profile(
        userId: 'user-1',
        displayName: 'Ahmad Rahman',
        staffId: 'AR123',
        mustChangePassword: true,
      );
    await _pumpApp(tester, api);

    await _signIn(tester);
    expect(find.text('Set a new password'), findsWidgets);
    expect(find.text('Recent trees'), findsNothing);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'short');
    await tester.enterText(fields.at(1), 'short');
    await tester.tap(find.widgetWithText(FilledButton, 'Save password'));
    await tester.pumpAndSettle();
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    expect(api.methodsCalled, isNot(contains('changePassword')));

    await tester.enterText(fields.at(0), 'long-enough');
    await tester.enterText(fields.at(1), 'long-enough!');
    await tester.tap(find.widgetWithText(FilledButton, 'Save password'));
    await tester.pumpAndSettle();
    expect(find.text("The passwords don't match."), findsOneWidget);

    await tester.enterText(fields.at(1), 'long-enough');
    await tester.tap(find.widgetWithText(FilledButton, 'Save password'));
    await tester.pumpAndSettle();
    expect(api.methodsCalled, contains('changePassword'));
    expect(find.text('Recent trees'), findsOneWidget);
    expect(find.text('POC Nilai'), findsOneWidget);
  });

  testWidgets('wrong_password_shows_its_message', (tester) async {
    final api = _twoProjects()
      ..passwords = {'ar123@staff.mapskart.com.my': 'right'};
    await _pumpApp(tester, api);
    await _signIn(tester);
    expect(find.text('Wrong staff ID or password. Try again.'), findsOneWidget);
  });
}
