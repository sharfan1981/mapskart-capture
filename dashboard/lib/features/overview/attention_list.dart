import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The few trees that need a look, newest first. Tapping one opens it.
class AttentionList extends StatelessWidget {
  const AttentionList({
    required this.rows,
    required this.emptyText,
    required this.onOpen,
    super.key,
  });

  final List<TreeRow> rows;
  final String emptyText;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: PulseSpace.s6),
        child: Center(
          child: Text(
            emptyText,
            style: const TextStyle(color: PulseColors.inkMuted),
          ),
        ),
      );
    }
    return Column(
      children: [for (final r in rows) _Row(row: r, onOpen: onOpen)],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row, required this.onOpen});

  final TreeRow row;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = row.status;
    final species = row.speciesScientific ?? row.speciesLocal;
    final detail = [?row.collectorName, ?row.zoneName].join(' · ');
    return InkWell(
      key: Key('attention-${row.id}'),
      onTap: () => onOpen(row.id),
      child: Container(
        constraints: const BoxConstraints(minHeight: kMinTouchTarget),
        padding: const EdgeInsets.symmetric(vertical: PulseSpace.s3),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: PulseColors.line)),
        ),
        child: Row(
          spacing: PulseSpace.s3,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: row.tag,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (species != null) TextSpan(text: ' · $species'),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14),
                  ),
                  if (detail.isNotEmpty)
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: PulseColors.inkMuted,
                      ),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: status.color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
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
          ],
        ),
      ),
    );
  }
}
