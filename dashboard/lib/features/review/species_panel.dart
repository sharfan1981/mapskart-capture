import 'package:mapskart_core/mapskart_core.dart' hide SpeciesCheck, TreeStatus;
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/review/review_api.dart';
import 'package:mapskart_dashboard/features/review/review_format.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One species the panel lists.
typedef SpeciesMatch = ({
  String sci,
  String? local,
  double? score,
  bool collectorChose,
});

/// The matches to show: the latest check's (best first), with the
/// collector's choice first when the check didn't find it.
List<SpeciesMatch> speciesMatches(TreeReview r) {
  final chose = r.species?.scientificName;
  final latest = r.speciesChecks.isEmpty ? null : r.speciesChecks.first;
  final list = <SpeciesMatch>[
    for (final m in latest?.matches ?? const <SpeciesSuggestion>[])
      (
        sci: m.scientificName,
        local: m.localName,
        score: m.score,
        collectorChose: m.scientificName == chose,
      ),
  ];
  if (r.species case final s? when !list.any((m) => m.collectorChose)) {
    list.insert(0, (
      sci: s.scientificName,
      local: s.localName,
      score: s.score,
      collectorChose: true,
    ));
  }
  return list;
}

/// The phone's species and Pl@ntNet matches, and (for those who may
/// review) "Check again with leaf + bark" and picking another match.
class SpeciesPanel extends StatelessWidget {
  const SpeciesPanel({
    required this.review,
    required this.pickedSci,
    this.onPick,
    this.onRecheck,
    this.recheckBusy = false,
    this.recheckError,
    super.key,
  });

  final TreeReview review;

  /// The match the reviewer picked; null for the collector's.
  final String? pickedSci;

  /// Null when the viewer may not review: no picking, no re-check.
  final ValueChanged<String>? onPick;
  final VoidCallback? onRecheck;
  final bool recheckBusy;

  /// What went wrong with the last re-check, already in words.
  final String? recheckError;

  bool get _canReview => onPick != null;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final matches = speciesMatches(review);
    final chose = review.species?.scientificName;
    final selected = pickedSci ?? chose;
    final latest = review.speciesChecks.isEmpty
        ? null
        : review.speciesChecks.first;
    final organs = recheckOrgans(review);

    final runNote = switch (latest) {
      SpeciesCheck(source: 'dashboard', :final at, :final organs) =>
        l10n.speciesCheckedHere(reviewTime(at), organsLabel(l10n, organs)),
      SpeciesCheck(:final at, :final organs) when organs.isNotEmpty =>
        l10n.speciesCheckedPhone(reviewTime(at), organsLabel(l10n, organs)),
      _ => switch (review.species?.source) {
        SpeciesSource.plantNet => l10n.speciesFromPlantNet,
        SpeciesSource.search => l10n.speciesFromSearch,
        null => null,
      },
    };

    final top = latest?.matches.isEmpty ?? true ? null : latest!.matches.first;
    final (verdict, verdictColor) = switch (()) {
      _ when pickedSci != null && pickedSci != chose => (
        l10n.speciesDifferent,
        PulseColors.warning,
      ),
      _ when latest != null && latest.matches.isEmpty => (
        l10n.speciesNoMatch,
        PulseColors.warning,
      ),
      _ when top != null && top.scientificName == chose => (
        l10n.speciesAgrees(percentOf(l10n, top.score)),
        PulseColors.pulseGreen,
      ),
      _ when top != null && chose != null => (
        l10n.speciesDisagrees,
        PulseColors.warning,
      ),
      _ => (null, PulseColors.inkMuted),
    };

    return ReviewCard(
      title: l10n.speciesTitle,
      trailing: _canReview
          ? _RecheckButton(
              organs: organs,
              busy: recheckBusy,
              onPressed: organs.isEmpty || recheckBusy ? null : onRecheck,
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PulseSpace.s2,
        children: [
          if (runNote != null)
            Text(
              runNote,
              style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
            ),
          if (_canReview && organs.isEmpty)
            Text(
              l10n.speciesRecheckNeedsPhoto,
              style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
            ),
          if (recheckError case final e?)
            Text(
              e,
              key: const Key('recheckError'),
              style: const TextStyle(fontSize: 13, color: PulseColors.danger),
            ),
          if (matches.isEmpty)
            Text(
              l10n.speciesNone,
              style: const TextStyle(color: PulseColors.inkMuted),
            ),
          for (final m in matches)
            _MatchRow(
              match: m,
              selected: m.sci == selected,
              onTap: onPick == null ? null : () => onPick!(m.sci),
            ),
          if (verdict != null)
            Text(
              verdict,
              key: const Key('speciesVerdict'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: verdictColor,
              ),
            ),
          Text(
            l10n.speciesAttribution,
            style: const TextStyle(fontSize: 11, color: PulseColors.inkHint),
          ),
        ],
      ),
    );
  }
}

class _RecheckButton extends StatelessWidget {
  const _RecheckButton({
    required this.organs,
    required this.busy,
    required this.onPressed,
  });

  final List<String> organs;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = l10n.speciesRecheck(
      organsLabel(l10n, organs.isEmpty ? const ['leaf', 'bark'] : organs),
    );
    return OutlinedButton(
      key: const Key('recheckSpecies'),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: PulseSpace.s2,
        children: [
          if (busy)
            const SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          Text(label),
        ],
      ),
    );
  }
}

class _MatchRow extends StatelessWidget {
  const _MatchRow({
    required this.match,
    required this.selected,
    required this.onTap,
  });

  final SpeciesMatch match;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final score = match.score;
    final barColor = switch (score) {
      null => PulseColors.inkMuted,
      >= 0.5 => PulseColors.pulseGreen,
      >= 0.2 => PulseColors.warning,
      _ => PulseColors.inkMuted,
    };
    return Semantics(
      selected: selected,
      button: onTap != null,
      label: l10n.speciesPick(match.sci),
      child: Material(
        color: selected ? PulseColors.surfaceSelected : Colors.transparent,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: selected ? PulseColors.pulseGreen : PulseColors.line,
          ),
          borderRadius: BorderRadius.circular(PulseRadius.md),
        ),
        child: InkWell(
          key: Key('match-${match.sci}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(PulseRadius.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kMinTouchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PulseSpace.s3,
                vertical: PulseSpace.s2,
              ),
              child: Row(
                spacing: PulseSpace.s3,
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 18,
                    color: selected
                        ? PulseColors.pulseGreen
                        : PulseColors.inkMuted,
                  ),
                  Expanded(
                    child: Wrap(
                      spacing: PulseSpace.s2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          match.sci,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        if (match.local case final l?)
                          Text(
                            l,
                            style: const TextStyle(
                              fontSize: 13,
                              color: PulseColors.inkMuted,
                            ),
                          ),
                        if (match.collectorChose)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: PulseColors.surfaceSelected,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              l10n.speciesCollectorChose,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: PulseColors.pulseGreen,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (score != null) ...[
                    SizedBox(
                      width: 96,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: score.clamp(0, 1).toDouble(),
                          minHeight: 6,
                          color: barColor,
                          backgroundColor: PulseColors.line,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        percentOf(l10n, score),
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
