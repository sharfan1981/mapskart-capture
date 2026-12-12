import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Raised panel on the night surface.
class PulseCard extends StatelessWidget {
  const PulseCard({
    required this.child,
    super.key,
    this.borderColor = PulseColors.line,
    this.padding = const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
    this.radius = PulseRadius.lg,
    this.color = PulseColors.surfaceRaised,
  });

  final Widget child;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// A card section with a title and a large trailing value.
class MeasureSection extends StatelessWidget {
  const MeasureSection({
    required this.title,
    required this.value,
    required this.valueColor,
    required this.children,
    super.key,
  });

  final String title;
  final String value;
  final Color valueColor;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return PulseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ),
              ),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}
