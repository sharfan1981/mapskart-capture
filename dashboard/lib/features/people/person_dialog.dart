import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/people/people_api.dart';
import 'package:mapskart_dashboard/features/people/people_common.dart';
import 'package:mapskart_dashboard/features/people/people_providers.dart';
import 'package:mapskart_dashboard/features/people/temp_password.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Edit dialog of [person] for [me].
Future<void> showPersonDialog(BuildContext context, Me me, Person person) =>
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PersonDialog(me: me, person: person),
    );

/// Edit one person: their role per project (Super Admin only), remove
/// them from a project (asks first), and reset their password (asks
/// first, then shows the temporary password once).
class PersonDialog extends ConsumerStatefulWidget {
  const PersonDialog({required this.me, required this.person, super.key});

  final Me me;
  final Person person;

  @override
  ConsumerState<PersonDialog> createState() => _PersonDialogState();
}

class _PersonDialogState extends ConsumerState<PersonDialog> {
  late List<ProjectRole> _roles = widget.person.roles;
  bool _busy = false;
  String? _error;

  /// The temporary password just set; shown once, never stored.
  String? _password;

  /// The password was set but the "must change" flag wasn't.
  bool _flagNotSet = false;

  PeopleApi get _api => ref.read(peopleApiProvider);

  Future<void> _run(
    Future<Result<void, ApiFailure>> Function() call,
    void Function() onOk,
  ) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await call();
    if (!mounted) return;
    if (r is Ok) ref.invalidate(peopleProvider);
    setState(() {
      _busy = false;
      switch (r) {
        case Ok():
          onOk();
        case Err(:final failure):
          _error = peopleError(context.l10n, failure.code);
      }
    });
  }

  Future<void> _setRole(ProjectRole r, MemberRole role) => _run(
    () => _api.setRole(r.projectId, widget.person.userId, role),
    () => _roles = [
      for (final x in _roles)
        if (x.projectId == r.projectId)
          (projectId: x.projectId, projectName: x.projectName, role: role)
        else
          x,
    ],
  );

  Future<void> _remove(ProjectRole r) async {
    final l10n = context.l10n;
    final nav = Navigator.of(context);
    final ok = await confirmAction(
      context,
      title: l10n.personRemoveTitle(widget.person.displayName, r.projectName),
      body: l10n.personRemoveBody,
      confirm: l10n.personRemove,
      confirmKey: const Key('confirmRemove'),
      cancelKey: const Key('cancelRemove'),
      danger: true,
    );
    if (!ok || !mounted) return;
    var removed = false;
    await _run(() => _api.remove(r.projectId, widget.person.userId), () {
      removed = true;
      _roles = [
        for (final x in _roles)
          if (x.projectId != r.projectId) x,
      ];
    });
    if (removed && mounted) nav.pop();
  }

  Future<void> _reset() async {
    final l10n = context.l10n;
    final ok = await confirmAction(
      context,
      title: l10n.personResetTitle(widget.person.displayName),
      body: l10n.personResetBody,
      confirm: l10n.personResetPassword,
      confirmKey: const Key('confirmReset'),
      cancelKey: const Key('cancelReset'),
    );
    if (!ok || !mounted) return;
    final password = generateTempPassword();
    var outcome = ResetOutcome.done;
    await _run(
      () async {
        final r = await _api.resetPassword(widget.person.userId, password);
        if (r case Ok(:final value)) outcome = value;
        return r;
      },
      () {
        _password = password;
        _flagNotSet = outcome == ResetOutcome.flagNotSet;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final person = widget.person;
    final password = _password;
    if (password != null) {
      return AlertDialog(
        scrollable: true,
        title: Text(l10n.personResetDoneTitle),
        content: SizedBox(
          width: 480,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: PulseSpace.s3,
            children: [
              Text(l10n.personResetDoneBody(person.displayName)),
              if (person.staffId case final s?)
                SelectableText(
                  l10n.peopleStaffId(s),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              TempPasswordBox(password: password),
              if (_flagNotSet)
                Text(
                  l10n.personResetFlagNotSet(person.displayName),
                  key: const Key('resetFlagNotSet'),
                  style: const TextStyle(color: PulseColors.warning),
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            key: const Key('dialogDone'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.dialogDone),
          ),
        ],
      );
    }

    final me = widget.me;
    final removable = {
      for (final r in removableRoles(me, person.withRoles(_roles))) r.projectId,
    };
    return AlertDialog(
      scrollable: true,
      title: Text(person.displayName),
      content: SizedBox(
        width: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: PulseSpace.s3,
          children: [
            if (person.email ?? person.staffId case final line?)
              Text(line, style: const TextStyle(color: PulseColors.inkMuted)),
            if (_roles.isNotEmpty)
              Text(
                l10n.personProjectsTitle,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: PulseColors.inkMuted,
                ),
              ),
            for (final r in _roles)
              _RoleRow(
                role: r,
                canChangeRole: me.isSuperAdmin,
                canRemove: removable.contains(r.projectId),
                busy: _busy,
                onRole: (role) => unawaited(_setRole(r, role)),
                onRemove: () => unawaited(_remove(r)),
              ),
            if (_error case final e?) DialogError(e),
          ],
        ),
      ),
      actions: [
        OutlinedButton.icon(
          key: const Key('resetPassword'),
          onPressed: _busy ? null : () => unawaited(_reset()),
          icon: const Icon(Icons.key, size: 18),
          label: Text(l10n.personResetPassword),
        ),
        TextButton(
          key: const Key('personClose'),
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.personClose),
        ),
      ],
    );
  }
}

class _RoleRow extends StatelessWidget {
  const _RoleRow({
    required this.role,
    required this.canChangeRole,
    required this.canRemove,
    required this.busy,
    required this.onRole,
    required this.onRemove,
  });

  final ProjectRole role;
  final bool canChangeRole;
  final bool canRemove;
  final bool busy;
  final ValueChanged<MemberRole> onRole;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PulseSpace.s3,
        vertical: PulseSpace.s2,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: PulseColors.line),
        borderRadius: BorderRadius.circular(PulseRadius.md),
      ),
      child: Row(
        spacing: PulseSpace.s3,
        children: [
          Expanded(
            child: Text(
              role.projectName,
              style: const TextStyle(fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (canChangeRole)
            Semantics(
              label: l10n.personRoleIn(role.projectName),
              child: DropdownButton<MemberRole>(
                key: Key('role-${role.projectId}'),
                value: role.role,
                underline: const SizedBox.shrink(),
                items: [
                  for (final r in const [MemberRole.user, MemberRole.admin])
                    DropdownMenuItem(value: r, child: Text(roleName(l10n, r))),
                ],
                onChanged: busy
                    ? null
                    : (r) {
                        if (r != null && r != role.role) onRole(r);
                      },
              ),
            )
          else
            Text(
              roleName(l10n, role.role),
              style: const TextStyle(color: PulseColors.inkMuted),
            ),
          if (canRemove)
            TextButton(
              key: Key('remove-${role.projectId}'),
              onPressed: busy ? null : onRemove,
              style: TextButton.styleFrom(foregroundColor: PulseColors.danger),
              child: Text(
                l10n.personRemove,
                semanticsLabel: l10n.personRemoveFrom(role.projectName),
              ),
            ),
        ],
      ),
    );
  }
}
