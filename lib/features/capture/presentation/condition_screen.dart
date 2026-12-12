import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_card.dart';
import 'package:mapskart_capture/core/widgets/segmented_picker.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/capture_scaffold.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/defect_grid.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/lean_fields.dart';
import 'package:mapskart_capture/features/trees/domain/measurements.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:material_ui/material_ui.dart';

/// Step 4: overall health, defects and the derived risk rating.
class ConditionScreen extends ConsumerWidget {
  const ConditionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final record = ref.watch(captureProvider);
    if (record == null) return const SizedBox.shrink();
    final notifier = ref.read(captureProvider.notifier);
    return CaptureScaffold(
      step: 4,
      stepName: l10n.stepCondition,
      backRoute: Routes.captureSpecies,
      nextLabel: l10n.nextReview,
      nextRoute: Routes.captureReview,
      children: [
        PulseCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              _Title(l10n.overallHealth),
              SegmentedPicker<Health>(
                options: Health.values,
                selected: record.health,
                labelOf: l10n.healthLabel,
                semanticLabel: l10n.overallHealth,
                height: 40,
                onSelected: (h) => notifier.edit((r) => r.copyWith(health: h)),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text.rich(
              TextSpan(
                text: l10n.defectsSeen,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
                children: [
                  TextSpan(
                    text: ' ${l10n.tapAllThatApply}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: PulseColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            DefectGrid(
              selected: record.defects,
              onToggle: (d) => notifier.edit(
                (r) => r.copyWith(
                  defects: r.defects.contains(d)
                      ? ({...r.defects}..remove(d))
                      : {...r.defects, d},
                ),
              ),
            ),
          ],
        ),
        if (record.defects.contains(Defect.lean)) const LeanFields(),
        _RiskCard(
          risk: record.risk,
          wires: record.defects.contains(Defect.touchesWires),
          suggestSensor: suggestsTiltSensor(record.health, record.defects),
        ),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
  );
}

class _RiskCard extends StatelessWidget {
  const _RiskCard({
    required this.risk,
    required this.wires,
    required this.suggestSensor,
  });

  final RiskLevel risk;
  final bool wires;
  final bool suggestSensor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = riskColor(risk);
    final note = switch (risk) {
      RiskLevel.low => wires ? l10n.riskNoteLowWires : l10n.riskNoteLow,
      RiskLevel.moderate => l10n.riskNoteModerate,
      RiskLevel.high => l10n.riskNoteHigh,
    };
    return PulseCard(
      borderColor: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            children: [
              Expanded(child: _Title(l10n.riskRating)),
              Text(
                l10n.riskLabel(risk),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          Text(
            note,
            style: const TextStyle(fontSize: 13, color: PulseColors.inkMuted),
          ),
          if (suggestSensor)
            Row(
              spacing: 8,
              children: [
                const Icon(
                  Icons.sensors,
                  size: 18,
                  color: PulseColors.pulseGreen,
                ),
                Expanded(
                  child: Text(
                    l10n.suggestTiltSensor,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: PulseColors.pulseGreen,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
