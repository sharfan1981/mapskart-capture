import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A [TreePin] placed at pixel coordinates (offline grid map).
class PositionedPin extends StatelessWidget {
  const PositionedPin({
    required this.left,
    required this.top,
    required this.color,
    required this.selected,
    required this.label,
    required this.onTap,
    super.key,
  });

  final double left;
  final double top;
  final Color color;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const hit = kMinTouchTarget;
    return Positioned(
      left: left - hit / 2,
      top: top - hit / 2,
      child: TreePin(
        color: color,
        selected: selected,
        label: label,
        onTap: onTap,
      ),
    );
  }
}

/// A tappable status-coloured dot, 44 px hit area.
class TreePin extends StatelessWidget {
  const TreePin({
    required this.color,
    required this.selected,
    required this.label,
    required this.onTap,
    super.key,
  });

  final Color color;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dot = selected ? 24.0 : 16.0;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox.square(
          dimension: kMinTouchTarget,
          child: Center(
            child: Container(
              width: dot,
              height: dot,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? PulseColors.ink : PulseColors.surface,
                  width: selected ? 3 : 2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MapLegend extends StatelessWidget {
  const MapLegend({required this.l10n, super.key});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    Widget item(Color c, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PulseColors.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(PulseRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            item(PulseColors.pulseGreen, l10n.legendReady),
            item(PulseColors.warning, l10n.legendFix),
          ],
        ),
      ),
    );
  }
}
