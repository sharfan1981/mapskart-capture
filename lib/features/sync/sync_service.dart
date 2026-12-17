import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/reviews/review_store.dart';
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

/// Whether [r] waits to upload for [userId] working in [projectId]: saved,
/// unsynced, and theirs. The single rule for what sync sends and what the
/// "to sync" counts show.
bool isQueuedForSync(TreeRecord r, String projectId, String userId) =>
    r.projectId == projectId &&
    r.collectorId == userId &&
    r.status == RecordStatus.saved &&
    !r.synced;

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
///
/// Only the signed-in user's own records are sent: on a shared phone,
/// another collector's unsynced trees wait for them. The user is read once
/// at the start of a run; if a different user (or nobody) is signed in
/// before an upload, a push or the reviews merge, the run stops quietly
/// ([Idle]) and nothing more goes out under the new token.
///
/// After the push, reviews are pulled into [ReviewStore] (also when there
/// was nothing to push), unless the run ended offline or signed out.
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
    required this._user,
    required this._settings,
    this._appVersion,
    this._reviews,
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

  /// The signed-in user's id; null when nobody is (or the server client's
  /// token belongs to someone else).
  final String? Function() _user;
  final AppSettings Function() _settings;
  final String? _appVersion;

  /// Where pulled reviews go; null skips the pull.
  final ReviewStore? _reviews;
  final Duration _timeout;

  static const batchSize = 200;

  /// Saved, unsynced records of [project] made by [userId].
  List<TreeRecord> _queued(Membership project, String userId) => [
    for (final r in _repo.all)
      if (isQueuedForSync(r, project.projectId, userId)) r,
  ];

  /// Still on the phone. A record deleted during a run gets no upload, no
  /// push and no ledger or repository marks.
  bool _stored(String id) => _repo.byId(id) != null;

  /// Trees synced before the ledger's `accepted` mark existed have none; if
  /// one is edited (which unsyncs it) it would look unknown to the server.
  /// Marks every synced record that lacks it. Writes only when it changes.
  Future<void> _backfillAccepted() async {
    for (final r in _repo.all) {
      if (r.synced && !_ledger.accepted(r.id)) {
        await _ledger.markAccepted(r.id);
      }
    }
  }

  /// Rejected, and not edited since.
  bool _waitsForEdit(TreeRecord r) => _ledger.activeRejection(r) != null;

  @override
  Future<SyncState> run() async {
    await _backfillAccepted();
    final project = _project();
    if (project == null) return const SyncFailed('no_project');
    final userId = _user();
    if (userId == null) return const SignInAgain();
    bool sameUser() => _user() == userId;

    final state = await _push(project, userId, sameUser);
    // A failed pull is silent and leaves the run's state as it is.
    if (_reviews case final reviews?
        when state is! Offline &&
            state is! SignInAgain &&
            state is! Idle &&
            sameUser()) {
      await pullReviews(
        _api,
        reviews,
        timeout: _timeout,
        stillCurrent: sameUser,
      );
    }
    return state;
  }

  Future<SyncState> _push(
    Membership project,
    String userId,
    bool Function() sameUser,
  ) async {
    final settings = _settings();

    final pending = [
      for (final r in _queued(project, userId))
        if (!_waitsForEdit(r)) r,
    ];
    if (pending.isEmpty) return _finished(project, userId, 0);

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
      // Deleted on the phone since the run started: never sent.
      if (!_stored(r.id)) continue;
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
          if (!sameUser()) return const Idle();
          final uploaded = await _call(
            () => _api.uploadPhoto(
              photoPath(project.projectId, r.id, kind),
              bytes!,
            ),
          );
          if (uploaded case Err(:final failure)) {
            if (_endsRun(failure)) {
              return _stateFor(failure, project, userId);
            }
            photoFailure ??= failure;
            complete = false;
            break;
          }
          if (!_stored(r.id)) {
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
      final batch = [
        for (final item in ready.sublist(
          start,
          (start + batchSize).clamp(0, ready.length),
        ))
          if (_stored(item.$1.id)) item,
      ];
      if (batch.isEmpty) continue;
      final sent = {for (final (r, _) in batch) r.id: r};
      if (!sameUser()) return const Idle();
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
          return _stateFor(failure, project, userId);
      }

      final accepted = {
        for (final id in outcome.accepted)
          if (sent.containsKey(id) && _stored(id)) id,
      };
      // The server has these now, even ones edited meanwhile (left
      // unsynced below): they can no longer be deleted on the phone.
      for (final id in accepted) {
        await _ledger.markAccepted(id);
      }
      await _repo.markSynced(
        accepted,
        versions: {for (final id in accepted) id: sent[id]!.updatedAt},
      );
      for (final id in accepted) {
        if (_repo.byId(id)?.synced ?? false) {
          synced++;
          await _ledger.clearRejection(id);
        }
      }

      for (final MapEntry(key: id, value: code) in outcome.rejected.entries) {
        final r = sent[id];
        if (r == null || !_stored(id)) continue;
        if (code == 'duplicate_tag' &&
            TagCounter.numberOf(project, r.tag) != null &&
            // The high-water mark is per user: ask only under this one.
            sameUser()) {
          if (!refreshedHighWater) {
            refreshedHighWater = true;
            await refreshTagHighWater(_tags, _api, project.projectId);
          }
          await _repo.renumberIfUnchanged(r.id, r.updatedAt, project);
        } else {
          await _ledger.markRejected(id, code, r.updatedAt);
        }
      }
    }

    if (photoFailure != null) {
      return _stateFor(photoFailure, project, userId);
    }
    return _finished(project, userId, synced);
  }

  SyncState _finished(Membership project, String userId, int synced) {
    final refused = _queued(project, userId).where(_waitsForEdit).length;
    return refused > 0 ? NeedsAttention(refused) : Done(synced);
  }

  /// `session_expired`, `not_member` and `offline` end the run at once:
  /// every other call would fail the same way (offline after its own
  /// timeout).
  static bool _endsRun(ServerFailure f) =>
      f.code == 'session_expired' ||
      f.code == 'not_member' ||
      f.code == 'offline';

  SyncState _stateFor(ServerFailure f, Membership project, String userId) =>
      switch (f.code) {
        'offline' => const Offline(),
        'session_expired' => const SignInAgain(),
        'not_member' => NeedsAttention(_queued(project, userId).length),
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
  final api = ref.watch(serverApiProvider);
  return ServerSyncService(
    api: api,
    repo: ref.watch(treeRepositoryProvider),
    ledger: ref.watch(syncLedgerProvider),
    tags: ref.watch(tagCounterProvider),
    photos: ref.watch(photoStorageProvider),
    network: ref.watch(networkStatusProvider),
    installId: ref.watch(installIdProvider),
    project: () => ref.read(sessionProvider)?.active,
    user: () {
      final id = ref.read(sessionProvider)?.userId;
      final token = api.currentUserId;
      // The client's token must be this user's; without one, calls fail
      // as session_expired by themselves.
      return token == null || token == id ? id : null;
    },
    settings: () => ref.read(settingsProvider),
    appVersion: appVersion,
    reviews: ref.watch(reviewStoreProvider),
  );
});

