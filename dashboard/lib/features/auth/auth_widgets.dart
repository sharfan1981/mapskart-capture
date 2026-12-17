import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The localized message for a failed auth call. [wrongLogin] is the
/// message used when the server says the credentials were refused.
String authFailureText(
  AppLocalizations l10n,
  ApiFailure failure, {
  required String wrongLogin,
}) => switch (failure.code) {
  'unauthorized' => wrongLogin,
  'offline' => l10n.errOffline,
  'same_password' => l10n.errSamePassword,
  'weak_password' => l10n.errWeakPassword,
  _ => l10n.errGeneric,
};

/// The sign-in layout: brand panel on the left, the card on the right.
/// Below 900 px wide the brand panel is dropped.
class AuthShell extends StatelessWidget {
  const AuthShell({required this.children, super.key});

  /// The card's content, top to bottom.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      backgroundColor: PulseColors.surface,
      body: Row(
        children: [
          if (wide) const Expanded(child: _BrandPanel()),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: PulseSpace.s6,
                  vertical: PulseSpace.s8,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final child in children) ...[
                        child,
                        const SizedBox(height: PulseSpace.s5),
                      ],
                      Text(
                        l10n.authFooter,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: PulseColors.inkMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xFF0A1714),
        border: Border(right: BorderSide(color: PulseColors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: PulseColors.pulseGreen,
                    borderRadius: BorderRadius.circular(PulseRadius.md),
                  ),
                  child: const Icon(
                    Icons.park_rounded,
                    color: PulseColors.onGreen,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.brandName,
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l10n.brandSubtitle,
                      style: text.bodyMedium?.copyWith(
                        color: PulseColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.brandHeadline,
                    style: text.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: PulseSpace.s3),
                  Text(
                    l10n.brandBody,
                    style: text.bodyMedium?.copyWith(
                      color: PulseColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A title and a muted line, as at the top of each card.
class AuthHeading extends StatelessWidget {
  const AuthHeading({required this.title, required this.body, super.key});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          style: text.bodyMedium?.copyWith(color: PulseColors.inkMuted),
        ),
      ],
    );
  }
}

/// A full-width green button that shows a spinner while [onPressed] runs.
class AuthButton extends StatelessWidget {
  const AuthButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label),
    ),
  );
}

/// An inline error under a form.
class AuthError extends StatelessWidget {
  const AuthError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: PulseColors.danger),
    ),
  );
}
