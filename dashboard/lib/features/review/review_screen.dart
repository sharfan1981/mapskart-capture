import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_core/mapskart_core.dart' hide SpeciesCheck, TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/core/router.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/overview/overview_providers.dart';
import 'package:mapskart_dashboard/features/review/decision_panel.dart';
import 'package:mapskart_dashboard/features/review/history_list.dart';
import 'package:mapskart_dashboard/features/review/photo_strip.dart';
import 'package:mapskart_dashboard/features/review/review_api.dart';
import 'package:mapskart_dashboard/features/review/review_format.dart';
import 'package:mapskart_dashboard/features/review/review_providers.dart';
import 'package:mapskart_dashboard/features/review/species_panel.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/tree_map.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:mapskart_dashboard/features/trees/trees_providers.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// True when [me] may approve or send back a tree of [projectId]: a Super
/// Admin, or an Admin of that project. The database enforces the same.
bool canReview(Me? me, String projectId) =>
    me != null &&
    (me.isSuperAdmin ||
        me.memberships.any((m) => m.projectId == projectId && m.isAdmin));

/// The tree after [current] in [queue] (wrapping round), skipping
/// [current]; null when nothing else waits.
String? nextInQueue(List<String> queue, String current) {
  final i = queue.indexOf(current);
  final rest = i < 0
      ? queue
      : [...queue.sublist(i + 1), ...queue.sublist(0, i)];
  return rest.isEmpty ? null : rest.first;
}

