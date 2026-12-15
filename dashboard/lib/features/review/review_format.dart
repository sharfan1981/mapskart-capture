import 'package:intl/intl.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/review/review_api.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A review-page time: "14 Dec 08:42", local.
String reviewTime(DateTime t) => DateFormat.MMMd().add_Hm().format(t.toLocal());

/// A 0–1 score as "82%".
String percentOf(AppLocalizations l10n, double score) =>
    l10n.percentValue((score * 100).round());

/// The label of a photo kind (`fullTree`, `leaf`...).
String photoLabel(AppLocalizations l10n, String kind) => switch (kind) {
  'fullTree' => l10n.photoFullTree,
  'trunk' => l10n.photoTrunk,
  'canopy' => l10n.photoCanopy,
  'tag' => l10n.photoTag,
  'leaf' => l10n.photoLeaf,
  'bark' => l10n.photoBark,
  _ => kind,
};

/// "leaf + bark", "leaf" or "bark".
String organsLabel(AppLocalizations l10n, List<String> organs) {
  final names = [
    for (final o in organs)
      switch (o) {
        'leaf' => l10n.organLeaf,
        'bark' => l10n.organBark,
        _ => o,
      },
  ];
  return names.reduce(l10n.organsBoth);
}

/// The first word of [name], or null for none.
String? firstNameOf(String? name) {
  final words = (name ?? '').trim().split(RegExp(r'\s+'));
  return words.first.isEmpty ? null : words.first;
}

/// The "Species: please check against ..." line for a picked match.
String speciesNoteLine(AppLocalizations l10n, String sci, String? local) =>
    local == null || local.isEmpty
    ? l10n.speciesNoteLineNoLocal(sci)
    : l10n.speciesNoteLine(sci, local);

/// What a failed decision tells the reviewer.
String decisionError(AppLocalizations l10n, String code) => switch (code) {
  'forbidden' => l10n.decisionForbidden,
  'needs_aal2' => l10n.decisionNeedsAal2,
  'offline' => l10n.errOffline,
  _ => l10n.errGeneric,
};

/// What a failed species re-check tells the reviewer.
String recheckError(AppLocalizations l10n, String code) => switch (code) {
  'not_configured' => l10n.speciesNotConfigured,
  'offline' => l10n.errOffline,
  'invalid' => l10n.speciesRecheckNeedsPhoto,
  'forbidden' => l10n.decisionForbidden,
  'needs_aal2' => l10n.decisionNeedsAal2,
  _ => l10n.speciesRetry,
};

/// The organs a re-check would send, for the button label.
List<String> recheckOrgans(TreeReview r) => [
  for (final p in recheckPhotos(r.photos)) p.kind,
];

/// A raised panel with a title, as on the canvas.
class ReviewCard extends StatelessWidget {
  const ReviewCard({
    required this.title,
    required this.child,
    this.trailing,
    super.key,
  });

  final String title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(PulseSpace.s5, 18, PulseSpace.s5, 18),
      decoration: BoxDecoration(
        color: PulseColors.surfaceRaised,
        border: Border.all(color: PulseColors.line),
        borderRadius: BorderRadius.circular(PulseRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PulseSpace.s3,
        children: [
          Row(
            spacing: PulseSpace.s3,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          child,
        ],
      ),
    );
  }
}

/// [children] in as many equal columns of at least [minWidth] as fit,
/// wrapping to new rows.
class ReviewGrid extends StatelessWidget {
  const ReviewGrid({required this.children, required this.minWidth, super.key});

  final List<Widget> children;
  final double minWidth;

  static const double gap = PulseSpace.s4;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final fit = ((box.maxWidth + gap) / (minWidth + gap)).floor();
        final cols = fit.clamp(1, children.length);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [
            for (var i = 0; i < children.length; i += cols)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: gap,
                children: [
                  for (var j = i; j < i + cols; j++)
                    Expanded(
                      child: j < children.length
                          ? children[j]
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}
