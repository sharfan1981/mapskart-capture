import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_card.dart';
import 'package:mapskart_capture/core/widgets/segmented_picker.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/capture_scaffold.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/measure_on_photo_button.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/number_field.dart';
import 'package:mapskart_capture/features/capture/services/tilt_service.dart';
import 'package:mapskart_capture/features/trees/domain/measurements.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:material_ui/material_ui.dart';

enum _AngleTarget { top, base }

/// Tree height by clinometer (distance + two angles), laser or manual entry.
class HeightSection extends ConsumerStatefulWidget {
  const HeightSection({super.key});

  @override
  ConsumerState<HeightSection> createState() => _HeightSectionState();
}

class _HeightSectionState extends ConsumerState<HeightSection> {
  _AngleTarget? _reading;

  void _editHeight(HeightReading Function(HeightReading) change) => ref
      .read(captureProvider.notifier)
      .edit((r) => r.copyWith(height: change(r.height)));

  Future<void> _readAngle(_AngleTarget target) async {
    setState(() => _reading = target);
    final result = await ref.read(tiltServiceProvider).readElevationDegrees();
    if (!mounted) return;
    setState(() => _reading = null);
    switch (result) {
      case Ok(:final value):
        final rounded = (value * 10).roundToDouble() / 10;
        _editHeight(
          (h) => target == _AngleTarget.top
              ? h.copyWith(angleTopDegrees: rounded)
              : h.copyWith(angleBaseDegrees: rounded),
        );
      case Err():
        showMessage(context, context.l10n.tiltUnavailable);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final record = ref.watch(captureProvider);
    final reading = record?.height;
    if (record == null || reading == null) return const SizedBox.shrink();
    final height = record.heightM;
    return MeasureSection(
      title: l10n.treeHeight,
      value: height == null
          ? l10n.needed
          : l10n.valueM(formatOneDecimal(height)),
      valueColor: height == null ? PulseColors.warning : PulseColors.pulseGreen,
      children: [
        SegmentedPicker<HeightMethod>(
          options: HeightMethod.values,
          selected: reading.method,
          labelOf: l10n.heightMethodLabel,
          semanticLabel: l10n.heightMethod,
          onSelected: (m) => _editHeight((h) => h.copyWith(method: m)),
        ),
        if (reading.method == HeightMethod.clinometer)
          ..._clinometerFields(reading)
        else if (reading.method == HeightMethod.photo) ...[
          MeasureOnPhotoButton(
            target: PhotoTarget.height,
            label: record.photoMeasures.containsKey(PhotoTarget.height)
                ? l10n.measureAgain
                : null,
          ),
          Text(
            l10n.photoHeightHelp,
            style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
          ),
        ] else
          NumberField(
            label: reading.method == HeightMethod.laser
                ? l10n.laserHeightLabel
                : l10n.manualHeightLabel,
            hint: '12.0',
            value: reading.manualMeters,
            onChanged: (v) => _editHeight((h) => h.copyWith(manualMeters: v)),
          ),
      ],
    );
  }

  List<Widget> _clinometerFields(HeightReading reading) {
    final l10n = context.l10n;
    Widget readButton(_AngleTarget target) => IconButton(
      tooltip: l10n.readFromPhone(
        target == _AngleTarget.top ? l10n.targetTop : l10n.targetBase,
      ),
      onPressed: _reading == null ? () => _readAngle(target) : null,
      icon: _reading == target
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.screen_rotation_alt, size: 20),
    );
    return [
      NumberField(
        label: l10n.distanceM,
        hint: '15',
        value: reading.distanceMeters,
        onChanged: (v) => _editHeight((h) => h.copyWith(distanceMeters: v)),
      ),
      Row(
        spacing: 10,
        children: [
          Expanded(
            child: NumberField(
              label: l10n.angleTop,
              hint: '38',
              value: reading.angleTopDegrees,
              trailing: readButton(_AngleTarget.top),
              onChanged: (v) =>
                  _editHeight((h) => h.copyWith(angleTopDegrees: v)),
            ),
          ),
          Expanded(
            child: NumberField(
              label: l10n.angleBase,
              hint: '-6',
              value: reading.angleBaseDegrees,
              trailing: readButton(_AngleTarget.base),
              onChanged: (v) =>
                  _editHeight((h) => h.copyWith(angleBaseDegrees: v)),
            ),
          ),
        ],
      ),
      Text(
        l10n.clinometerHelp,
        style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
      ),
    ];
  }
}
