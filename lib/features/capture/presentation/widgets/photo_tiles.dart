import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:material_ui/material_ui.dart';

/// Four tiles: done, needed or optional. Tap one to (re)take it.
class PhotoTiles extends StatelessWidget {
  const PhotoTiles({
    required this.photos,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final Map<PhotoKind, String> photos;
  final PhotoKind selected;
  final ValueChanged<PhotoKind> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        for (final kind in PhotoKind.values)
          Expanded(
            child: _Tile(
              kind: kind,
              done: photos.containsKey(kind),
              selected: kind == selected,
              onTap: () => onSelect(kind),
            ),
          ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.kind,
    required this.done,
    required this.selected,
    required this.onTap,
  });

  final PhotoKind kind;
  final bool done;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = done
        ? PulseColors.pulseGreen
        : kind.isRequired
        ? PulseColors.warning
        : PulseColors.line;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? PulseColors.surfaceSelected
            : PulseColors.surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PulseRadius.md),
          side: BorderSide(color: color, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(PulseRadius.md),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Column(
              spacing: 4,
              children: [
                if (done)
                  const Icon(
                    Icons.check,
                    size: 18,
                    color: PulseColors.pulseGreen,
                  )
                else
                  Text(
                    kind.isRequired ? l10n.photoNeed : l10n.photoOptional,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: kind.isRequired
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: kind.isRequired
                          ? PulseColors.warning
                          : PulseColors.inkMuted,
                    ),
                  ),
                Text(
                  l10n.photoKind(kind),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
