import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A raised panel with a [title], an optional [action] on the right and
/// the [child] below.
class OverviewCard extends StatelessWidget {
  const OverviewCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(PulseSpace.s5),
      decoration: BoxDecoration(
        color: PulseColors.surfaceRaised,
        border: Border.all(color: PulseColors.line),
        borderRadius: BorderRadius.circular(PulseRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PulseSpace.s4,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle case final s?)
                      Text(
                        s,
                        style: const TextStyle(
                          fontSize: 12,
                          color: PulseColors.inkMuted,
                        ),
                      ),
                  ],
                ),
              ),
              ?action,
            ],
          ),
          child,
        ],
      ),
    );
  }
}