/// Screen 4: one tree's review. Admins and Super Admins of the tree's
/// project approve it or send it back, and can run Pl@ntNet again; anyone
/// else who can see the tree reads it.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({required this.treeId, super.key});

  final String treeId;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  final _note = TextEditingController();

  /// "This tree changed. It was reloaded."
  String? _banner;
  ReviewDecision? _choice;
  ReviewDecision? _done;
  String? _noteError;
  String? _decisionError;
  bool _busy = false;

  /// The tree to open after the decision, from the queue as it was.
  String? _next;

  /// The match the reviewer picked, null for the collector's.
  String? _pickedSci;

  /// The species line the pick added to the note.
  String? _speciesLine;
  bool _recheckBusy = false;
  String? _recheckError;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  ReviewApi get _api => ref.read(reviewApiProvider);

  Future<void> _reload() async {
    final provider = treeReviewProvider(widget.treeId);
    ref.invalidate(provider);
    await ref.read(provider.future);
  }

  /// Everything a review changes: this tree, the queue, the counts.
  void _invalidateAfterWrite() {
    ref
      ..invalidate(treeReviewProvider(widget.treeId))
      ..invalidate(reviewQueueProvider)
      ..invalidate(statusCountsProvider)
      ..invalidate(treePageProvider)
      ..invalidate(treePointsProvider)
      ..invalidate(overviewProvider)
      ..invalidate(overviewPointsProvider);
  }

  Future<void> _confirm(TreeReview r) async {
    final l10n = context.l10n;
    final choice = _choice;
    if (choice == null || _busy) return;
    final note = _note.text.trim();
    if (choice == ReviewDecision.sendBack && note.isEmpty) {
      setState(() => _noteError = l10n.decisionNoteRequired);
      return;
    }
    final queue = switch (ref
        .read(reviewQueueProvider(ref.read(scopeProvider)))
        .value) {
      Ok(:final value) => value,
      _ => const <String>[],
    };
    setState(() {
      _busy = true;
      _noteError = null;
      _decisionError = null;
    });
    final result = await _api.decide(
      r.row.id,
      choice,
      note: choice == ReviewDecision.sendBack ? note : null,
      treeUpdatedAt: r.updatedAt,
    );
    if (!mounted) return;
    switch (result) {
      case Ok():
        setState(() {
          _busy = false;
          _banner = null;
          _done = choice;
          _next = nextInQueue(queue, r.row.id);
        });
        _invalidateAfterWrite();
      case Err(failure: ApiFailure(code: 'stale_tree_version')):
        await _reload();
        if (!mounted) return;
        // The reviewer looks again at the new values and decides again;
        // the note they wrote stays.
        setState(() {
          _busy = false;
          _choice = null;
          _banner = l10n.reviewStale;
        });
      case Err(:final failure):
        setState(() {
          _busy = false;
          _decisionError = decisionError(l10n, failure.code);
        });
    }
  }

  Future<void> _recheck(TreeReview r) async {
    final l10n = context.l10n;
    setState(() {
      _recheckBusy = true;
      _recheckError = null;
    });
    final result = await _api.recheckSpecies(r.row.id);
    if (!mounted) return;
    if (result is Ok) await _reload();
    if (!mounted) return;
    setState(() {
      _recheckBusy = false;
      _recheckError = switch (result) {
        Err(:final failure) => recheckError(l10n, failure.code),
        Ok() => null,
      };
    });
  }

  void _pick(TreeReview r, String sci) {
    final l10n = context.l10n;
    final chose = r.species?.scientificName;
    var text = _note.text;
    if (_speciesLine case final old?) {
      text = text.contains('\n$old')
          ? text.replaceFirst('\n$old', '')
          : text.replaceFirst(old, '');
    }
    text = text.trimRight();
    String? line;
    if (sci != chose) {
      final m = speciesMatches(r).firstWhere((m) => m.sci == sci);
      line = speciesNoteLine(l10n, m.sci, m.local);
      text = text.isEmpty ? line : '$text\n$line';
    }
    _note.text = text;
    setState(() {
      _pickedSci = sci == chose ? null : sci;
      _speciesLine = line;
      _noteError = null;
      if (line != null) _choice = ReviewDecision.sendBack;
    });
  }

  void _openNext(String id) {
    final uri = ref.read(locationProvider);
    context.go(uri.replace(path: Routes.tree(id)).toString());
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(treeReviewProvider(widget.treeId));
    return KeyedSubtree(
      key: const Key('reviewScreen'),
      child: switch (async.value) {
        null => const Center(child: CircularProgressIndicator()),
        Err(failure: ApiFailure(code: 'not_found')) => const _NotFound(),
        Err(:final failure) => _LoadError(
          failure: failure,
          onRetry: () => ref.invalidate(treeReviewProvider(widget.treeId)),
        ),
        Ok(:final value) => _content(context, value),
      },
    );
  }

  Widget _content(BuildContext context, TreeReview r) {
    final l10n = context.l10n;
    final me = ref.watch(meProvider);
    final reviewer = canReview(me, r.row.projectId);
    final latest = r.latestReview;
    final latestNote = latest?.state == 'sent_back' ? latest?.note : null;

    final Widget? decision = reviewer
        ? DecisionPanel(
            collectorFirstName: firstNameOf(r.row.collectorName),
            choice: _choice,
            onChoose: (d) => setState(() {
              _choice = d;
              _noteError = null;
              _decisionError = null;
            }),
            noteController: _note,
            noteError: _noteError,
            error: _decisionError,
            busy: _busy,
            done: _done,
            onNext: switch (_next) {
              final id? => () => _openNext(id),
              null => null,
            },
            onConfirm: () => unawaited(_confirm(r)),
          )
        : latestNote == null || latestNote.isEmpty
        ? null
        : ReviewCard(
            key: const Key('latestNote'),
            title: l10n.latestNoteTitle,
            child: Text(latestNote),
          );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        PulseSpace.s8,
        PulseSpace.s6,
        PulseSpace.s8,
        PulseSpace.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PulseSpace.s5,
        children: [
          if (_banner case final b?) _Banner(text: b),
          _Header(review: r),
          ReviewCard(
            title: l10n.photosTitle,
            child: PhotoStrip(photos: r.photos),
          ),
          SpeciesPanel(
            review: r,
            pickedSci: _pickedSci,
            onPick: reviewer && _done == null ? (s) => _pick(r, s) : null,
            onRecheck: reviewer ? () => unawaited(_recheck(r)) : null,
            recheckBusy: _recheckBusy,
            recheckError: _recheckError,
          ),
          ReviewGrid(
            minWidth: 300,
            children: [
              _Measurements(review: r),
              _QcCard(review: r),
              _Condition(review: r),
            ],
          ),
          ReviewGrid(
            minWidth: 340,
            children: [
              ?decision,
              HistoryList(review: r),
            ],
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('staleBanner'),
        padding: const EdgeInsets.all(PulseSpace.s4),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2210),
          border: Border.all(color: PulseColors.warning),
          borderRadius: BorderRadius.circular(PulseRadius.md),
        ),
        child: Row(
          spacing: PulseSpace.s3,
          children: [
            const Icon(Icons.refresh, color: PulseColors.warning),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.review});

  final TreeReview review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final row = review.row;
    final me = ref.watch(meProvider);
    final project = me?.memberships
        .where((m) => m.projectId == row.projectId)
        .map((m) => m.projectName)
        .firstOrNull;
    final collector = row.collectorName;
    final line = [
      ?project,
      ?row.zoneName,
      if (collector != null && review.device == null)
        l10n.reviewCapturedBy(collector),
      if (collector != null && review.device != null)
        l10n.reviewCapturedByOn(collector, review.device!),
      if (review.capturedAt case final t?) reviewTime(t),
      l10n.reviewSynced(reviewTime(row.syncedAt)),
    ].join(l10n.listSeparator);

    // The queue is for reviewers only.
    final queue = canReview(me, row.projectId)
        ? ref.watch(reviewQueueProvider(ref.watch(scopeProvider))).value
        : null;
    final queueText = switch (queue) {
      Ok(:final value) when value.contains(row.id) => l10n.reviewQueuePosition(
        value.indexOf(row.id) + 1,
        value.length,
      ),
      Ok(:final value) when value.isNotEmpty => l10n.reviewQueueCount(
        value.length,
      ),
      _ => null,
    };
    final status = row.status;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Row(
          spacing: PulseSpace.s3,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  switch (row.speciesScientific) {
                    final s? => l10n.reviewHeading(row.tag, s),
                    null => row.tag,
                  },
                  style: const TextStyle(
                    fontSize: 26,
                    height: 34 / 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: status.color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                status.label(l10n),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: status.color,
                ),
              ),
            ),
            if (queueText != null)
              Text(
                queueText,
                key: const Key('queuePosition'),
                style: const TextStyle(
                  fontSize: 13,
                  color: PulseColors.inkMuted,
                ),
              ),
          ],
        ),
        Text(
          line,
          style: const TextStyle(fontSize: 13, color: PulseColors.inkMuted),
        ),
      ],
    );
  }
}

