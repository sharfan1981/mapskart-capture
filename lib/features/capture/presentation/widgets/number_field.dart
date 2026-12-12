import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/widgets/labeled_field.dart';
import 'package:material_ui/material_ui.dart';

/// A decimal field bound to a nullable value. Typing reports the parsed
/// value; a new [value] from outside (e.g. a sensor read) replaces the text.
class NumberField extends StatefulWidget {
  const NumberField({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
    this.hint,
    this.trailing,
  });

  final String label;
  final double? value;
  final ValueChanged<double?> onChanged;
  final String? hint;
  final Widget? trailing;

  @override
  State<NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<NumberField> {
  late final TextEditingController _controller = TextEditingController(
    text: _text(widget.value),
  );

  static String _text(double? v) => v == null ? '' : _trim(v);

  static String _trim(double v) {
    final s = v.toStringAsFixed(1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  @override
  void didUpdateWidget(NumberField old) {
    super.didUpdateWidget(old);
    if (widget.value != parseDecimal(_controller.text)) {
      _controller.text = _text(widget.value);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: widget.label,
      controller: _controller,
      hint: switch (widget.hint) {
        final h? when double.tryParse(h) != null => context.l10n.exampleValue(
          h,
        ),
        final h => h,
      },
      decimal: true,
      trailing: widget.trailing,
      onChanged: (text) => widget.onChanged(parseDecimal(text)),
    );
  }
}
