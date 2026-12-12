import 'package:flutter/services.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Small label above a 44 px input, as in the design.
class LabeledField extends StatelessWidget {
  const LabeledField({
    required this.label,
    required this.controller,
    super.key,
    this.hint,
    this.decimal = false,
    this.onChanged,
    this.trailing,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool decimal;
  final ValueChanged<String>? onChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
        ),
        SizedBox(
          height: kMinTouchTarget,
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            style: const TextStyle(fontSize: 15),
            keyboardType: decimal
                ? const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  )
                : TextInputType.text,
            inputFormatters: decimal
                ? [FilteringTextInputFormatter.allow(RegExp('[-0-9.,]'))]
                : null,
            decoration: InputDecoration(
              hintText: hint,
              semanticCounterText: label,
              suffixIcon: trailing,
            ),
          ),
        ),
      ],
    );
  }
}
