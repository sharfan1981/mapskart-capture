import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/home/home_summary.dart';
import 'package:mapskart_capture/features/map/map_projection.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:material_ui/material_ui.dart';

/// Offline plot map: a grid with one pin per tree, fitted to the trees.
class TreePinMap extends StatelessWidget {
  const TreePinMap({
    required this.views,
    required this.selectedId,
    required this.onSelect,
    super.key,
  });

  final List<TreeView> views;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  static const _inset = 32.0;

  @override
  Widget build(BuildContext context) {
    final points = projectToUnit([for (final v in views) v.record.gps!]);
    final l10n = context.l10n;
    return ColoredBox(
      color: PulseColors.surfaceRaised,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth - _inset * 2;
          final h = box.maxHeight - _inset * 2;
          final side = w < h ? w : h;
          final dx = _inset + (w - side) / 2;
          final dy = _inset + (h - side) / 2;
          return Stack(
            children: [
              const Positioned.fill(
                child: CustomPaint(painter: _GridPainter()),
              ),
              for (final (i, v) in views.indexed)
                _Pin(
                  key: ValueKey(v.record.id),
                  left: dx + points[i].$1 * side,
                  top: dy + points[i].$2 * side,
                  color: statusColor(v.status),
                  selected: v.record.id == selectedId,
                  label: l10n.treePinLabel(
                    v.record.tag,
                    l10n.statusLabel(v.status),
                  ),
                  onTap: () => onSelect(v.record.id),
                ),
              PositionedDirectional(
                start: 12,
                bottom: 12,
                child: _Legend(l10n: l10n),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({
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
    final dot = selected ? 24.0 : 16.0;
    return Positioned(
      left: left - hit / 2,
      top: top - hit / 2,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox.square(
            dimension: hit,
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
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.l10n});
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

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = PulseColors.line.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    const step = 40.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => false;
}
