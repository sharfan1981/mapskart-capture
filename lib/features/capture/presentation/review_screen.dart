import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/widgets/pulse_buttons.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/capture_scaffold.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/qc_list.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/review_photos.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/review_summary.dart';
import 'package:mapskart_capture/features/reviews/review_store.dart';
import 'package:mapskart_capture/features/sync/sync_ledger.dart';
import 'package:mapskart_capture/features/sync/sync_service.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Step to fix each kind of failed check.
String routeForCheck(QcCheck check) => switch (check) {
  PhotosCheck() || GpsCheck() => Routes.capturePhoto,
  MeasureCheck() || ProportionCheck() => Routes.captureMeasure,
  SpeciesCheck() => Routes.captureSpecies,
  ConditionCheck() => Routes.captureCondition,
};

/// Step 5: on-site QC and save.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  bool _saving = false;

  Future<void> _save({required bool asDraft}) async {
    final notifier = ref.read(captureProvider.notifier);
    final tag = ref.read(captureProvider)?.tag ?? '';
    setState(() => _saving = true);
    final outcome = await notifier.save(asDraft: asDraft);
    if (!mounted) return;
    setState(() => _saving = false);
    final l10n = context.l10n;
    switch (outcome) {
      case SaveOutcome.blocked:
        showMessage(context, l10n.saveBlocked);
      case SaveOutcome.failed:
        showMessage(context, l10n.saveFailed);
      case SaveOutcome.saved when asDraft:
        showMessage(context, l10n.draftSaved);
        notifier.close();
        context.go(Routes.home);
      case SaveOutcome.saved:
        showMessage(context, l10n.treeSaved(tag));
        notifier.startNew();
        context.go(Routes.capturePhoto);
    }
  }

  /// Whether [r] may be deleted: the server has never received it.
  bool _deletable(TreeRecord r) => !serverHasTree(
    r,
    ref.read(syncLedgerProvider),
    ref.read(reviewStoreProvider),
  );

  Future<void> _delete() async {
    final record = ref.read(captureProvider);
    if (record == null) return;
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteTreeTitle(record.tag)),
        content: Text(l10n.deleteTreeBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: PulseColors.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.deleteTreeConfirm),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    final DeleteOutcome outcome;
    try {
      outcome = await ref.read(captureProvider.notifier).delete();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    switch (outcome) {
      // A sync started, or accepted the tree, while the dialog was open:
      // the button now reads "Syncing…" or is gone.
      case DeleteOutcome.refused:
        return;
      case DeleteOutcome.failed:
        showMessage(context, l10n.deleteTreeFailed);
      case DeleteOutcome.deleted:
        showMessage(context, l10n.treeDeleted);
        context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final checks = ref.watch(captureChecksProvider);
    final record = ref.watch(captureProvider);
    // Rebuild when a sync accepts the tree or a review arrives.
    ref
      ..watch(syncLedgerRevisionProvider)
      ..watch(reviewsProvider);
    final syncing = ref.watch(syncStatusProvider) is Running;
    final deletable = record != null && _deletable(record);
    final firstFailure = checks.failures.firstOrNull;
    return CaptureScaffold(
      step: 5,
      stepName: l10n.stepReview,
      backRoute: Routes.captureCondition,
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          if (firstFailure != null)
            _FixBar(
              message: l10n.qcMessage(firstFailure),
              onFix: () => context.go(routeForCheck(firstFailure)),
            ),
          SecondaryButton(
            label: l10n.saveDraft,
            onPressed: _saving ? null : () => _save(asDraft: true),
          ),
          if (deletable)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: PulseColors.danger),
              onPressed: _saving || syncing ? null : _delete,
              child: Text(syncing ? l10n.syncRunning : l10n.deleteTree),
            ),
          PrimaryButton(
            label: l10n.saveAndNext,
            busy: _saving,
            onPressed: () => _save(asDraft: false),
          ),
        ],
      ),
      children: [
        const ReviewSummary(),
        ReviewPhotos(photos: record?.photos ?? const {}),
        Text(
          l10n.onSiteChecks,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        QcList(checks: checks),
      ],
    );
  }
}

class _FixBar extends StatelessWidget {
  const _FixBar({required this.message, required this.onFix});
  final String message;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 4, 4),
      decoration: BoxDecoration(
        color: PulseColors.surfaceRaised,
        border: Border.all(color: PulseColors.danger),
        borderRadius: BorderRadius.circular(PulseRadius.md),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(onPressed: onFix, child: Text(context.l10n.fix)),
        ],
      ),
    );
  }
}
