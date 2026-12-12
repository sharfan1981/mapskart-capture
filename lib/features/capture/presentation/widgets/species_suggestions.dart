import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_card.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/photo_viewer.dart';
import 'package:mapskart_capture/features/capture/services/species_identifier.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';
import 'package:material_ui/material_ui.dart';

/// Pl@ntNet's top matches with confidence bars; tap the right one.
class SpeciesSuggestions extends StatelessWidget {
  const SpeciesSuggestions({
    required this.suggestions,
    required this.leafPhotoKey,
    required this.selected,
    required this.onPick,
    super.key,
  });

  final List<SpeciesSuggestion> suggestions;
  final String? leafPhotoKey;
  final String? selected;
  final ValueChanged<SpeciesChoice> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PulseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            spacing: 12,
            children: [
              if (leafPhotoKey case final key?)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox.square(
                    dimension: 48,
                    child: StoredPhoto(photoKey: key, semanticLabel: ''),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.plantNetSuggestions,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      l10n.plantNetHint,
                      style: const TextStyle(
                        fontSize: 12,
                        color: PulseColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (suggestions.isEmpty)
            Text(
              l10n.identifyNoMatch,
              style: const TextStyle(fontSize: 13, color: PulseColors.warning),
            ),
          for (final s in suggestions)
            _SuggestionRow(
              suggestion: s,
              selected: s.scientificName == selected,
              onTap: () => onPick(
                SpeciesChoice(
                  scientificName: s.scientificName,
                  localName: s.localName,
                  score: s.score,
                  source: SpeciesSource.plantNet,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.suggestion,
    required this.selected,
    required this.onTap,
  });

  final SpeciesSuggestion suggestion;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = (suggestion.score * 100).round();
    final color = pct >= 70
        ? PulseColors.pulseGreen
        : pct >= 30
        ? PulseColors.warning
        : PulseColors.inkMuted;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? PulseColors.surfaceSelected : PulseColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PulseRadius.md),
          side: BorderSide(
            color: selected ? PulseColors.pulseGreen : PulseColors.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(PulseRadius.md),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Row(
                  children: [
                    Expanded(child: _Names(suggestion: suggestion)),
                    Text(
                      context.l10n.percent(formatWhole(pct.toDouble())),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ],
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: suggestion.score.clamp(0, 1),
                    minHeight: 4,
                    color: color,
                    backgroundColor: PulseColors.line,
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

class _Names extends StatelessWidget {
  const _Names({required this.suggestion});
  final SpeciesSuggestion suggestion;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          suggestion.scientificName,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            fontStyle: FontStyle.italic,
          ),
        ),
        if (suggestion.localName case final local?)
          Text(
            local,
            style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
          ),
      ],
    );
  }
}
