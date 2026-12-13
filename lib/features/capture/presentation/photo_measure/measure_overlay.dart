import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/capture/presentation/photo_measure/photo_measure_draft.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';
import 'package:material_ui/material_ui.dart';

/// Where the photo sits on screen: its fitted rect before zoom, and the
/// zoom/pan transform. Converts between screen and normalised image points.
class MeasureFrame {
  MeasureFrame({required this.imageRect, required this.transform});

  final Rect imageRect;
  final Matrix4 transform;
  late final Matrix4 _inverse =
      Matrix4.tryInvert(transform) ?? Matrix4.identity();

  Offset toScreen(ImagePoint p) => MatrixUtils.transformPoint(
    transform,
    imageRect.topLeft + Offset(p.x * imageRect.width, p.y * imageRect.height),
  );

  ImagePoint fromScreen(Offset screen) {
    final local =
        MatrixUtils.transformPoint(_inverse, screen) - imageRect.topLeft;
    return ImagePoint(local.dx / imageRect.width, local.dy / imageRect.height);
  }

  Rect get screenImageRect => MatrixUtils.transformRect(transform, imageRect);
}

/// Where a handle's knob is drawn. Line knobs sit near the photo edge, out
/// of the way of the tree; only their measured coordinate matters.
ImagePoint knobPoint(PhotoMeasureDraft d, MeasureHandle h) {
  final p = d.position(h);
  return switch (h) {
    MeasureHandle.refA || MeasureHandle.refB => p,
    MeasureHandle.lineA || MeasureHandle.lineB =>
      d.target.axis == MeasureAxis.vertical
          ? ImagePoint(0.88, p.y)
          : ImagePoint(p.x, 0.88),
  };
}

/// Text the painter draws, already localised.
class OverlayLabels {
  const OverlayLabels({
    required this.reference,
    required this.lineLow,
    required this.lineHigh,
    required this.value,
    this.guide,
  });

  /// Reference length, e.g. "1.0 m".
  final String reference;

  /// Label of the line nearer the top / left of the photo.
  final String lineLow;

  /// Label of the line nearer the bottom / right.
  final String lineHigh;

  /// Live value, e.g. "12.4 m".
  final String value;

  /// Breast-height guide label, DBH only.
  final String? guide;
}

/// Draws the reference, the measurement lines, the value and the DBH guide.
class MeasureOverlayPainter extends CustomPainter {
  MeasureOverlayPainter({
    required this.draft,
    required this.frame,
    required this.labels,
    this.guideY,
  });

  final PhotoMeasureDraft draft;
  final MeasureFrame frame;
  final OverlayLabels labels;
  final double? guideY;

  static const Color _refColor = PulseColors.warning;
  static const Color _lineColor = PulseColors.pulseGreen;

  @override
  void paint(Canvas canvas, Size size) {
    final measuring = draft.step == MeasureStep.measure;
    _paintReference(canvas, faded: measuring);
    if (!measuring) return;
    if (guideY case final y?) _paintGuide(canvas, y);
    _paintLines(canvas);
  }

  void _paintReference(Canvas canvas, {required bool faded}) {
    final a = frame.toScreen(draft.refA);
    final b = frame.toScreen(draft.refB);
    final color = faded ? _refColor.withValues(alpha: 0.5) : _refColor;
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = color
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    _label(canvas, labels.reference, (a + b) / 2 + const Offset(14, 0), color);
  }

  void _paintGuide(Canvas canvas, double y) {
    final rect = frame.screenImageRect;
    final sy = frame.toScreen(ImagePoint(0, y)).dy;
    final paint = Paint()
      ..color = PulseColors.ink.withValues(alpha: 0.85)
      ..strokeWidth = 1.5;
    for (var x = rect.left; x < rect.right; x += 12) {
      canvas.drawLine(
        Offset(x, sy),
        Offset(math.min(x + 6, rect.right), sy),
        paint,
      );
    }
    if (labels.guide case final text?) {
      _label(canvas, text, Offset(rect.left + 8, sy - 22), PulseColors.ink);
    }
  }