class _Measurements extends StatelessWidget {
  const _Measurements({required this.review});

  final TreeReview review;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final row = review.row;
    String metres(double? v) =>
        v == null ? l10n.noValue : l10n.heightValue(v.toStringAsFixed(1));
    final heightNote = switch (review.heightMethod) {
      HeightMethod.clinometer => l10n.heightByClinometer,
      HeightMethod.laser => l10n.heightByLaser,
      HeightMethod.manual => l10n.heightByManual,
      HeightMethod.photo => l10n.measuredOnPhoto,
      null => null,
    };
    final dbhNote = switch ((review.dbhMethod, review.girthCm)) {
      (DbhMethod.photo, _) => l10n.measuredOnPhoto,
      (_, final g?) => l10n.dbhFromGirth(g.toStringAsFixed(0)),
      _ => null,
    };
    return ReviewCard(
      title: l10n.measurementsTitle,
      child: ReviewGrid(
        minWidth: 120,
        children: [
          _Measure(
            label: l10n.measureHeight,
            value: metres(row.heightM),
            note: heightNote,
          ),
          _Measure(
            label: l10n.measureDbh,
            value: row.dbhCm == null
                ? l10n.noValue
                : l10n.dbhValue(row.dbhCm!.toStringAsFixed(0)),
            note: dbhNote,
          ),
          _Measure(
            label: l10n.measureCanopyNs,
            value: metres(review.canopyNsM),
          ),
          _Measure(
            label: l10n.measureCanopyEw,
            value: metres(review.canopyEwM),
          ),
        ],
      ),
    );
  }
}

class _Measure extends StatelessWidget {
  const _Measure({required this.label, required this.value, this.note});

  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        if (note case final n?)
          Text(
            n,
            style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
          ),
      ],
    );
  }
}

class _QcCard extends StatelessWidget {
  const _QcCard({required this.review});

  final TreeReview review;

