import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/auth/auth_widgets.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

const minPasswordLength = 8;

/// A new-password and confirm form. [onSubmit] runs once both fields are
/// valid; [failureText] turns its failure into the message shown.
class NewPasswordForm extends StatefulWidget {
  const NewPasswordForm({
    required this.onSubmit,
    required this.failureText,
    super.key,
  });

  final Future<Result<void, ApiFailure>> Function(String password) onSubmit;
  final String Function(AppLocalizations l10n, ApiFailure failure) failureText;

  @override
  State<NewPasswordForm> createState() => _NewPasswordFormState();
}

class _NewPasswordFormState extends State<NewPasswordForm> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final password = _password.text;
    if (password.length < minPasswordLength) {
      setState(() => _error = l10n.passwordTooShort);
      return;
    }
    if (password != _confirm.text) {
      setState(() => _error = l10n.passwordsDontMatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.onSubmit(password);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = switch (result) {
        Ok() => null,
        Err(:final failure) => widget.failureText(l10n, failure),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('newPassword'),
          controller: _password,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          decoration: InputDecoration(labelText: l10n.newPasswordLabel),
        ),
        const SizedBox(height: PulseSpace.s4),
        TextField(
          key: const Key('confirmPassword'),
          controller: _confirm,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(labelText: l10n.confirmPasswordLabel),
        ),
        if (_error != null) ...[
          const SizedBox(height: PulseSpace.s3),
          AuthError(_error!),
        ],
        const SizedBox(height: PulseSpace.s5),
        AuthButton(
          key: const Key('savePassword'),
          label: l10n.savePassword,
          busy: _busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