/// The single write path for [SyncState]. Only one sync runs at a time.
class SyncStatusNotifier extends Notifier<SyncState> {
  /// A trigger arrived while a run was going (or while held).
  bool _rerun = false;

  /// A [whileNotSyncing] action is under way: no run starts.
  bool _held = false;

  @override
  SyncState build() => const Idle();

  /// Runs one sync and returns how it ended, or null when a sync is already
  /// running or [whileNotSyncing] holds sync off (then it runs once that
  /// ends). A trigger during a run is not lost: once the run ends, one
  /// more run follows (however many triggers came), so records saved or
  /// renumbered meanwhile go too. Not after a run that would end the same
  /// way again (offline, signed out, waiting for Wi-Fi, failed).
  Future<SyncState?> run() async {
    if (state is Running || _held) {
      _rerun = true;
      return null;
    }
    state = const Running();
    SyncState result;
    do {
      _rerun = false;
      try {
        result = await ref.read(syncServiceProvider).run();
      } on Object {
        // A bug must not leave sync stuck in Running; records stay queued.
        result = const SyncFailed('server');
      }
    } while (_rerun && _worthRunningAgain(result) && ref.mounted);
    _rerun = false;
    if (ref.mounted) state = result;
    return result;
  }

  /// Runs [action] with no sync under way, and keeps any sync from starting
  /// until it ends; a trigger meanwhile runs once it has. Returns null,
  /// without running [action], while a sync runs (or another action holds).
  /// Checked and taken in the same synchronous step, so nothing slips in
  /// between.
  Future<T?> whileNotSyncing<T extends Object>(
    Future<T> Function() action,
  ) async {
    if (state is Running || _held) return null;
    _held = true;
    try {
      return await action();
    } finally {
      _held = false;
      if (_rerun && ref.mounted) unawaited(run());
    }
  }

  /// [Idle] is a run stopped because another user signed in: their own
  /// records go in the follow-up.
  static bool _worthRunningAgain(SyncState s) =>
      s is Done || s is NeedsAttention || s is Idle;
}

final syncStatusProvider = NotifierProvider<SyncStatusNotifier, SyncState>(
  SyncStatusNotifier.new,
);

/// Saved records waiting to upload: the signed-in user's, in the active
/// project ([isQueuedForSync], as sync itself). Derived from the record
/// stream; empty while signed out or before a project is chosen.
final pendingSyncProvider = Provider<List<TreeRecord>>((ref) {
  final (userId, projectId) = ref.watch(
    sessionProvider.select((s) => (s?.userId, s?.activeProjectId)),
  );
  if (userId == null || projectId == null) return const [];
  final trees = ref.watch(treesProvider).value ?? const [];
  return [
    for (final t in trees)
      if (isQueuedForSync(t, projectId, userId)) t,
  ];
});

/// How many of the signed-in user's saved trees, in any project, are not
/// uploaded yet. 0 when signed out. Sign-out asks first when this is not 0.
final unsyncedTreesOfUserProvider = Provider<int>((ref) {
  final userId = ref.watch(sessionProvider.select((s) => s?.userId));
  if (userId == null) return 0;
  final trees = ref.watch(treesProvider).value ?? const [];
  return trees
      .where(
        (t) =>
            t.collectorId == userId &&
            t.status == RecordStatus.saved &&
            !t.synced,
      )
      .length;
});

/// The "Sync now" button. Returns how the run ended; [Running] when a sync
/// was already under way.
Future<SyncState> syncNow(WidgetRef ref) async =>
    await ref.read(syncStatusProvider.notifier).run() ?? const Running();