  static String _detail(AppLocalizations l10n, QcItem q) {
    if (q.severity == 'pass') return l10n.qcPassed;
    final d = q.detail ?? '';
    if (q.check == 'photos' && d.isNotEmpty) {
      return l10n.qcMissingPhotos(
        d.split(',').map((k) => photoLabel(l10n, k)).join(', '),
      );
    }
    return switch (d) {
      'missing' => l10n.qcDetailMissing,
      'outOfRange' => l10n.qcDetailOutOfRange,
      'typed' => l10n.qcDetailTyped,
      'tooCoarse' => l10n.qcDetailTooCoarse,
      'confirmed' => l10n.qcDetailConfirmed,
      'unconfirmed' => l10n.qcDetailUnconfirmed,
      _ => d,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ReviewCard(
      title: l10n.qcTitle,
      child: review.qc.isEmpty
          ? Text(
              l10n.qcNone,
              style: const TextStyle(color: PulseColors.inkMuted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: PulseSpace.s2,
              children: [
                for (final q in review.qc)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: PulseSpace.s3,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: switch (q.severity) {
                            'pass' => PulseColors.pulseGreen,
                            'warn' => PulseColors.warning,
                            _ => PulseColors.danger,
                          },
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          switch (q.severity) {
                            'pass' => Icons.check,
                            'warn' => Icons.priority_high,
                            _ => Icons.close,
                          },
                          size: 14,
                          color: PulseColors.onGreen,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              qcLabel(l10n, q.check),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              _detail(l10n, q),
                              style: const TextStyle(
                                fontSize: 12,
                                color: PulseColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _Condition extends ConsumerWidget {
  const _Condition({required this.review});

  final TreeReview review;

  static String _defect(AppLocalizations l10n, String d) => switch (d) {
    'lean' => l10n.defectLean,
    'cavity' => l10n.defectCavity,
    'deadBranches' => l10n.defectDeadBranches,
    'cracks' => l10n.defectCracks,
    'rootDamage' => l10n.defectRootDamage,
    'fungi' => l10n.defectFungi,
    'pests' => l10n.defectPests,
    'touchesWires' => l10n.defectTouchesWires,
    _ => d,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final row = review.row;
    final health = switch (review.health) {
      'good' => l10n.healthGood,
      'fair' => l10n.healthFair,
      'poor' => l10n.healthPoor,
      final h => h,
    };
    final risk = switch (review.risk) {
      'low' => l10n.riskLow,
      'moderate' => l10n.riskModerate,
      'high' => l10n.riskHigh,
      final r => r,
    };
    final lean = switch ((review.leanDeg, review.leanToward)) {
      (final d?, final t?) when t.isNotEmpty => l10n.conditionLean(
        d.toStringAsFixed(0),
        t,
      ),
      (final d?, _) => l10n.conditionLeanNoDirection(d.toStringAsFixed(0)),
      _ => null,
    };
    final chips = [
      if (health != null) l10n.conditionHealth(health),
      if (risk != null) l10n.conditionRisk(risk),
      for (final d in review.defects)
        if (d != 'lean' || lean == null) _defect(l10n, d),
      ?lean,
    ];
    final (lat, lng) = (row.lat, row.lng);
    final location = switch ((lat, lng, review.gpsAccuracyM)) {
      (final la?, final ln?, final acc?) => l10n.locationWithAccuracy(
        la.toStringAsFixed(5),
        ln.toStringAsFixed(5),
        acc.toStringAsFixed(1),
      ),
      (final la?, final ln?, null) => l10n.locationOnly(
        la.toStringAsFixed(5),
        ln.toStringAsFixed(5),
      ),
      _ => l10n.locationNone,
    };
    final zones = switch (ref.watch(zonesProvider(row.projectId)).value) {
      Ok(:final value) => value,
      _ => const <ZoneShape>[],
    };
    return ReviewCard(
      title: l10n.conditionTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PulseSpace.s3,
        children: [
          Wrap(
            spacing: PulseSpace.s2,
            runSpacing: PulseSpace.s2,
            children: [
              for (final c in chips)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: PulseColors.line),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(c, style: const TextStyle(fontSize: 12)),
                ),
            ],
          ),
          if (lat != null && lng != null)
            SizedBox(
              height: 160,
              child: TreeMap(
                compact: true,
                zones: zones,
                selectedId: row.id,
                points: [
                  TreePoint(
                    id: row.id,
                    tag: row.tag,
                    lat: lat,
                    lng: lng,
                    status: row.status,
                  ),
                ],
              ),
            ),
          Text(
            location,
            style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _NotFound extends ConsumerWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scope = ref.watch(scopeProvider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: PulseSpace.s3,
          children: [
            const Icon(Icons.search_off, size: 40, color: PulseColors.inkMuted),
            Text(
              l10n.reviewNotFoundTitle,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            Text(
              l10n.reviewNotFoundBody,
              textAlign: TextAlign.center,
              style: const TextStyle(color: PulseColors.inkMuted),
            ),
            TextButton(
              key: const Key('backToRecords'),
              onPressed: () => context.go(
                Uri(
                  path: Routes.trees,
                  queryParameters: {'p': scope.param},
                ).toString(),
              ),
              child: Text(l10n.reviewBackToRecords),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.failure, required this.onRetry});

  final ApiFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: PulseSpace.s3,
        children: [
          Text(
            failure.code == 'offline' ? l10n.errOffline : l10n.reviewLoadFailed,
          ),
          OutlinedButton(onPressed: onRetry, child: Text(l10n.loadRetry)),
        ],
      ),
    );
  }
}
