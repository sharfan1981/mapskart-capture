import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:material_ui/material_ui.dart';

/// One record an Admin sent back, with that review.
typedef ToFixItem = ({TreeRecord record, ReviewUpdate review});

/// Home's "To fix" list: each record sent back, with the reviewer's note
/// and when it was sent back. Tapping one calls [onOpen] with its id.
class ToFixSection extends StatelessWidget {
  const ToFixSection({required this.items, required this.onOpen, super.key});
  final List<ToFixItem> items;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ConstrainedBox(
      // Leaves room for Recent trees when many records are sent back.
      constraints: const BoxConstraints(maxHeight: 220),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.toFixTitle,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: PulseColors.danger,
              ),
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) => _ToFixTile(
                item: items[i],
                onTap: () => onOpen(items[i].record.id),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToFixTile extends StatelessWidget {
  const _ToFixTile({required this.item, required this.onTap});
  final ToFixItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final note = item.review.note?.trim() ?? '';
    return Material(
      color: PulseColors.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PulseRadius.md),
        side: const BorderSide(color: PulseColors.danger),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(PulseRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      item.record.tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    l10n.sentBackAt(formatDayTime(item.review.at)),
                    style: const TextStyle(
                      fontSize: 12,
                      color: PulseColors.inkMuted,
                    ),
                  ),
                ],
              ),
              Text(
                note.isEmpty ? l10n.sentBackNoNote : note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: PulseColors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks before editing an approved record: saving changes sends it back to
/// review. True for "Edit anyway"; false for Cancel or dismiss.
Future<bool> confirmEditApproved(BuildContext context) async {
  final l10n = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.editApprovedTitle),
      content: Text(l10n.editApprovedBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.editAnyway),
        ),
      ],
    ),
  );
  return ok ?? false;
}
