import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_buttons.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/photo_viewer.dart';
import 'package:mapskart_capture/features/home/home_summary.dart';
import 'package:mapskart_capture/features/reviews/review_store.dart';
import 'package:mapskart_capture/features/reviews/to_fix_section.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom panel: the selected tree, Open record and New tree here.
class TreeSheet extends ConsumerWidget {
  const TreeSheet({required this.view, super.key});
  final TreeView? view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final capture = ref.read(captureProvider.notifier);
    final v = view;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 20),
      decoration: const BoxDecoration(
        color: PulseColors.surface,
        border: Border(top: BorderSide(color: PulseColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          if (v == null)
            Text(
              l10n.mapSelectHint,
              textAlign: TextAlign.center,
              style: const TextStyle(color: PulseColors.inkMuted),
            )
          else
            _Details(view: v),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: SecondaryButton(
                  label: l10n.openRecord,
                  onPressed: v == null
                      ? null
                      : () async {
                          if (v.review == ReviewChip.approved &&
                              !await confirmEditApproved(context)) {
                            return;
                          }
                          if (context.mounted && capture.open(v.record.id)) {
                            context.go(Routes.captureReview);
                          }
                        },
                ),
              ),
              Expanded(
                child: PrimaryButton(
                  label: l10n.newTreeHere,
                  onPressed: () {
                    capture.startNew();
                    context.go(Routes.capturePhoto);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.view});
  final TreeView view;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final r = view.record;
    final failure = view.checks.failures.firstOrNull;
    final reason = failure == null ? '' : l10n.qcMessage(failure);
    final status = switch (view.status) {
      TreeStatus.ready => l10n.statusReadyLine,
      TreeStatus.fix => l10n.statusFixLine(reason),
      TreeStatus.draft => l10n.statusDraftLine(reason),
    };
    final facts = [
      if (r.heightM case final h?) l10n.heightShort(formatOneDecimal(h)),
      if (r.dbhCm case final d?) l10n.dbhShort(formatOneDecimal(d)),
    ].join(' · ');
    return Row(
      spacing: 12,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox.square(
            dimension: 56,
            child: switch (r.photos[PhotoKind.fullTree]) {
              final key? => StoredPhoto(photoKey: key, semanticLabel: ''),
              null => const ColoredBox(
                color: PulseColors.fieldGreen,
                child: Icon(Icons.park_outlined),
              ),
            },
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                '${r.tag} · ${r.species?.scientificName ?? l10n.speciesNotSet}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (facts.isNotEmpty)
                Text(
                  facts,
                  style: const TextStyle(
                    fontSize: 12,
                    color: PulseColors.inkMuted,
                  ),
                ),
              Text(
                status,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: statusColor(view.status),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
