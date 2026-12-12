import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/trees/domain/qc.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:material_ui/material_ui.dart';

/// The on-site checks, each with a pass / warn / fail mark.
class QcList extends ConsumerWidget {
  const QcList({required this.checks, super.key});
  final List<QcCheck> checks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final check in checks) ...[
          _CheckRow(check: check, message: l10n.qcMessage(check)),
          if (check is ProportionCheck)
            CheckboxListTile(
              value: check.confirmed,
              onChanged: (v) => ref
                  .read(captureProvider.notifier)
                  .edit((r) => r.copyWith(dimensionsConfirmed: v ?? false)),
              title: Text(
                l10n.confirmDims,
                style: const TextStyle(fontSize: 13),
              ),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsetsDirectional.only(start: 20),
              dense: true,
            ),
        ],
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.check, required this.message});
  final QcCheck check;
  final String message;

  @override
  Widget build(BuildContext context) {
    final color = severityColor(check.severity);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Icon(
          switch (check.severity) {
            QcSeverity.pass => Icons.check_circle,
            QcSeverity.warn => Icons.error_outline,
            QcSeverity.fail => Icons.cancel_outlined,
          },
          size: 20,
          color: color,
        ),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              fontSize: 14,
              color: check.severity == QcSeverity.pass ? null : color,
            ),
          ),
        ),
      ],
    );
  }
}
