import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One headline number: its label, value and a note under it.
class Kpi {
  const Kpi({
    required this.id,
    required this.label,
    required this.value,
    required this.note,
    this.color = PulseColors.ink,
  });

  /// Names the card's key, `kpi-<id>`.
  final String id;
  final String label;
  final String value;
  final String note;

  /// The value's colour.
  final Color color;
}

/// The row of four headline numbers.
class KpiRow extends StatelessWidget {
  const KpiRow({required this.kpis, super.key});

  final List<Kpi> kpis;

  @override
  Widget build(BuildContext context) {
    // Equal-height cards inside a scroll view: size to the tallest.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PulseSpace.s4,
        children: [for (final k in kpis) Expanded(child: _KpiCard(kpi: k))],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.kpi});

  final Kpi kpi;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('kpi-${kpi.id}'),
      padding: const EdgeInsets.all(PulseSpace.s5),
      decoration: BoxDecoration(
        color: PulseColors.surfaceRaised,
        border: Border.all(color: PulseColors.line),
        borderRadius: BorderRadius.circular(PulseRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            kpi.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: PulseColors.inkMuted,
            ),
          ),
          Text(
            kpi.value,
            maxLines: 1,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: kpi.color,
            ),
          ),
          Text(
            kpi.note,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
          ),
        ],
      ),
    );
  }
}
