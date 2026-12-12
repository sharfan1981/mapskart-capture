import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Staff ID, password (with show/hide), keep-signed-in and forgot link.
class SignInForm extends StatefulWidget {
  const SignInForm({
    required this.staffId,
    required this.password,
    required this.keepSignedIn,
    required this.onKeepSignedIn,
    required this.onSubmit,
    super.key,
  });

  final TextEditingController staffId;
  final TextEditingController password;
  final bool keepSignedIn;
  final ValueChanged<bool> onKeepSignedIn;
  final VoidCallback onSubmit;

  @override
  State<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<SignInForm> {
  bool _showPassword = false;

  InputDecoration _decoration(String hint, {Widget? suffix}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(PulseRadius.md),
      borderSide: const BorderSide(color: PulseColors.line),
    );
    return InputDecoration(
      hintText: hint,
      fillColor: PulseColors.surfaceRaised,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: 16,
        vertical: 16,
      ),
      border: border,
      enabledBorder: border,
      suffixIcon: suffix,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const labelStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: PulseColors.inkMuted,
    );
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.signInStaffIdLabel, style: labelStyle),
          const SizedBox(height: 6),
          TextField(
            controller: widget.staffId,
            autofillHints: const [AutofillHints.username],
            textInputAction: TextInputAction.next,
            decoration: _decoration(l10n.signInStaffIdHint),
          ),
          const SizedBox(height: 16),
          Text(l10n.signInPasswordLabel, style: labelStyle),
          const SizedBox(height: 6),
          TextField(
            controller: widget.password,
            obscureText: !_showPassword,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => widget.onSubmit(),
            decoration: _decoration(
              l10n.signInPasswordHint,
              suffix: IconButton(
                tooltip: _showPassword ? l10n.hidePassword : l10n.showPassword,
                onPressed: () => setState(() => _showPassword = !_showPassword),
                icon: Icon(
                  _showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: PulseColors.inkMuted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: MergeSemantics(
                  child: InkWell(
                    onTap: () => widget.onKeepSignedIn(!widget.keepSignedIn),
                    child: Row(
                      children: [
                        Checkbox(
                          value: widget.keepSignedIn,
                          onChanged: (v) => widget.onKeepSignedIn(v ?? false),
                        ),
                        Flexible(
                          child: Text(
                            l10n.keepSignedIn,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.forgotPasswordInfo)),
                ),
                child: Text(l10n.forgotPassword),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
