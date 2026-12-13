import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_card.dart';
import 'package:mapskart_capture/core/widgets/segmented_picker.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/capture_scaffold.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/height_section.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/measure_on_photo_button.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/number_field.dart';
import 'package:mapskart_capture/features/settings/data/settings_repository.dart';
import 'package:mapskart_capture/features/trees/domain/measurements.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';
import 'package:material_ui/material_ui.dart';

/// Step 2: height, canopy spread and DBH.
class MeasureScreen extends ConsumerWidget {
  const MeasureScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final record = ref.watch(captureProvider);
    if (record == null) return const SizedBox.shrink();
    final notifier = ref.read(captureProvider.notifier);
    final dbhAt = formatOneDecimal(
      ref.watch(settingsProvider.select((s) => s.dbhHeightMeters)),
    );
    final canopy = record.canopyM;
    final dbh = record.dbhCm;
    final missing = [
      if (record.heightM == null) l10n.itemHeight,
      if (canopy == null) l10n.itemCanopy,
      if (dbh == null) l10n.itemDbh,
    ];
    return CaptureScaffold(
      step: 2,
      stepName: l10n.stepMeasure,
      backRoute: Routes.capturePhoto,
      nextLabel: l10n.nextSpecies,
      nextRoute: Routes.captureSpecies,
      children: [
        const HeightSection(),
        MeasureSection(
          title: l10n.canopySpread,
          value: canopy == null
              ? l10n.needed
              : l10n.valueM(formatOneDecimal(canopy)),
          valueColor: canopy == null
              ? PulseColors.warning
              : PulseColors.pulseGreen,
          children: [
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: NumberField(
                    label: l10n.canopyNs,
                    hint: '11.0',
                    value: record.canopyNorthSouthMeters,
                    onChanged: (v) => notifier.edit(
                      (r) => r.copyWith(
                        canopyNorthSouthMeters: v,
                        photoMeasures: _without(r, PhotoTarget.canopyNs),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: NumberField(
                    label: l10n.canopyEw,
                    hint: '10.5',
                    value: record.canopyEastWestMeters,
                    onChanged: (v) => notifier.edit(
                      (r) => r.copyWith(
                        canopyEastWestMeters: v,
                        photoMeasures: _without(r, PhotoTarget.canopyEw),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const MeasureOnPhotoButton(target: PhotoTarget.canopyNs),
          ],
        ),
        MeasureSection(
          title: l10n.dbhAt(dbhAt),
          value: dbh == null
              ? l10n.needed
              : l10n.valueCm(formatOneDecimal(dbh)),
          valueColor: dbh == null
              ? PulseColors.warning
              : PulseColors.pulseGreen,
          children: [
            SegmentedPicker<DbhMethod>(
              options: DbhMethod.values,
              selected: record.dbhMethod,
              labelOf: (m) => switch (m) {
                DbhMethod.girth => l10n.dbhMethodGirth,
                DbhMethod.photo => l10n.dbhMethodPhoto,
              },
              keyOf: (m) => Key('dbh-method-${m.name}'),
              semanticLabel: l10n.dbhMethod,
              onSelected: (m) => notifier.edit((r) => r.copyWith(dbhMethod: m)),
            ),
            if (record.dbhMethod == DbhMethod.photo)
              MeasureOnPhotoButton(
                target: PhotoTarget.dbh,
                label: record.photoMeasures.containsKey(PhotoTarget.dbh)
                    ? l10n.measureAgain
                    : null,
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 10,
              children: [
                if (record.dbhMethod == DbhMethod.girth)
                  Expanded(
                    child: NumberField(
                      label: l10n.girthLabel,
                      hint: '81',
                      value: record.girthCm,
                      onChanged: (v) =>
                          notifier.edit((r) => r.copyWith(girthCm: v)),
                    ),
                  ),
                Expanded(
                  child: _MultiStem(
                    value: record.multiStem,
                    onChanged: (v) =>
                        notifier.edit((r) => r.copyWith(multiStem: v)),
                  ),
                ),
              ],
            ),
            if (record.dbhMethod == DbhMethod.girth)
              Text(
                l10n.girthHelp(dbhAt),
                style: const TextStyle(
                  fontSize: 12,
                  color: PulseColors.inkMuted,
                ),
              ),
          ],
        ),
        _StatusLine(missing: missing),
      ],
    );
  }
}

/// The record's photo marks minus [target]'s, after the value is typed.
Map<PhotoTarget, PhotoMeasure> _without(TreeRecord r, PhotoTarget target) => {
  for (final e in r.photoMeasures.entries)
    if (e.key != target) e.key: e.value,
};

class _MultiStem extends StatelessWidget {
  const _MultiStem({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: SizedBox(
          height: kMinTouchTarget,
          child: Row(
            children: [
              Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
              Flexible(
                child: Text(
                  context.l10n.multiStem,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.missing});
  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final done = missing.isEmpty;
    final color = done ? PulseColors.pulseGreen : PulseColors.warning;
    return Row(
      spacing: 8,
      children: [
        Icon(
          done ? Icons.check_circle_outline : Icons.warning_amber_rounded,
          size: 18,
          color: color,
        ),
        Expanded(
          child: Text(
            done
                ? l10n.measureAllDone
                : l10n.measureMissing(missing.join(', ')),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
