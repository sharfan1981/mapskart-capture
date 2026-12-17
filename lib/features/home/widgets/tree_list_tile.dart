import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/home/home_summary.dart';
import 'package:mapskart_capture/features/reviews/review_store.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:material_ui/material_ui.dart';

/// One row in Recent trees: number, species, key facts or the first
/// problem, and status.
class TreeListTile extends StatelessWidget {
  const TreeListTile({required this.view, required this.onTap, super.key});
  final TreeView view;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final r = view.record;
    final color = statusColor(view.status);
    final failure = view.checks.failures.firstOrNull;
    final facts = [
      if (r.heightM case final h?) l10n.heightShort(formatOneDecimal(h)),
      if (r.dbhCm case final d?) l10n.dbhShort(formatWhole(d)),
      formatTime(r.createdAt),
    ].join(' · ');
    final rejection = view.rejection;
    final showProblem = view.status != TreeStatus.ready && failure != null;
    final (detail, detailColor) = rejection != null
        ? (rejectionReason(l10n, rejection), PulseColors.danger)
        : showProblem
        ? (l10n.qcMessage(failure), color)
        : (facts, PulseColors.inkMuted);
    return Material(
      color: PulseColors.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PulseRadius.md),
        side: BorderSide(
          color: view.status == TreeStatus.ready ? PulseColors.line : color,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(PulseRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            spacing: 12,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: PulseColors.fieldGreen,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.park_outlined, color: PulseColors.ink),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r.tag} · '
                      '${r.species?.scientificName ?? l10n.speciesNotSet}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: detailColor),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 4,
                children: [
                  Text(
                    l10n.statusLabel(view.status),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  if (view.review case final review?) ReviewChipLabel(review),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One short line for a server rejection code.
String rejectionReason(AppLocalizations l10n, String code) => switch (code) {
  'duplicate_tag' => l10n.rejectedDuplicateTag,
  'invalid' => l10n.rejectedInvalid,
  'not_owner' => l10n.rejectedNotOwner,
  'wrong_project' => l10n.rejectedWrongProject,
  _ => l10n.rejectedOther,
};

/// The small Approved / Sent back / Resubmitted chip.
class ReviewChipLabel extends StatelessWidget {
  const ReviewChipLabel(this.chip, {super.key});
  final ReviewChip chip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (label, color) = switch (chip) {
      ReviewChip.approved => (l10n.reviewApproved, PulseColors.leafGreen),
      ReviewChip.sentBack => (l10n.reviewSentBack, PulseColors.danger),
      ReviewChip.sentBackEdited => (
        l10n.reviewSentBackEdited,
        PulseColors.warning,
      ),
      ReviewChip.resubmitted => (l10n.reviewResubmitted, PulseColors.inkMuted),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(PulseRadius.sm),
        border: Border.all(color: color),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }
}
