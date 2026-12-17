import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_card.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/home/home_summary.dart';
import 'package:material_ui/material_ui.dart';

/// Project name and today's counts against the daily target.
class ProjectCard extends ConsumerWidget {
  const ProjectCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final summary = ref.watch(todaySummaryProvider);
    final project = ref.watch(sessionProvider.select((s) => s?.projectName));
    final progress = summary.target == 0
        ? 0.0
        : (summary.total / summary.target).clamp(0.0, 1.0);
    return PulseCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                l10n.project,
                style: const TextStyle(
                  fontSize: 12,
                  color: PulseColors.inkMuted,
                ),
              ),
              Text(
                project == null || project.isEmpty ? l10n.dash : project,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              _Count(value: summary.total, label: l10n.treesToday),
              _Count(
                value: summary.ready,
                label: l10n.passedQc,
                color: PulseColors.pulseGreen,
              ),
              _Count(
                value: summary.needFix,
                label: l10n.needFix,
                color: PulseColors.warning,
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              color: PulseColors.pulseGreen,
              backgroundColor: PulseColors.line,
            ),
          ),
          Text(
            l10n.dailyProgress(summary.total, summary.target),
            style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.value, required this.label, this.color});
  final int value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
