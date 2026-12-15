import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/auth/auth_widgets.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The 6-digit field and Verify button, shared by the 2-step screen and
/// the enrol screen. [factorId] is set while enrolling. [onVerified] runs
/// after a code is accepted (the set-password screen saves then).
class CodeEntry extends ConsumerStatefulWidget {
  const CodeEntry({this.factorId, this.onVerified, super.key});

  final String? factorId;
  final Future<void> Function()? onVerified;

  @override
  ConsumerState<CodeEntry> createState() => _CodeEntryState();
}

class _CodeEntryState extends ConsumerState<CodeEntry> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final l10n = context.l10n;
    final code = _code.text.trim();
    if (code.length != 6) {
      setState(() => _error = l10n.mfaWrongCode);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref
        .read(authControllerProvider.notifier)
        .verifyCode(code, factorId: widget.factorId);
    if (!mounted) return;
    if (result is Ok) {
      if (widget.onVerified case final then?) await then();
      if (!mounted) return;
    }
    setState(() {
      _busy = false;
      _error = switch (result) {
        Ok() => null,
        Err(:final failure) => authFailureText(
          l10n,
          failure,
          wrongLogin: l10n.mfaWrongCode,
        ),
      };
      if (_error != null) _code.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('code'),
          controller: _code,
          autofocus: true,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          onSubmitted: (_) => _verify(),
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 6),
          decoration: InputDecoration(
            labelText: l10n.mfaCodeLabel,
            hintText: l10n.mfaCodeHint,
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: PulseSpace.s3),
          AuthError(_error!),
        ],
        const SizedBox(height: PulseSpace.s5),
        AuthButton(
          key: const Key('verify'),
          label: l10n.mfaVerify,
          busy: _busy,
          onPressed: _verify,
        ),
      ],
    );
  }
}

/// Sign out and go back to the sign-in screen.
class UseDifferentAccount extends ConsumerWidget {
  const UseDifferentAccount({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
    onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
    child: Text(context.l10n.useDifferentAccount),
  );
}

/// Screen 0, "Check your phone": the 2-step code for an Admin.
class MfaScreen extends StatelessWidget {
  const MfaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AuthShell(
      children: [
        AuthHeading(title: l10n.mfaTitle, body: l10n.mfaBody),
        const CodeEntry(),
        const UseDifferentAccount(),
      ],
    );
  }
}
