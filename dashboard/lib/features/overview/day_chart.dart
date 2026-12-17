import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/overview/overview_api.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Trees captured per day: one bar per day, oldest first. The last bar is
/// today, in pulse green; the others are field green.
class DayChart extends StatelessWidget {
  const DayChart({required this.days, super.key});

  final List<DayCount> days;

  static const barAreaHeight = 170.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final peak = days.fold(0, (m, d) => math.max(m, d.n));
    return SizedBox(
      key: const Key('dayChart'),
      height: barAreaHeight + 24,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 6,
        children: [
          for (final (i, d) in days.indexed)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 6,
                children: [
                  Tooltip(
                    message: l10n.chartBarLabel(_dayLabel(d.day), d.n),
                    child: Container(
                      key: Key('bar-$i'),
                      height: peak == 0
                          ? 0
                          : math.max(2, d.n / peak * barAreaHeight),
                      decoration: BoxDecoration(
                        color: i == days.length - 1
                            ? PulseColors.pulseGreen
                            : PulseColors.fieldGreen,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 18,
                    child: Text(
                      '${DateTime.parse(d.day).day}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: i == days.length - 1
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: i == days.length - 1
                            ? PulseColors.pulseGreen
                            : PulseColors.inkMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _dayLabel(String day) =>
      DateFormat.MMMd().format(DateTime.parse(day));
}
