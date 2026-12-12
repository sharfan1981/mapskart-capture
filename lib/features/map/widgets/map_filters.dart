import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/map/map_screen.dart';
import 'package:material_ui/material_ui.dart';

class MapFilters extends StatelessWidget {
  const MapFilters({
    required this.selected,
    required this.counts,
    required this.onSelected,
    super.key,
  });

  final MapFilter selected;
  final Map<MapFilter, int> counts;
  final ValueChanged<MapFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String label(MapFilter f) => switch (f) {
      MapFilter.all => l10n.filterAll(counts[f] ?? 0),
      MapFilter.ready => l10n.filterReady(counts[f] ?? 0),
      MapFilter.fix => l10n.filterFix(counts[f] ?? 0),
    };
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final f in MapFilter.values)
          ChoiceChip(
            label: Text(label(f)),
            selected: f == selected,
            onSelected: (_) => onSelected(f),
            showCheckmark: false,
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: f == selected ? PulseColors.onGreen : PulseColors.ink,
            ),
            selectedColor: PulseColors.pulseGreen,
            backgroundColor: PulseColors.surfaceRaised,
            side: const BorderSide(color: PulseColors.line),
            shape: const StadiumBorder(),
          ),
      ],
    );
  }
}
