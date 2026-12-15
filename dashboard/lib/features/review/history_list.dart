import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/review/review_api.dart';
import 'package:mapskart_dashboard/features/review/review_format.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One line of the record history.
typedef _Event = ({DateTime? at, String title, String? detail, Color color});

/// The label of a QC check name (`photos`, `measure.height`...).
String qcLabel(AppLocalizations l10n, String check) => switch (check) {
  'photos' => l10n.qcPhotos,
  'gps' => l10n.qcGps,
  'measure.height' => l10n.qcHeight,
  'measure.canopy' => l10n.qcCanopy,
  'measure.dbh' => l10n.qcDbh,
  'proportion' => l10n.qcProportion,
  'species' => l10n.qcSpecies,
  'condition' => l10n.qcCondition,
  _ => check,
};

/// Record history: captured, synced, QC flags, reviews and species
/// checks, oldest first, then "Waiting for Admin review" while it waits.
class HistoryList extends StatelessWidget {
  const HistoryList({required this.review, super.key});

  final TreeReview review;

  List<_Event> _events(AppLocalizations l10n) {
    final row = review.row;
    final collector = row.collectorName ?? l10n.historyCollectorUnknown;
    final sep = l10n.listSeparator;
    final events = <_Event>[
      if (review.capturedAt case final t?)
        (
          at: t,
          title: l10n.historyCaptured(collector, reviewTime(t)),
          detail: [
            if (review.appVersion case final v?) l10n.historyApp(v),
            ?review.device,
          ].join(sep),
          color: PulseColors.inkMuted,
        ),
      (
        at: row.syncedAt,
        title: l10n.historySynced(
          review.photos.length,
          reviewTime(row.syncedAt),
        ),
        detail: null,
        color: PulseColors.inkMuted,
      ),
      for (final q in review.qc)
        if (q.severity != 'pass')
          (
            at: row.syncedAt,
            title: l10n.historyQcFlag(qcLabel(l10n, q.check)),
            detail: null,
            color: PulseColors.warning,
          ),
      for (final r in review.reviews) _reviewEvent(l10n, r),
      for (final c in review.speciesChecks.reversed)
        (
          at: c.at,
          title: c.source == 'dashboard'
              ? l10n.historySpeciesHere(
                  c.byName ?? l10n.historyReviewerUnknown,
                  organsLabel(
                    l10n,
                    c.organs.isEmpty ? const ['leaf'] : c.organs,
                  ),
                  reviewTime(c.at),
                )
              : l10n.historySpeciesPhone(
                  organsLabel(
                    l10n,
                    c.organs.isEmpty ? const ['leaf'] : c.organs,
                  ),
                  reviewTime(c.at),
                ),
          detail: c.matches.isEmpty
              ? l10n.speciesNoMatch
              : l10n.historySpeciesTop(
                  c.matches.first.scientificName,
                  percentOf(l10n, c.matches.first.score),
                ),
          color: PulseColors.inkMuted,
        ),
    ];
    // Oldest first; equal times keep the order above (a stable sort).
    final indexed = events.indexed.toList()
      ..sort((a, b) {
        final byTime = a.$2.at!.compareTo(b.$2.at!);
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    return [
      for (final (_, e) in indexed) e,
      if (row.status == TreeStatus.isNew || row.status == TreeStatus.qcFlag)
        (
          at: null,
          title: l10n.historyWaiting,
          detail: null,
          color: const Color(0xFF4C9BFF),
        ),
    ];
  }

  static _Event _reviewEvent(AppLocalizations l10n, ReviewEntry r) {
    final who = r.reviewerName ?? l10n.historyReviewerUnknown;
    final time = reviewTime(r.at);
    return switch (r.state) {
      'approved' => (
        at: r.at,
        title: l10n.historyApproved(who, time),
        detail: r.note,
        color: PulseColors.pulseGreen,
      ),
      'sent_back' => (
        at: r.at,
        title: l10n.historySentBack(who, time),
        detail: r.note,
        color: PulseColors.danger,
      ),
      'resubmitted' => (
        at: r.at,
        title: l10n.historyResubmitted(time),
        detail: null,
        color: const Color(0xFF4C9BFF),
      ),
      _ => (
        at: r.at,
        title: l10n.historyNew(time),
        detail: r.note,
        color: PulseColors.inkMuted,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ReviewCard(
      key: const Key('historyList'),
      title: l10n.historyTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PulseSpace.s3,
        children: [
          for (final e in _events(l10n))
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: PulseSpace.s3,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: e.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        e.title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (e.detail case final d? when d.isNotEmpty)
                        Text(
                          d,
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
