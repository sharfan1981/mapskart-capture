import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/settings/data/app_settings.dart';
import 'package:mapskart_capture/features/sync/auto_sync.dart';
import 'package:mapskart_capture/features/sync/network_status.dart';
import 'package:mapskart_capture/features/sync/sync_service.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_core/mapskart_core.dart';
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

/// A [SyncService] whose runs each wait for [release], and end as [result].
class _HeldSync implements SyncService {
  int runs = 0;
  SyncState result = const Done(0);
  Completer<void> _gate = Completer<void>();

  /// Lets the current run finish; the next run waits again.
  void release() {
    final g = _gate;
    _gate = Completer<void>();
    g.complete();
  }

  @override
  Future<SyncState> run() async {
    runs++;
    await _gate.future;
    return result;
  }
}

/// Answers at once.
class _InstantSync implements SyncService {
  int runs = 0;

  @override
  Future<SyncState> run() async {
    runs++;
    return const Done(0);
  }
}

class _Network implements NetworkStatus {
  @override
  Future<NetworkKind> current() async => NetworkKind.wifi;

  @override
  Stream<NetworkKind> get changes => const Stream.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SyncStatusNotifier', () {
    ProviderContainer containerFor(SyncService sync) {
      final c = ProviderContainer.test(
        overrides: [syncServiceProvider.overrideWithValue(sync)],
      );
      return c;
    }

    test('trigger_during_a_run_causes_exactly_one_follow_up', () async {
      final sync = _HeldSync();
      final notifier = containerFor(sync).read(syncStatusProvider.notifier);

      final first = notifier.run();
      await pumpEventQueue();
      // Two triggers while running: both dropped, one rerun remembered.
      expect(await notifier.run(), isNull);
      expect(await notifier.run(), isNull);
      expect(sync.runs, 1);

      sync.release();
      await pumpEventQueue();
      expect(sync.runs, 2, reason: 'the follow-up run started');
      sync.release();
      expect(await first, isA<Done>());
      await pumpEventQueue();
      expect(sync.runs, 2, reason: 'exactly one follow-up');
    });

    test('no_follow_up_without_a_trigger', () async {
      final sync = _HeldSync();
      final notifier = containerFor(sync).read(syncStatusProvider.notifier);

      final first = notifier.run();
      await pumpEventQueue();
      sync.release();
      await first;
      await pumpEventQueue();
      expect(sync.runs, 1);
    });

    test('no_follow_up_after_a_run_that_would_fail_again', () async {
      for (final ending in const <SyncState>[
        SignInAgain(),
        Offline(),
        WaitingForWifi(),
        SyncFailed('server'),
      ]) {
        final sync = _HeldSync()..result = ending;
        final notifier = containerFor(sync).read(syncStatusProvider.notifier);

        final first = notifier.run();
        await pumpEventQueue();
        expect(await notifier.run(), isNull);
        sync.release();
        expect(await first, ending);
        await pumpEventQueue();
        expect(sync.runs, 1, reason: '$ending');

        // The flag doesn't linger into a later run.
        sync.result = const Done(0);
        final later = notifier.run();
        await pumpEventQueue();
        sync.release();
        await later;
        await pumpEventQueue();
        expect(sync.runs, 2, reason: '$ending');
      }
    });
  });

  group('autoSyncProvider', () {
    Future<(ProviderContainer, _InstantSync)> setUpWith(
      Map<String, Object> prefsValues,
    ) async {
      SharedPreferences.setMockInitialValues(prefsValues);
      final prefs = await SharedPreferences.getInstance();
      final sync = _InstantSync();
      final api = FakeServerApi()..projects = const [_p1];
      final c = ProviderContainer.test(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          serverConfigProvider.overrideWithValue(
            const ServerConfig(url: 'https://x.supabase.co', anonKey: 'k'),
          ),
          serverApiProvider.overrideWithValue(api),
          syncServiceProvider.overrideWithValue(sync),
          networkStatusProvider.overrideWithValue(_Network()),
        ],
      );
      return (c, sync);
    }

    const session = Session(
      userId: 'user-1',
      displayName: 'Ahmad Rahman',
      memberships: [_p1],
      activeProjectId: '11111111-1111-4111-8111-111111111111',
    );

    test('cold_start_with_an_active_project_syncs_once', () async {
      final (c, sync) = await setUpWith({
        'session.v2': jsonEncode(session.toJson()),
      });

      c.listen(autoSyncProvider, (_, _) {});
      await pumpEventQueue();

      expect(sync.runs, 1);
    });

    test('sign_in_activating_a_project_syncs', () async {
      final (c, sync) = await setUpWith({});
      c.listen(autoSyncProvider, (_, _) {});
      await pumpEventQueue();
      expect(sync.runs, 0, reason: 'signed out');

      await c
          .read(sessionProvider.notifier)
          .signIn('AR123', 'pw', keepSignedIn: true);
      await pumpEventQueue();

      expect(sync.runs, 1);
    });

    test('activation_respects_the_auto_sync_setting', () async {
      final (c, sync) = await setUpWith({
        'session.v2': jsonEncode(session.toJson()),
        'settings.v1': jsonEncode(const AppSettings(autoSync: false).toJson()),
      });

      c.listen(autoSyncProvider, (_, _) {});
      await pumpEventQueue();

      expect(sync.runs, 0);
    });
  });

  test(
    'pending_counts_only_this_users_records_in_the_active_project',
    () async {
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
      TreeRecord tree(String id, {String? project, String? collector}) =>
          TreeRecord.fromJson({
            ...emptyTree(id: id).toJson(),
            'status': RecordStatus.saved.name,
            'synced': false,
            'projectId': project,
            'collectorId': collector,
          });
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
              tree('mine', project: _p1.projectId, collector: 'user-1'),
              tree('theirs', project: _p1.projectId, collector: 'user-2'),
              tree('elsewhere', project: 'other', collector: 'user-1'),
            ]),
          ),
        ],
      )..listen(pendingSyncProvider, (_, _) {});
      await pumpEventQueue();

      expect([for (final r in c.read(pendingSyncProvider)) r.id], ['mine']);
    },
  );
}
