import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/review/review_api.dart';
import 'package:mapskart_dashboard/features/review/review_format.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// "Your decision": pick Approve or "Send back to `first name`" (with a
/// note), then confirm. After the decision it shows the done text and
/// "Next in queue". Only shown to an Admin or Super Admin of the tree's
/// project.
class DecisionPanel extends StatelessWidget {
  const DecisionPanel({
    required this.collectorFirstName,
    required this.choice,
    required this.onChoose,
    required this.noteController,
    required this.onConfirm,
    this.noteError,
    this.error,
    this.busy = false,
    this.done,
    this.onNext,
    super.key,
  });

  final String? collectorFirstName;
  final ReviewDecision? choice;
  final ValueChanged<ReviewDecision> onChoose;
  final TextEditingController noteController;
  final VoidCallback onConfirm;

  /// Under the note field, e.g. "Write what the collector should fix."
  final String? noteError;

  /// What went wrong with the last attempt, in words.
  final String? error;
  final bool busy;

  /// The decision made on this page, once it is saved.
  final ReviewDecision? done;

  /// Opens the next tree in the queue; null when nothing else waits.
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = collectorFirstName;
    return ReviewCard(
      key: const Key('decisionPanel'),
      title: l10n.decisionTitle,
      child: done == null
          ? _choosing(context, l10n, name)
          : _done(l10n, name, done!),
    );
  }

  Widget _choosing(BuildContext context, AppLocalizations l10n, String? name) {
    Widget option(ReviewDecision d, String key, String label) {
      final on = choice == d;
      final style = OutlinedButton.styleFrom(
        minimumSize: const Size(0, kMinTouchTarget),
        backgroundColor: on ? PulseColors.surfaceSelected : null,
        foregroundColor: on
            ? (d == ReviewDecision.approve
                  ? PulseColors.pulseGreen
                  : PulseColors.warning)
            : PulseColors.ink,
        side: BorderSide(
          color: on
              ? (d == ReviewDecision.approve
                    ? PulseColors.pulseGreen
                    : PulseColors.warning)
              : PulseColors.line,
        ),
      );
      return Semantics(
        selected: on,
        child: OutlinedButton(
          key: Key(key),
          style: style,
          onPressed: busy ? null : () => onChoose(d),
          child: Text(label, overflow: TextOverflow.ellipsis),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PulseSpace.s3,
      children: [
        Row(
          spacing: PulseSpace.s3,
          children: [
            Expanded(
              child: option(
                ReviewDecision.approve,
                'chooseApprove',
                l10n.decisionApprove,
              ),
            ),
            Expanded(
              child: option(
                ReviewDecision.sendBack,
                'chooseSendBack',
                name == null
                    ? l10n.decisionSendBackCollector
                    : l10n.decisionSendBackTo(name),
              ),
            ),
          ],
        ),
        if (choice == ReviewDecision.sendBack) ...[
          TextField(
            key: const Key('decisionNote'),
            controller: noteController,
            minLines: 3,
            maxLines: 6,
            enabled: !busy,
            decoration: InputDecoration(
              labelText: l10n.decisionNoteLabel,
              alignLabelWithHint: true,
              errorText: noteError,
            ),
          ),
          Text(
            name == null
                ? l10n.decisionNoteHelp
                : l10n.decisionNoteHelpNamed(name),
            style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
          ),
        ],
        if (error case final e?)
          Text(
            e,
            key: const Key('decisionError'),
            style: const TextStyle(fontSize: 13, color: PulseColors.danger),
          ),
        if (choice case final c?)
          FilledButton(
            key: const Key('confirmDecision'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, kMinTouchTarget),
            ),
            onPressed: busy ? null : onConfirm,
            child: busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    c == ReviewDecision.approve
                        ? l10n.decisionConfirmApprove
                        : l10n.decisionConfirmSendBack,
                  ),
          ),
      ],
    );
  }

  Widget _done(AppLocalizations l10n, String? name, ReviewDecision d) {
    final text = switch (d) {
      ReviewDecision.approve => l10n.decisionDoneApproved,
      ReviewDecision.sendBack when name != null => l10n.decisionDoneSentBackTo(
        name,
      ),
      ReviewDecision.sendBack => l10n.decisionDoneSentBack,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PulseSpace.s3,
      children: [
        Row(
          spacing: PulseSpace.s2,
          children: [
            Icon(
              d == ReviewDecision.approve ? Icons.check_circle : Icons.undo,
              color: d == ReviewDecision.approve
                  ? PulseColors.pulseGreen
                  : PulseColors.warning,
            ),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        if (onNext != null)
          FilledButton(
            key: const Key('nextInQueue'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, kMinTouchTarget),
            ),
            onPressed: onNext,
            child: Text(l10n.decisionNext),
          )
        else
          Text(
            l10n.decisionQueueEmpty,
            style: const TextStyle(color: PulseColors.inkMuted),
          ),
      ],
    );
  }
}
