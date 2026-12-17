import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/app_logo.dart';
import 'package:mapskart_capture/core/widgets/pulse_buttons.dart';
import 'package:mapskart_capture/core/widgets/pulse_card.dart';
import 'package:mapskart_capture/core/widgets/show_message.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/auth/presentation/sign_in_form.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:material_ui/material_ui.dart';

/// Screen 0: sign in once with signal; the router redirects home after.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _staffId = TextEditingController();
  final _password = TextEditingController();
  bool _keepSignedIn = true;
  bool _busy = false;

  @override
  void dispose() {
    _staffId.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final result = await ref
        .read(sessionProvider.notifier)
        .signIn(_staffId.text, _password.text, keepSignedIn: _keepSignedIn);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result case Err(:final failure)) {
      final l10n = context.l10n;
      showMessage(context, switch (failure.code) {
        'missing_credentials' => l10n.signInMissing,
        'invalid_credentials' => l10n.signInInvalid,
        'offline' => l10n.signInOffline,
        'no_projects' => l10n.signInNoProjects,
        _ => l10n.signInFailed,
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
            const _Brand(),
            const SizedBox(height: 32),
            SignInForm(
              staffId: _staffId,
              password: _password,
              keepSignedIn: _keepSignedIn,
              onKeepSignedIn: (v) => setState(() => _keepSignedIn = v),
              onSubmit: _submit,
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: l10n.signInButton,
              busy: _busy,
              onPressed: _submit,
            ),
            const SizedBox(height: 32),
            PulseCard(
              radius: PulseRadius.md,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  const Icon(
                    Icons.wifi,
                    size: 20,
                    color: PulseColors.pulseGreen,
                  ),
                  Expanded(
                    child: Text(
                      l10n.signInOfflineNote,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 19 / 13,
                        color: PulseColors.inkMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            _Footer(lines: [l10n.needAccount, l10n.companyVersion]),
          ],
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      spacing: 14,
      children: [
        AppLogo(size: 104, semanticLabel: l10n.appName),
        Column(
          spacing: 2,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.appName,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              l10n.appSubtitle,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: PulseColors.inkMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.lines});
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 4,
      children: [
        for (final line in lines)
          Text(
            line,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
          ),
      ],
    );
  }
}
