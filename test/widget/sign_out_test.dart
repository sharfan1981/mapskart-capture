import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/settings/presentation/settings_screen.dart';
import 'package:mapskart_capture/features/sync/sync_service.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/l10n/gen/app_localizations.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';
import '../helpers/fake_server_api.dart';

const _p1 = Membership(
  projectId: '11111111-1111-4111-8111-111111111111',
  projectName: 'POC Nilai',
  role: 'user',
  tagPrefix: 'T-',
  collectorCode: 'AR',
);

TreeRecord _tree(
  String id, {
  required String collector,
  String project = '11111111-1111-4111-8111-111111111111',
  bool synced = false,
}) => TreeRecord.fromJson({
  ...emptyTree(id: id).toJson(),
  'status': RecordStatus.saved.name,
  'synced': synced,
  'projectId': project,
  'collectorId': collector,
});

/// Pumps a button that runs [confirmSignOut] for [unsynced] trees and
/// records its answer.
Future<List<bool>> _pumpButton(WidgetTester tester, int unsynced) async {
  final answers = <bool>[];
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                answers.add(await confirmSignOut(context, unsynced)),
            child: const Text('go'),
          ),
        ),
      ),
    ),
  );
  return answers;
}

void main() {
  test('unsynced_count_is_this_users_saved_unsynced_trees', () async {
    SharedPreferences.setMockInitialValues({
      'session.v2': jsonEncode(
        const Session(
          userId: 'user-1',
          displayName: 'Ahmad Rahman',
          memberships: [_p1],
          activeProjectId: '11111111-1111-4111-8111-111111111111',
        ).toJson(),
      ),
    });
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        serverConfigProvider.overrideWithValue(
          const ServerConfig(url: 'https://x.supabase.co', anonKey: 'k'),
        ),
        serverApiProvider.overrideWithValue(
          FakeServerApi()..projects = const [_p1],
        ),
        treesProvider.overrideWith(
          (ref) => Stream.value([
            _tree('a', collector: 'user-1'),
            // In another project: still not uploaded.
            _tree('b', collector: 'user-1', project: 'other'),
            _tree('done', collector: 'user-1', synced: true),
            _tree('theirs', collector: 'user-2'),
          ]),
        ),
      ],
    )..listen(unsyncedTreesOfUserProvider, (_, _) {});
    await pumpEventQueue();

    expect(c.read(unsyncedTreesOfUserProvider), 2);
  });

  testWidgets('sign_out_with_unsynced_trees_asks_first', (tester) async {
    final answers = await _pumpButton(tester, 2);

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        '2 trees not uploaded yet. They stay on this phone and upload '
        'when you sign in again.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(answers, [false]);

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Sign out'),
      ),
    );
    await tester.pumpAndSettle();
    expect(answers, [false, true]);
  });

  testWidgets('sign_out_with_everything_synced_does_not_ask', (tester) async {
    final answers = await _pumpButton(tester, 0);

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(answers, [true]);
  });
}
