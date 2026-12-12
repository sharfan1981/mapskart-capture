import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/labeled_field.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for latitude/longitude by hand. Returns null if cancelled.
Future<GpsFix?> showTypeCoordinatesDialog(BuildContext context) =>
    showDialog<GpsFix>(
      context: context,
      builder: (_) => const _TypeCoordinatesDialog(),
    );

class _TypeCoordinatesDialog extends StatefulWidget {
  const _TypeCoordinatesDialog();

  @override
  State<_TypeCoordinatesDialog> createState() => _TypeCoordinatesDialogState();
}

class _TypeCoordinatesDialogState extends State<_TypeCoordinatesDialog> {
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  void _submit() {
    final lat = parseDecimal(_lat.text);
    final lng = parseDecimal(_lng.text);
    if (lat == null || lng == null || lat.abs() > 90 || lng.abs() > 180) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context)
        .pop(GpsFix(latitude: lat, longitude: lng, source: GpsSource.typed));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      backgroundColor: PulseColors.surfaceRaised,
      title: Text(l10n.typeCoordsTitle, style: const TextStyle(fontSize: 18)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          LabeledField(
            label: l10n.latitude,
            controller: _lat,
            hint: '2.83648',
            decimal: true,
          ),
          LabeledField(
            label: l10n.longitude,
            controller: _lng,
            hint: '101.78966',
            decimal: true,
          ),
          if (_invalid)
            Text(
              l10n.invalidCoordinates,
              style: const TextStyle(fontSize: 12, color: PulseColors.danger),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        TextButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}
