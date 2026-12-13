import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_buttons.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/photo_measure/measure_overlay.dart';
import 'package:mapskart_capture/features/capture/presentation/photo_measure/photo_measure_draft.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/number_field.dart';
import 'package:mapskart_capture/features/settings/data/settings_repository.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/features/trees/domain/measurements.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';
import 'package:material_ui/material_ui.dart';

/// Full-screen tool: mark a reference of known length on [photo], then drag
/// two lines to measure [target]. "Use" writes the result to the open record.
class PhotoMeasureScreen extends ConsumerStatefulWidget {
  const PhotoMeasureScreen({
    required this.target,
    required this.photo,
    super.key,
  });

  final PhotoTarget target;
  final PhotoKind photo;

  @override
  ConsumerState<PhotoMeasureScreen> createState() => _PhotoMeasureScreenState();
}

class _PhotoMeasureScreenState extends ConsumerState<PhotoMeasureScreen> {
  final _zoom = TransformationController();
  final GlobalKey _overlayKey = GlobalKey();
  PhotoMeasureDraft? _draft;
  Uint8List? _sizing;
  bool _unreadable = false;

  MeasureHandle? _dragging;
  Offset _grab = Offset.zero;
  Offset? _finger;

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  /// Reads the photo's pixel size and starts a draft. Uses the same decode
  /// as the photo on screen (ImageDescriptor sizes aren't available on web).
  Future<void> _startDraft(Uint8List bytes, TreeRecord record) async {
    _sizing = bytes;
    final int w;
    final int h;
    try {
      (w, h) = await _imageSize(bytes);
    } on Object {
      if (mounted) setState(() => _unreadable = true);
      return;
    }
    if (!mounted) return;
    final saved =
        record.photoMeasures[widget.target] ??
        switch (widget.target) {
          PhotoTarget.canopyNs => record.photoMeasures[PhotoTarget.canopyEw],
          PhotoTarget.canopyEw => record.photoMeasures[PhotoTarget.canopyNs],
          _ => null,
        };
    setState(
      () => _draft = PhotoMeasureDraft.start(
        target: widget.target,
        photo: widget.photo,
        imageWidth: w,
        imageHeight: h,
        refMeters: ref.read(settingsProvider).referenceLengthMeters,
        saved: saved,
      ),
    );
  }

