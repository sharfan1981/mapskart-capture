import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_buttons.dart';
import 'package:mapskart_capture/core/widgets/show_message.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:material_ui/material_ui.dart';

/// First sign-in with a temporary password: set your own before anything
/// else. The router moves on once the session no longer needs a change.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    if (_password.text.length < SessionNotifier.minPasswordLength) {
      showMessage(context, l10n.passwordTooShort);
      return;
    }
    if (_password.text != _confirm.text) {
      showMessage(context, l10n.passwordMismatch);
      return;
    }
    setState(() => _busy = true);
    final result = await ref
        .read(sessionProvider.notifier)
        .changePassword(_password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result case Err(:final failure)) {
      showMessage(context, switch (failure.code) {
        'too_short' => l10n.passwordTooShort,
        'offline' => l10n.signInOffline,
        _ => l10n.changePasswordFailed,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(24, 56, 24, 28),
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.changePasswordTitle,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.changePasswordSubtitle,
              style: const TextStyle(fontSize: 14, color: PulseColors.inkMuted),
            ),
            const SizedBox(height: 28),
            _PasswordField(
              label: l10n.newPasswordLabel,
              controller: _password,
              action: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            _PasswordField(
              label: l10n.confirmPasswordLabel,
              controller: _confirm,
              action: TextInputAction.done,
              onSubmitted: _submit,
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: l10n.savePassword,
              busy: _busy,
              onPressed: _submit,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: ref.read(sessionProvider.notifier).signOut,
              child: Text(l10n.signOut),
            ),
          ],
        ),
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.label,
    required this.controller,
    required this.action,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final TextInputAction action;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(PulseRadius.md),
      borderSide: const BorderSide(color: PulseColors.line),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: PulseColors.inkMuted,
          ),
        ),
        TextField(
          controller: controller,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: action,
          onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
          decoration: InputDecoration(
            fillColor: PulseColors.surfaceRaised,
            contentPadding: const EdgeInsetsDirectional.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: border,
            enabledBorder: border,
          ),
        ),
      ],
    );
  }
}
