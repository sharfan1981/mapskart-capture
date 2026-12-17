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
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:mapskart_dashboard/features/trees/trees_providers.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// How the new person signs in, or adding someone who has an account.
enum InviteMode { staff, email, existing }

/// What the dialog shows once the person is in: the collector code and,
/// for a staff ID, the temporary password (once).
typedef _Done = ({String title, String? body, String code, String? password});

/// Opens the invite dialog for [me].
Future<void> showInviteDialog(BuildContext context, Me me) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => InviteDialog(me: me),
);

/// "Invite people": a name, then a staff ID + temporary password (the
/// default, for collectors with no email) or an email invite, then the
/// project and the role. Admin is offered only to a Super Admin. A link
/// switches to adding someone already in the organisation.
class InviteDialog extends ConsumerStatefulWidget {
  const InviteDialog({required this.me, super.key});

  final Me me;

  @override
  ConsumerState<InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends ConsumerState<InviteDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _staffId = TextEditingController();
  final _email = TextEditingController();

  InviteMode _mode = InviteMode.staff;
  String? _projectId;
  MemberRole _role = MemberRole.user;
  bool _busy = false;
  String? _error;
  _Done? _done;

  Future<Result<List<OrgCandidate>, ApiFailure>>? _candidates;
  OrgCandidate? _picked;

  static final _staffIdPattern = RegExp(r'^[^\s@]{2,64}$');
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void dispose() {
    _name.dispose();
    _staffId.dispose();
    _email.dispose();
    super.dispose();
  }

  PeopleApi get _api => ref.read(peopleApiProvider);

  /// The projects [Me] may add people to.
  List<ProjectRef> _projects() {
    final me = widget.me;
    if (me.isSuperAdmin) {
      return ref.watch(scopeChoicesProvider).value ?? const [];
    }
    final mine = managedProjects(me)!;
    return [
      for (final m in me.memberships)
        if (mine.contains(m.projectId))
          ProjectRef(id: m.projectId, name: m.projectName),
    ];
  }