  static Future<(int, int)> _imageSize(Uint8List bytes) {
    final done = Completer<(int, int)>();
    final stream = MemoryImage(bytes).resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        stream.removeListener(listener);
        if (!done.isCompleted) {
          done.complete((info.image.width, info.image.height));
        }
        info.dispose();
      },
      onError: (error, stack) {
        stream.removeListener(listener);
        if (!done.isCompleted) done.completeError(error, stack);
      },
    );
    stream.addListener(listener);
    return done.future;
  }

  void _setDraft(PhotoMeasureDraft d) => setState(() => _draft = d);

  void _back() {
    final d = _draft;
    if (d != null && d.step == MeasureStep.measure) {
      _setDraft(d.withStep(MeasureStep.scale));
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _next() async {
    final d = _draft;
    final meters = d?.refMeters;
    if (d == null || meters == null || !d.canAdvance) return;
    _setDraft(d.withStep(MeasureStep.measure));
    await ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(referenceLengthMeters: meters));
  }

  void _use(PhotoTarget into) {
    final m = _draft?.toMeasure();
    final v = _draft?.valueMeters;
    if (m == null || v == null) return;
    ref.read(captureProvider.notifier).edit((r) {
      final marks = {...r.photoMeasures, into: m};
      return switch (into) {
        PhotoTarget.height => r.copyWith(
          height: r.height.copyWith(method: HeightMethod.photo),
          photoMeasures: marks,
        ),
        PhotoTarget.dbh => r.copyWith(
          dbhMethod: DbhMethod.photo,
          photoMeasures: marks,
        ),
        PhotoTarget.canopyNs => r.copyWith(
          canopyNorthSouthMeters: v,
          photoMeasures: marks,
        ),
        PhotoTarget.canopyEw => r.copyWith(
          canopyEastWestMeters: v,
          photoMeasures: marks,
        ),
      };
    });
    Navigator.of(context).maybePop();
  }

  String _valueLabel(PhotoMeasureDraft d) {
    final l10n = context.l10n;
    final m = d.valueMeters;
    if (m == null) return '–';
    return d.target == PhotoTarget.dbh
        ? l10n.valueCm(formatOneDecimal(m * 100))
        : l10n.valueM(formatOneDecimal(m));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final record = ref.watch(captureProvider);
    final key = record?.photos[widget.photo];
    final bytes = key == null ? null : ref.watch(photoBytesProvider(key)).value;
    if (record != null && bytes != null && !identical(bytes, _sizing)) {
      unawaited(_startDraft(bytes, record));
    }
    final draft = _draft;
    final measuring = draft?.step == MeasureStep.measure;
    final title = !measuring
        ? l10n.photoScaleTitle
        : switch (widget.target) {
            PhotoTarget.height => l10n.photoMeasureHeight,
            PhotoTarget.dbh => l10n.photoMeasureDbh,
            PhotoTarget.canopyNs ||
            PhotoTarget.canopyEw => l10n.photoMeasureCanopy,
          };
    return Scaffold(
      backgroundColor: PulseColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            _Header(title: title, onBack: _back),
            Expanded(
              child: switch ((bytes, draft)) {
                (final b?, final d?) => _photoArea(b, d),
                (_, _) when key == null || _unreadable => Center(
                  child: Text(
                    l10n.photoNoPhoto,
                    style: const TextStyle(color: PulseColors.inkMuted),
                  ),
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
            if (draft != null)
              Padding(
                padding: const EdgeInsets.all(PulseSpace.s4),
                child: measuring ? _measurePanel(draft) : _scalePanel(draft),
              ),
          ],
        ),
      ),
    );
  }

  Widget _photoArea(Uint8List bytes, PhotoMeasureDraft d) {
    return LayoutBuilder(
      builder: (context, box) {
        final viewport = box.biggest;
        final fitted = applyBoxFit(
          BoxFit.contain,
          Size(d.imageWidth.toDouble(), d.imageHeight.toDouble()),
          viewport,
        ).destination;
        final imageRect = Alignment.center.inscribe(
          fitted,
          Offset.zero & viewport,
        );
        return ClipRect(
          child: Stack(
            children: [
              InteractiveViewer(
                transformationController: _zoom,
                maxScale: 6,
                child: SizedBox.fromSize(
                  size: viewport,
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  ),
                ),
              ),
              Positioned.fill(
                child: ListenableBuilder(
                  listenable: _zoom,
                  builder: (context, _) => _overlay(
                    d,
                    MeasureFrame(imageRect: imageRect, transform: _zoom.value),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _overlay(PhotoMeasureDraft d, MeasureFrame frame) {
    final l10n = context.l10n;
    final measuring = d.step == MeasureStep.measure;
    final vertical = d.target.axis == MeasureAxis.vertical;
    final dbhAt = ref.watch(settingsProvider.select((s) => s.dbhHeightMeters));
    final scale = d.scale;
    final guideY = d.target == PhotoTarget.dbh && scale != null
        ? breastHeightGuideY(scale, dbhAt)
        : null;
    final labels = OverlayLabels(
      reference: l10n.valueM(formatOneDecimal(d.refMeters ?? 0)),
      lineLow: vertical ? l10n.photoLineTop : l10n.photoLineLeft,
      lineHigh: vertical ? l10n.photoLineBase : l10n.photoLineRight,
      value: _valueLabel(d),
      guide: l10n.photoBreastHeight(formatOneDecimal(dbhAt)),
    );
    final handles = measuring
        ? const [MeasureHandle.lineA, MeasureHandle.lineB]
        : const [MeasureHandle.refA, MeasureHandle.refB];
    return Stack(
      key: _overlayKey,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: MeasureOverlayPainter(
                draft: d,
                frame: frame,
                labels: labels,
                guideY: guideY,
              ),
            ),
          ),
        ),
        for (final h in handles) _knob(d, frame, h),
        if (_finger case final finger?)
          Positioned(
            left: finger.dx - 48,
            top: finger.dy - 48 - 90,
            child: const IgnorePointer(
              child: RawMagnifier(
                size: Size.square(96),
                magnificationScale: 2,
                focalPointOffset: Offset(0, 90),
                decoration: MagnifierDecoration(
                  shape: CircleBorder(
                    side: BorderSide(color: PulseColors.ink, width: 2),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _knob(PhotoMeasureDraft d, MeasureFrame frame, MeasureHandle h) {
    final l10n = context.l10n;
    final center = frame.toScreen(knobPoint(d, h));
    final isRef = h == MeasureHandle.refA || h == MeasureHandle.refB;
    final vertical = d.target.axis == MeasureAxis.vertical;
    final name = switch (h) {
      MeasureHandle.lineA => vertical ? l10n.photoLineTop : l10n.photoLineLeft,
      _ => vertical ? l10n.photoLineBase : l10n.photoLineRight,
    };
    const half = MeasureKnob.size / 2;
    return Positioned(
      left: center.dx - half,
      top: center.dy - half,
      child: Builder(
        builder: (_) {
          Offset local(Offset global) {
            final overlay =
                _overlayKey.currentContext!.findRenderObject()! as RenderBox;
            return overlay.globalToLocal(global);
          }

          return MeasureKnob(
            handle: h,
            color: isRef ? PulseColors.warning : PulseColors.pulseGreen,
            semanticLabel: isRef
                ? l10n.photoHandleReference
                : l10n.photoHandleLine(name),
            onDragStart: (details) {
              final finger = local(details.globalPosition);
              setState(() {
                _dragging = h;
                _grab = center - finger;
                _finger = finger;
              });
            },
            onDragUpdate: (details) {
              final dragging = _dragging;
              final draft = _draft;
              if (dragging == null || draft == null) return;
              final finger = local(details.globalPosition);
              setState(() {
                _finger = finger;
                _draft = draft.moved(
                  dragging,
                  frame.fromScreen(finger + _grab),
                );
              });
            },
            onDragEnd: () => setState(() {
              _dragging = null;
              _finger = null;
            }),
          );
        },
      ),
    );
  }

  Widget _scalePanel(PhotoMeasureDraft d) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PulseSpace.s3,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: PulseSpace.s2,
          children: [
            for (final m in const [1.0, 2.0])
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: ChoiceChip(
                  label: Text(l10n.valueM(formatWhole(m))),
                  showCheckmark: false,
                  backgroundColor: PulseColors.surfaceRaised,
                  selectedColor: PulseColors.pulseGreen,
                  side: const BorderSide(color: PulseColors.line),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: d.refMeters == m
                        ? PulseColors.onGreen
                        : PulseColors.ink,
                  ),
                  selected: d.refMeters == m,
                  onSelected: (_) => _setDraft(d.withRefMeters(m)),
                ),
              ),
            Expanded(
              child: NumberField(
                key: const Key('ref-length'),
                label: l10n.photoRefLength,
                hint: '1.0',
                value: d.refMeters,
                onChanged: (v) => _setDraft(d.withRefMeters(v)),
              ),
            ),
          ],
        ),
        if (!d.canAdvance)
          Text(
            l10n.photoScaleHelp,
            style: const TextStyle(fontSize: 13, color: PulseColors.warning),
          ),
        PrimaryButton(
          label: l10n.photoNext,
          onPressed: d.canAdvance ? _next : null,
        ),
      ],
    );
  }

  Widget _measurePanel(PhotoMeasureDraft d) {
    final l10n = context.l10n;
    final ready = d.valueMeters != null;
    final canopy =
        d.target == PhotoTarget.canopyNs || d.target == PhotoTarget.canopyEw;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PulseSpace.s3,
      children: [
        Text(
          _valueLabel(d),
          key: const Key('measure-value'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: PulseColors.pulseGreen,
          ),
        ),
        Text(
          l10n.photoGuidance,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
        ),
        if (canopy)
          Row(
            spacing: PulseSpace.s3,
            children: [
              for (final (t, label) in [
                (PhotoTarget.canopyNs, l10n.photoUseNs),
                (PhotoTarget.canopyEw, l10n.photoUseEw),
              ])
                Expanded(
                  child: PrimaryButton(
                    label: label,
                    onPressed: ready ? () => _use(t) : null,
                  ),
                ),
            ],
          )
        else
          PrimaryButton(
            label: l10n.photoUse,
            onPressed: ready ? () => _use(d.target) : null,
          ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.onBack});
  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: context.l10n.back,
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: PulseColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
