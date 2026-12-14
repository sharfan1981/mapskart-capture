import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/settings/data/app_settings.dart';
import 'package:mapskart_capture/features/settings/data/settings_repository.dart';
import 'package:mapskart_capture/features/sync/install_id.dart';
import 'package:mapskart_capture/features/sync/network_status.dart';
import 'package:mapskart_capture/features/sync/sync_ledger.dart';
import 'package:mapskart_capture/features/sync/sync_payload.dart';
import 'package:mapskart_capture/features/trees/data/photo_storage.dart';
import 'package:mapskart_capture/features/trees/data/tag_counter.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_core/mapskart_core.dart';

/// What the header and Settings show about sync.
sealed class SyncState {
  const SyncState();
}

/// No sync has run yet.
final class Idle extends SyncState {
  const Idle();
}

final class Running extends SyncState {
  const Running();
}

/// "Photos on Wi-Fi only" is on and the phone is not on Wi-Fi.
final class WaitingForWifi extends SyncState {
  const WaitingForWifi();
}

final class Offline extends SyncState {
  const Offline();
}

/// The server session ended; the collector must sign in again.
final class SignInAgain extends SyncState {
  const SignInAgain();
}

/// [count] records the server refused; they wait for an edit (or, after
/// `not_member`, for an Admin).
final class NeedsAttention extends SyncState {
  const NeedsAttention(this.count);
  final int count;
}

/// The run finished; [count] records were synced.
final class Done extends SyncState {
  const Done(this.count);
  final int count;
}

/// Any other failure: `not_configured`, `no_project`, `server`, ...
final class SyncFailed extends SyncState {
  const SyncFailed(this.code);
  final String code;
}

/// Uploads the active project's saved records to the Mapskart server.
abstract interface class SyncService {
  /// Runs one sync and returns how it ended. Never throws.
  Future<SyncState> run();
}

/// No server is configured, so every run reports that honestly and records
/// stay queued on the device.
class UnconfiguredSyncService implements SyncService {
  const UnconfiguredSyncService();

  @override
  Future<SyncState> run() async => const SyncFailed('not_configured');
}

/// Photos first, then records. A record is marked synced only after all its
/// photos are uploaded and `sync_push` lists it as accepted; on any failure
/// it stays queued. Field data is never changed because of a server answer,
/// except a generated tag rejected as `duplicate_tag`, which gets the next
/// number.
class ServerSyncService implements SyncService {
  ServerSyncService({
    required this._api,
    required this._repo,
    required this._ledger,
    required this._tags,
    required this._photos,
    required this._network,
    required this._installId,
    required this._project,
    required this._settings,
    this._appVersion,
    Duration callTimeout = const Duration(seconds: 60),
  }) : _timeout = callTimeout;

  final ServerApi _api;
  final TreeRepository _repo;
  final SyncLedger _ledger;
  final TagCounter _tags;
  final PhotoStorage _photos;
  final NetworkStatus _network;
  final String _installId;
  final Membership? Function() _project;
  final AppSettings Function() _settings;
  final String? _appVersion;
  final Duration _timeout;

  static const batchSize = 200;

  /// Saved, unsynced records of [project].
  List<TreeRecord> _queued(Membership project) => [
    for (final r in _repo.all)
      if (r.projectId == project.projectId &&
          r.status == RecordStatus.saved &&
          !r.synced)
        r,
  ];

  /// Rejected, and not edited since.
  bool _waitsForEdit(TreeRecord r) {
    final at = _ledger.rejectedAt(r.id);
    return _ledger.rejection(r.id) != null &&
        at != null &&
        at.isAtSameMomentAs(r.updatedAt);
  }

  @override
  Future<SyncState> run() async {
    final project = _project();
    if (project == null) return const SyncFailed('no_project');
    final settings = _settings();

    final pending = [
      for (final r in _queued(project))
        if (!_waitsForEdit(r)) r,
    ];
    if (pending.isEmpty) return _finished(project, 0);

    if (settings.photosOnWifiOnly) {
      switch (await _network.current()) {
        case NetworkKind.wifi:
          break;
        case NetworkKind.none:
          return const Offline();
        case NetworkKind.mobile:
          return const WaitingForWifi();
      }
    }

    // 1. Photos. A record goes on only when every photo it has is uploaded.
    final ready = <(TreeRecord, List<Map<String, Object?>>)>[];
    ServerFailure? photoFailure;
    for (final r in pending) {
      final entries = <Map<String, Object?>>[];
      var complete = true;
      for (final MapEntry(key: kind, value: key) in r.photos.entries) {
        if (!_ledger.photoUploaded(r.id, kind, key)) {
          final Uint8List? bytes;
          try {
            bytes = await _photos.load(key);
          } on Object catch (e) {
            photoFailure ??= ServerFailure('photo_unreadable', cause: e);
            complete = false;
            break;
          }
          // Gone from the phone: send the record without it.
          if (bytes == null) continue;
          final uploaded = await _call(
            () => _api.uploadPhoto(
              photoPath(project.projectId, r.id, kind),
              bytes!,
            ),
          );
          if (uploaded case Err(:final failure)) {
            if (_endsRun(failure)) return _stateFor(failure, project);
            photoFailure ??= failure;
            complete = false;
            break;
          }
          await _ledger.markPhotoUploaded(r.id, kind, key);
        }
        entries.add(photoEntry(project.projectId, r.id, kind));
      }
      if (complete) ready.add((r, entries));
    }

    // 2. Records, in batches.
    var synced = 0;
    var refreshedHighWater = false;
    for (var start = 0; start < ready.length; start += batchSize) {
      final batch = ready.sublist(
        start,
        (start + batchSize).clamp(0, ready.length),
      );
      final sent = {for (final (r, _) in batch) r.id: r};
      final pushed = await _call(
        () => _api.syncPush(project.projectId, [
          for (final (r, photos) in batch)
            syncItem(
              r,
              requiredGpsMeters: settings.requiredGpsAccuracyMeters,
              photos: photos,
              installId: _installId,
              appVersion: _appVersion,
            ),
        ]),
      );
      final PushOutcome outcome;
      switch (pushed) {
        case Ok(:final value):
          outcome = value;
        case Err(:final failure):
          return _stateFor(failure, project);
      }

      final accepted = {
        for (final id in outcome.accepted)
          if (sent.containsKey(id)) id,
      };
      await _repo.markSynced(
        accepted,
        versions: {for (final id in accepted) id: sent[id]!.updatedAt},
      );
      for (final id in accepted) {
        if (_repo.byId(id)?.synced ?? false) {
          synced++;
          await _ledger.clear(id);
        }
      }

      for (final MapEntry(key: id, value: code) in outcome.rejected.entries) {
        final r = sent[id];
        if (r == null) continue;
        if (code == 'duplicate_tag' &&
            TagCounter.numberOf(project, r.tag) != null) {
          if (!refreshedHighWater) {
            refreshedHighWater = true;
            await refreshTagHighWater(_tags, _api, project.projectId);
          }
          await _renumber(r, project);
        } else {
          await _ledger.markRejected(id, code, r.updatedAt);
        }
      }
    }

    if (photoFailure != null) return _stateFor(photoFailure, project);
    return _finished(project, synced);
  }