  void _paintLines(Canvas canvas) {
    final rect = frame.screenImageRect;
    final vertical = draft.target.axis == MeasureAxis.vertical;
    final paint = Paint()
      ..color = _lineColor
      ..strokeWidth = 2.5;
    final a = frame.toScreen(draft.lineA);
    final b = frame.toScreen(draft.lineB);
    final (low, high) = vertical
        ? (a.dy <= b.dy ? (a, b) : (b, a))
        : (a.dx <= b.dx ? (a, b) : (b, a));
    for (final p in [low, high]) {
      if (vertical) {
        canvas.drawLine(
          Offset(rect.left, p.dy),
          Offset(rect.right, p.dy),
          paint,
        );
      } else {
        canvas.drawLine(
          Offset(p.dx, rect.top),
          Offset(p.dx, rect.bottom),
          paint,
        );
      }
    }
    if (vertical) {
      _label(
        canvas,
        labels.lineLow,
        Offset(rect.left + 8, low.dy - 22),
        _lineColor,
      );
      _label(
        canvas,
        labels.lineHigh,
        Offset(rect.left + 8, high.dy - 22),
        _lineColor,
      );
      final x = rect.left + rect.width * 0.7;
      canvas.drawLine(Offset(x, low.dy), Offset(x, high.dy), paint);
      _pill(canvas, labels.value, Offset(x, (low.dy + high.dy) / 2));
    } else {
      _label(
        canvas,
        labels.lineLow,
        Offset(low.dx + 6, rect.top + 8),
        _lineColor,
      );
      _label(
        canvas,
        labels.lineHigh,
        Offset(high.dx + 6, rect.top + 8),
        _lineColor,
      );
      final y = rect.top + rect.height * 0.7;
      canvas.drawLine(Offset(low.dx, y), Offset(high.dx, y), paint);
      _pill(canvas, labels.value, Offset((low.dx + high.dx) / 2, y));
    }
  }

  void _label(Canvas canvas, String text, Offset at, Color color) {
    final tp = _text(text, color, 13);
    final bg = Rect.fromLTWH(at.dx - 4, at.dy - 2, tp.width + 8, tp.height + 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bg, const Radius.circular(4)),
      Paint()..color = PulseColors.surface.withValues(alpha: 0.7),
    );
    tp.paint(canvas, at);
  }

  void _pill(Canvas canvas, String text, Offset center) {
    final tp = _text(text, PulseColors.onGreen, 15);
    final rect = Rect.fromCenter(
      center: center,
      width: tp.width + 16,
      height: tp.height + 8,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      Paint()..color = _lineColor,
    );
    tp.paint(canvas, rect.topLeft + const Offset(8, 4));
  }

  TextPainter _text(String text, Color color, double size) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w700,
        fontFamily: 'Montserrat',
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  bool shouldRepaint(MeasureOverlayPainter old) =>
      old.draft != draft ||
      old.frame.transform != frame.transform ||
      old.frame.imageRect != frame.imageRect ||
      old.guideY != guideY ||
      old.labels.value != labels.value ||
      old.labels.reference != labels.reference;
}

/// A draggable handle: a 48 px touch target around a visible knob.
class MeasureKnob extends StatelessWidget {
  const MeasureKnob({
    required this.handle,
    required this.color,
    required this.semanticLabel,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    super.key,
  });

  static const size = 48.0;

  final MeasureHandle handle;
  final Color color;
  final String semanticLabel;
  final GestureDragStartCallback onDragStart;
  final GestureDragUpdateCallback onDragUpdate;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: GestureDetector(
        key: Key('handle-${handle.name}'),
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: onDragStart,
        onPanUpdate: onDragUpdate,
        onPanEnd: (_) => onDragEnd(),
        onPanCancel: onDragEnd,
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.35),
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 3),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
