import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:material_ui/material_ui.dart';

/// Two-column grid of defect toggles.
class DefectGrid extends StatelessWidget {
  const DefectGrid({required this.selected, required this.onToggle, super.key});

  final Set<Defect> selected;
  final ValueChanged<Defect> onToggle;

  @override
  Widget build(BuildContext context) {
    const defects = Defect.values;
    return Column(
      spacing: 8,
      children: [
        for (var i = 0; i < defects.length; i += 2)
          Row(
            spacing: 8,
            children: [
              for (final d in defects.skip(i).take(2))
                Expanded(
                  child: _DefectToggle(
                    defect: d,
                    on: selected.contains(d),
                    onTap: () => onToggle(d),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _DefectToggle extends StatelessWidget {
  const _DefectToggle({
    required this.defect,
    required this.on,
    required this.onTap,
  });

  final Defect defect;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: on,
      button: true,
      child: Material(
        color: on ? PulseColors.surfaceSelected : PulseColors.surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PulseRadius.md),
          side: BorderSide(
            color: on ? PulseColors.pulseGreen : PulseColors.line,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(PulseRadius.md),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                spacing: 10,
                children: [
                  Icon(
                    on ? Icons.check_box : Icons.check_box_outline_blank,
                    size: 20,
                    color: on ? PulseColors.pulseGreen : PulseColors.inkMuted,
                  ),
                  Expanded(
                    child: Text(
                      context.l10n.defectLabel(defect),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