  /// Gives [sent] the next number in its series. Saving changes its
  /// `updatedAt`, so the next sync sends it again. An edit made during the
  /// sync is left alone: it is sent next time anyway.
  Future<void> _renumber(TreeRecord sent, Membership project) async {
    final current = _repo.byId(sent.id);
    if (current == null ||
        !current.updatedAt.isAtSameMomentAs(sent.updatedAt)) {
      return;
    }
    final n = _repo.nextTagNumber(project);
    final renamed = TreeRecord.fromJson({
      ...current.toJson(),
      'tag': TagCounter.format(project, n),
    });
    final saved = await _repo.put(renamed, status: current.status);
    if (saved case Ok()) await _tags.raiseTo(project.projectId, n);
  }

  SyncState _finished(Membership project, int synced) {
    final refused = _queued(project).where(_waitsForEdit).length;
    return refused > 0 ? NeedsAttention(refused) : Done(synced);
  }

  /// `session_expired` and `not_member` end the run at once: every other
  /// call would fail the same way.
  static bool _endsRun(ServerFailure f) =>
      f.code == 'session_expired' || f.code == 'not_member';

  SyncState _stateFor(ServerFailure f, Membership project) => switch (f.code) {
    'offline' => const Offline(),
    'session_expired' => const SignInAgain(),
    'not_member' => NeedsAttention(_queued(project).length),
    final code => SyncFailed(code),
  };

  Future<Result<T, ServerFailure>> _call<T>(
    Future<Result<T, ServerFailure>> Function() call,
  ) async {
    try {
      return await call().timeout(_timeout);
    } on TimeoutException catch (e) {
      return Err(ServerFailure('offline', cause: e));
    } on Object catch (e) {
      return Err(ServerFailure('server', cause: e));
    }
  }
}

final syncServiceProvider = Provider<SyncService>((ref) {
  if (!ref.watch(serverConfigProvider).isConfigured) {
    return const UnconfiguredSyncService();
  }
  return ServerSyncService(
    api: ref.watch(serverApiProvider),
    repo: ref.watch(treeRepositoryProvider),
    ledger: ref.watch(syncLedgerProvider),
    tags: ref.watch(tagCounterProvider),
    photos: ref.watch(photoStorageProvider),
    network: ref.watch(networkStatusProvider),
    installId: ref.watch(installIdProvider),
    project: () => ref.read(sessionProvider)?.active,
    settings: () => ref.read(settingsProvider),
    appVersion: appVersion,
  );
});

/// The single write path for [SyncState]. Only one sync runs at a time.
class SyncStatusNotifier extends Notifier<SyncState> {
  @override
  SyncState build() => const Idle();

  /// Runs one sync and returns how it ended, or null when a sync is already
  /// running (the trigger is dropped).
  Future<SyncState?> run() async {
    if (state is Running) return null;
    state = const Running();
    SyncState result;
    try {
      result = await ref.read(syncServiceProvider).run();
    } on Object {
      // A bug must not leave sync stuck in Running; records stay queued.
      result = const SyncFailed('server');
    }
    if (ref.mounted) state = result;
    return result;
  }
}

final syncStatusProvider = NotifierProvider<SyncStatusNotifier, SyncState>(
  SyncStatusNotifier.new,
);

/// Saved records waiting to upload. Derived from the record stream.
final pendingSyncProvider = Provider<List<TreeRecord>>((ref) {
  final trees = ref.watch(treesProvider).value ?? const [];
  return [
    for (final t in trees)
      if (t.status == RecordStatus.saved && !t.synced) t,
  ];
});

/// The "Sync now" button. Returns how the run ended; [Running] when a sync
/// was already under way.
Future<SyncState> syncNow(WidgetRef ref) async =>
    await ref.read(syncStatusProvider.notifier).run() ?? const Running();