  void _loadCandidates() {
    final id = _projectId;
    _picked = null;
    _candidates = id == null ? null : _api.orgCandidates(id);
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final projectId = _projectId;
    if (_busy || projectId == null) return;
    if (_mode == InviteMode.existing) {
      if (_picked == null) {
        setState(() => _error = l10n.invitePickPerson);
        return;
      }
    } else if (!(_form.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final name = _name.text.trim();
    final _Done? done;
    final ApiFailure? failure;
    switch (_mode) {
      case InviteMode.staff:
        final password = generateTempPassword();
        final r = await _api.createCollector(
          NewPerson.staff(
            projectId: projectId,
            displayName: name,
            role: _role,
            staffId: _staffId.text.trim(),
            tempPassword: password,
          ),
        );
        (done, failure) = switch (r) {
          Ok(:final value) => (
            (
              title: l10n.createdStaffTitle(name),
              body: l10n.createdStaffBody,
              code: value.code,
              password: password,
            ),
            null,
          ),
          Err(failure: final f) => (null, f),
        };
      case InviteMode.email:
        final email = _email.text.trim();
        final r = await _api.createCollector(
          NewPerson.email(
            projectId: projectId,
            displayName: name,
            role: _role,
            email: email,
          ),
        );
        (done, failure) = switch (r) {
          Ok(:final value) => (
            (
              title: l10n.createdEmailTitle,
              body: l10n.createdEmailBody(email),
              code: value.code,
              password: null,
            ),
            null,
          ),
          Err(failure: final f) => (null, f),
        };
      case InviteMode.existing:
        final who = _picked!;
        final r = await _api.addExisting(projectId, who.userId, _role);
        (done, failure) = switch (r) {
          Ok(:final value) => (
            (
              title: l10n.addedTitle(who.displayName),
              body: null,
              code: value,
              password: null,
            ),
            null,
          ),
          Err(failure: final f) => (null, f),
        };
    }
    if (!mounted) return;
    if (done != null) ref.invalidate(peopleProvider);
    setState(() {
      _busy = false;
      _done = done;
      _error = failure == null ? null : peopleError(l10n, failure.code);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final done = _done;
    if (done != null) return _result(context, done);

    final projects = _projects();
    if (_projectId == null || !projects.any((p) => p.id == _projectId)) {
      final scoped = ref.read(scopeProvider).projectId;
      _projectId = projects.any((p) => p.id == scoped)
          ? scoped
          : projects.firstOrNull?.id;
      if (_mode == InviteMode.existing) _loadCandidates();
    }
    final roles = grantableRoles(widget.me);
    final existing = _mode == InviteMode.existing;

    return AlertDialog(
      scrollable: true,
      title: Text(existing ? l10n.inviteExistingTitle : l10n.inviteTitle),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: PulseSpace.s4,
            children: [
              if (!existing) ..._newPersonFields(context),
              DropdownButtonFormField<String>(
                key: const Key('inviteProject'),
                initialValue: _projectId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.inviteProjectLabel),
                items: [
                  for (final p in projects)
                    DropdownMenuItem(value: p.id, child: Text(p.name)),
                ],
                onChanged: _busy
                    ? null
                    : (id) => setState(() {
                        _projectId = id;
                        if (existing) _loadCandidates();
                      }),
              ),
              if (existing) _candidateList(context),
              _label(l10n.inviteRoleLabel),
              Wrap(
                spacing: PulseSpace.s2,
                children: [
                  for (final r in roles)
                    ChoiceChip(
                      key: Key('inviteRole-${r.param}'),
                      label: Text(roleName(l10n, r)),
                      selected: _role == r,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _role = r),
                    ),
                ],
              ),
              if (_error case final e?) DialogError(e),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: Key(existing ? 'inviteNew' : 'inviteExisting'),
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _error = null;
                          _mode = existing
                              ? InviteMode.staff
                              : InviteMode.existing;
                          if (_mode == InviteMode.existing) {
                            _loadCandidates();
                          }
                        }),
                  child: Text(
                    existing ? l10n.inviteNewLink : l10n.inviteExistingLink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('dialogCancel'),
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.dialogCancel),
        ),
        FilledButton(
          key: const Key('inviteSubmit'),
          onPressed: _busy || _projectId == null
              ? null
              : () => unawaited(_submit()),
          child: _busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(existing ? l10n.inviteAdd : l10n.inviteSubmit),
        ),
      ],
    );
  }

  Widget _label(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: PulseColors.inkMuted,
    ),
  );

  List<Widget> _newPersonFields(BuildContext context) {
    final l10n = context.l10n;
    final staff = _mode == InviteMode.staff;
    return [
      TextFormField(
        key: const Key('inviteName'),
        controller: _name,
        enabled: !_busy,
        maxLength: 100,
        decoration: InputDecoration(
          labelText: l10n.inviteNameLabel,
          counterText: '',
        ),
        validator: (v) => (v ?? '').trim().isEmpty ? l10n.fieldRequired : null,
      ),
      _label(l10n.inviteHowLabel),
      _ModeTile(
        key: const Key('inviteModeStaff'),
        title: l10n.inviteModeStaff,
        help: l10n.inviteModeStaffHelp,
        selected: staff,
        onTap: _busy ? null : () => setState(() => _mode = InviteMode.staff),
      ),
      _ModeTile(
        key: const Key('inviteModeEmail'),
        title: l10n.inviteModeEmail,
        help: l10n.inviteModeEmailHelp,
        selected: !staff,
        onTap: _busy ? null : () => setState(() => _mode = InviteMode.email),
      ),
      if (staff)
        TextFormField(
          key: const Key('inviteStaffId'),
          controller: _staffId,
          enabled: !_busy,
          decoration: InputDecoration(
            labelText: l10n.inviteStaffIdLabel,
            hintText: l10n.inviteStaffIdHint,
          ),
          validator: (v) {
            final s = (v ?? '').trim();
            if (s.isEmpty) return l10n.fieldRequired;
            return _staffIdPattern.hasMatch(s)
                ? null
                : l10n.inviteStaffIdInvalid;
          },
        )
      else
        TextFormField(
          key: const Key('inviteEmail'),
          controller: _email,
          enabled: !_busy,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(labelText: l10n.inviteEmailLabel),
          validator: (v) {
            final s = (v ?? '').trim();
            if (s.isEmpty) return l10n.fieldRequired;
            return _emailPattern.hasMatch(s) ? null : l10n.inviteEmailInvalid;
          },
        ),
    ];
  }

  Widget _candidateList(BuildContext context) {
    final l10n = context.l10n;
    return FutureBuilder(
      future: _candidates,
      builder: (context, snap) => switch (snap.data) {
        null when snap.connectionState != ConnectionState.done => const Center(
          child: CircularProgressIndicator(),
        ),
        null => const SizedBox.shrink(),
        Err(:final failure) => DialogError(peopleError(l10n, failure.code)),
        Ok(value: final list) when list.isEmpty => Text(
          l10n.inviteNoCandidates,
          style: const TextStyle(color: PulseColors.inkMuted),
        ),
        // The dialog scrolls; a list view can't sit in its intrinsic
        // sizing.
        Ok(value: final list) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: PulseSpace.s2,
          children: [
            for (final c in list)
              _ModeTile(
                key: Key('candidate-${c.userId}'),
                title: c.displayName,
                help: c.staffId == null ? null : l10n.peopleStaffId(c.staffId!),
                selected: _picked?.userId == c.userId,
                onTap: _busy
                    ? null
                    : () => setState(() {
                        _picked = c;
                        _error = null;
                      }),
              ),
          ],
        ),
      },
    );
  }

  Widget _result(BuildContext context, _Done done) {
    final l10n = context.l10n;
    final staffId = _mode == InviteMode.staff ? _staffId.text.trim() : null;
    return AlertDialog(
      scrollable: true,
      title: Text(done.title),
      content: SizedBox(
        width: 480,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: PulseSpace.s3,
          children: [
            if (done.body case final b?) Text(b),
            if (staffId != null)
              SelectableText(
                l10n.peopleStaffId(staffId),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            if (done.password case final pw?) TempPasswordBox(password: pw),
            Text(
              l10n.createdCode(done.code),
              style: const TextStyle(color: PulseColors.inkMuted),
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
}

/// A selectable option with a title and a line of help.
class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.title,
    required this.selected,
    required this.onTap,
    this.help,
    super.key,
  });

  final String title;
  final String? help;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PulseRadius.md),
        child: Container(
          constraints: const BoxConstraints(minHeight: kMinTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: PulseSpace.s3,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: selected ? PulseColors.surfaceSelected : null,
            border: Border.all(
              color: selected ? PulseColors.pulseGreen : PulseColors.line,
            ),
            borderRadius: BorderRadius.circular(PulseRadius.md),
          ),
          child: Row(
            spacing: PulseSpace.s3,
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 20,
                color: selected ? PulseColors.pulseGreen : PulseColors.inkMuted,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (help case final h?)
                      Text(
                        h,
                        style: const TextStyle(
                          fontSize: 12,
                          color: PulseColors.inkMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
