import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Back button, title, "Step n of 5" and the five-segment progress bar.
class StepHeader extends StatelessWidget {
  const StepHeader({
    required this.title,
    required this.step,
    required this.stepName,
    required this.onBack,
    super.key,
    this.onHome,
  });

  static const stepCount = 5;

  final String title;
  final int step;
  final String stepName;
  final VoidCallback onBack;

  /// Shows a Home button at the end of the title row when set.
  final VoidCallback? onHome;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          spacing: 8,
          children: [
            IconButton(
              onPressed: onBack,
              tooltip: l10n.back,
              icon: const Icon(Icons.chevron_left, size: 28),
              constraints: const BoxConstraints.tightFor(
                width: kMinTouchTarget,
                height: kMinTouchTarget,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 24 / 18,
                      ),
                    ),
                  ),
                  Text(
                    l10n.stepOf(step, stepName),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: PulseColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (onHome case final goHome?)
              IconButton(
                onPressed: goHome,
                tooltip: l10n.home,
                icon: const Icon(Icons.home_outlined),
                constraints: const BoxConstraints.tightFor(
                  width: kMinTouchTarget,
                  height: kMinTouchTarget,
                ),
              ),
          ],
        ),
        ExcludeSemantics(child: _ProgressBar(step: step)),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 6,
      children: [
        for (var i = 1; i <= StepHeader.stepCount; i++)
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i <= step ? PulseColors.pulseGreen : PulseColors.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
      ],
    );
  }
}
