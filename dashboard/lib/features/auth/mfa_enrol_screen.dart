import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/auth/auth_widgets.dart';
import 'package:mapskart_dashboard/features/auth/mfa_screen.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// First 2-step sign-in for an Admin: scan the QR, then enter a code.
class MfaEnrolScreen extends ConsumerStatefulWidget {
  const MfaEnrolScreen({super.key});

  @override
  ConsumerState<MfaEnrolScreen> createState() => _MfaEnrolScreenState();
}

class _MfaEnrolScreenState extends ConsumerState<MfaEnrolScreen> {
  // Held in state so a rebuild never starts a second enrolment.
  late Future<Result<TotpEnrolment, ApiFailure>> _enrol;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _enrol = ref.read(authApiProvider).enrolTotp();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AuthShell(
      children: [
        AuthHeading(title: l10n.mfaEnrolTitle, body: l10n.mfaEnrolBody),
        FutureBuilder(
          future: _enrol,
          builder: (context, snapshot) {
            final result = snapshot.data;
            if (result == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return switch (result) {
              Ok(:final value) => _Enrolment(value),
              Err() => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthError(l10n.mfaEnrolFailed),
                  TextButton(
                    onPressed: () => setState(_start),
                    child: Text(l10n.mfaEnrolRetry),
                  ),
                ],
              ),
            };
          },
        ),
        const UseDifferentAccount(),
      ],
    );
  }
}

class _Enrolment extends StatelessWidget {
  const _Enrolment(this.enrolment);

  final TotpEnrolment enrolment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.all(PulseSpace.s3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(PulseRadius.md),
            ),
            child: QrImageView(data: enrolment.uri, size: 180),
          ),
        ),
        const SizedBox(height: PulseSpace.s4),
        Text(
          l10n.mfaEnrolSecretLabel,
          style: text.bodySmall?.copyWith(color: PulseColors.inkMuted),
        ),
        const SizedBox(height: PulseSpace.s2),
        SelectableText(
          enrolment.secret,
          style: text.titleMedium?.copyWith(letterSpacing: 2),
        ),
        const SizedBox(height: PulseSpace.s5),
        CodeEntry(factorId: enrolment.factorId),
      ],
    );
  }
}
