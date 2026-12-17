import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/core/router.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/auth/auth_widgets.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// "Forgot password?": asks for an email and sends the reset link. The
/// confirmation is the same whether or not the email has an account.
class ResetRequestScreen extends ConsumerStatefulWidget {
  const ResetRequestScreen({super.key});

  @override
  ConsumerState<ResetRequestScreen> createState() => _ResetRequestScreenState();
}

class _ResetRequestScreenState extends ConsumerState<ResetRequestScreen> {
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = context.l10n;
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = l10n.fieldRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(authApiProvider).sendReset(email);
    if (!mounted) return;
    setState(() {
      _busy = false;
      switch (result) {
        case Ok():
          _sent = true;
        case Err(:final failure):
          _error = authFailureText(l10n, failure, wrongLogin: l10n.errGeneric);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return AuthShell(
      children: [
        AuthHeading(title: l10n.resetTitle, body: l10n.resetBody),
        TextField(
          key: const Key('resetEmail'),
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          onSubmitted: (_) => _send(),
          decoration: InputDecoration(labelText: l10n.resetEmailLabel),
        ),
        if (_error != null) AuthError(_error!),
        if (_sent)
          Text(
            l10n.resetSent,
            style: text.bodyMedium?.copyWith(color: PulseColors.pulseGreen),
          ),
        AuthButton(
          key: const Key('sendReset'),
          label: l10n.sendResetLink,
          busy: _busy,
          onPressed: _send,
        ),
        Text(
          l10n.resetNoEmailHint,
          style: text.bodySmall?.copyWith(color: PulseColors.inkMuted),
        ),
        TextButton(
          onPressed: () => context.go(Routes.signIn),
          child: Text(l10n.backToSignIn),
        ),
      ],
    );
  }
}
