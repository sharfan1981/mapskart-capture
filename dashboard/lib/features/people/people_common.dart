import 'dart:async';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/people/people_api.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What to tell the person when a Users & access call fails with [code].
String peopleError(AppLocalizations l10n, String code) => switch (code) {
  'forbidden' => l10n.peopleErrForbidden,
  'needs_aal2' => l10n.peopleErrNeedsAal2,
  'staff_id_taken' => l10n.peopleErrStaffIdTaken,
  'email_taken' => l10n.peopleErrEmailTaken,
  'already_member' => l10n.peopleErrAlreadyMember,
  'collector_code_conflict' => l10n.peopleErrCodeConflict,
  'invalid' => l10n.peopleErrInvalid,
  'not_found' => l10n.peopleErrNotFound,
  'unauthorized' => l10n.peopleErrUnauthorized,
  'offline' => l10n.errOffline,
  _ => l10n.errGeneric,
};

String roleName(AppLocalizations l10n, MemberRole role) => switch (role) {
  MemberRole.admin => l10n.roleAdmin,
  MemberRole.user => l10n.roleUser,
};

/// A temporary password, shown once with a copy button. It lives only in
/// the dialog that shows it.
class TempPasswordBox extends StatefulWidget {
  const TempPasswordBox({required this.password, super.key});

  final String password;

  @override
  State<TempPasswordBox> createState() => _TempPasswordBoxState();
}

class _TempPasswordBoxState extends State<TempPasswordBox> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.password));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(PulseSpace.s3),
      decoration: BoxDecoration(
        color: PulseColors.surface,
        border: Border.all(color: PulseColors.line),
        borderRadius: BorderRadius.circular(PulseRadius.md),
      ),
      child: Row(
        spacing: PulseSpace.s3,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  l10n.tempPasswordLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    color: PulseColors.inkMuted,
                  ),
                ),
                SelectableText(
                  widget.password,
                  key: const Key('tempPassword'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    fontFamilyFallback: ['monospace'],
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            key: const Key('copyTempPassword'),
            onPressed: () => unawaited(_copy()),
            icon: Icon(_copied ? Icons.check : Icons.copy, size: 18),
            label: Text(_copied ? l10n.copiedPassword : l10n.copyPassword),
          ),
        ],
      ),
    );
  }
}

/// An error line in a dialog.
class DialogError extends StatelessWidget {
  const DialogError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    key: const Key('dialogError'),
    style: const TextStyle(color: PulseColors.danger, fontSize: 13),
  );
}

/// Asks [title]/[body] with a cancel and a confirm button; true when
/// confirmed.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  required Key confirmKey,
  required Key cancelKey,
  bool danger = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Text(body),
      ),
      actions: [
        TextButton(
          key: cancelKey,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.l10n.dialogCancel),
        ),
        FilledButton(
          key: confirmKey,
          style: danger
              ? FilledButton.styleFrom(
                  backgroundColor: PulseColors.danger,
                  foregroundColor: PulseColors.onGreen,
                )
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok ?? false;
}
