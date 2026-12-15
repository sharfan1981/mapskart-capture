import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/overview/overview_screen.dart'
    show syncedAgo;
import 'package:mapskart_dashboard/features/people/invite_dialog.dart';
import 'package:mapskart_dashboard/features/people/people_api.dart';
import 'package:mapskart_dashboard/features/people/people_common.dart';
import 'package:mapskart_dashboard/features/people/people_providers.dart';
import 'package:mapskart_dashboard/features/people/person_dialog.dart';
import 'package:mapskart_dashboard/features/people/role_matrix.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The role filter chips.
enum PeopleFilter { all, superAdmin, admin, user }

extension on PeopleFilter {
  String get key => switch (this) {
    PeopleFilter.all => 'all',
    PeopleFilter.superAdmin => 'super',
    PeopleFilter.admin => 'admin',
    PeopleFilter.user => 'user',
  };
}

/// Whether [p] shows under [filter]. A person with several roles shows
/// under each.
bool matchesFilter(Person p, PeopleFilter filter) => switch (filter) {
  PeopleFilter.all => true,
  PeopleFilter.superAdmin => p.isSuperAdmin,
  PeopleFilter.admin => p.isAdminSomewhere,
  PeopleFilter.user => p.isUserSomewhere,
};

/// Screen 5: Users & access. Admins manage the Users of their projects;
/// Super Admins manage everyone and appoint Admins. Users never see it.
class PeopleScreen extends ConsumerStatefulWidget {
  const PeopleScreen({super.key});

  @override
  ConsumerState<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends ConsumerState<PeopleScreen> {
  PeopleFilter _filter = PeopleFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final me = ref.watch(meProvider);
    final role = ref.watch(roleProvider);
    if (me == null || role == Role.user) {
      return Center(
        child: Text(
          l10n.peopleNotForYou,
          style: const TextStyle(color: PulseColors.inkMuted),
        ),
      );
    }
    final scope = ref.watch(scopeProvider);
    final async = ref.watch(peopleProvider(scope));
    final people = switch (async.value) {
      Ok(:final value) => value,
      _ => const <Person>[],
    };
    int count(PeopleFilter f) =>
        people.where((p) => matchesFilter(p, f)).length;
    String chipLabel(PeopleFilter f) => switch (f) {
      PeopleFilter.all => l10n.peopleChipEveryone(count(f)),
      PeopleFilter.superAdmin => l10n.peopleChipSuperAdmins(count(f)),
      PeopleFilter.admin => l10n.peopleChipAdmins(count(f)),
      PeopleFilter.user => l10n.peopleChipUsers(count(f)),
    };

    return SingleChildScrollView(
      key: const Key('peopleScreen'),
      padding: const EdgeInsets.fromLTRB(
        PulseSpace.s8,
        PulseSpace.s6,
        PulseSpace.s8,
        40,
      ),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: PulseSpace.s5,
            children: [
              _Header(onInvite: () => unawaited(showInviteDialog(context, me))),
              Wrap(
                spacing: PulseSpace.s2,
                runSpacing: PulseSpace.s2,
                children: [
                  for (final f in PeopleFilter.values)
                    _Chip(
                      key: Key('peopleChip-${f.key}'),
                      label: chipLabel(f),
                      pressed: _filter == f,
                      onTap: () => setState(() => _filter = f),
                    ),
                ],
              ),
              switch (async.value) {
                null => const Padding(
                  padding: EdgeInsets.all(PulseSpace.s8),
                  child: Center(child: CircularProgressIndicator()),
                ),
                Err(:final failure) => _LoadError(
                  failure: failure,
                  onRetry: () => ref.invalidate(peopleProvider(scope)),
                ),
                Ok() => _PeopleTable(
                  me: me,
                  people: [
                    for (final p in people)
                      if (matchesFilter(p, _filter)) p,
                  ],
                  filtered: _filter != PeopleFilter.all,
                ),
              },
              const RoleMatrix(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onInvite});

  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: PulseSpace.s3,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.peopleTitle,
                  style: const TextStyle(
                    fontSize: 28,
                    height: 36 / 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                l10n.peopleSubtitle,
                style: const TextStyle(
                  fontSize: 14,
                  color: PulseColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
        FilledButton(
          key: const Key('invitePeople'),
          onPressed: onInvite,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, kMinTouchTarget),
            backgroundColor: PulseColors.pulseGreen,
            foregroundColor: PulseColors.onGreen,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PulseRadius.md),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: Text(l10n.peopleInvite),
        ),
      ],
    );
  }
}

/// The people table: person, projects and role, last active, status and
/// Edit (only where [me] may edit).
class _PeopleTable extends StatelessWidget {
  const _PeopleTable({
    required this.me,
    required this.people,
    required this.filtered,
  });

  final Me me;
  final List<Person> people;
  final bool filtered;

  static const _actionsWidth = 88.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const head = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: PulseColors.inkMuted,
    );
    Widget headCell(String text, int flex) => Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(text, style: head),
      ),
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: PulseColors.surfaceRaised,
        border: Border.all(color: PulseColors.line),
        borderRadius: BorderRadius.circular(PulseRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: PulseColors.line)),
            ),
            child: Row(
              children: [
                headCell(l10n.peopleColPerson, 26),
                headCell(l10n.peopleColRoles, 38),
                headCell(l10n.peopleColLastActive, 14),
                headCell(l10n.peopleColStatus, 12),
                SizedBox(
                  width: _actionsWidth,
                  child: Semantics(
                    label: l10n.peopleColActions,
                    child: const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
          if (people.isEmpty)
            Padding(
              padding: const EdgeInsets.all(PulseSpace.s6),
              child: Text(
                filtered ? l10n.peopleEmptyFilter : l10n.peopleEmpty,
                textAlign: TextAlign.center,
                style: const TextStyle(color: PulseColors.inkMuted),
              ),
            ),
          for (final (i, p) in people.indexed)
            _PersonRow(
              key: Key('person-${p.userId}'),
              me: me,
              person: p,
              last: i == people.length - 1,
            ),
        ],
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.me,
    required this.person,
    required this.last,
    super.key,
  });

  final Me me;
  final Person person;
  final bool last;

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((s) => s.isEmpty);
    return parts.take(2).map((s) => s.characters.first.toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = person;
    final subline =
        p.email ?? (p.staffId == null ? null : l10n.peopleStaffId(p.staffId!));
    final lastActive = p.lastActive == null
        ? l10n.noValue
        : syncedAgo(l10n, p.lastActive, DateTime.now());
    Widget cell(int flex, Widget child) => Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: child,
      ),
    );
    return Container(
      decoration: last
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: PulseColors.line)),
            ),
      child: Row(
        children: [
          cell(
            26,
            Row(
              spacing: 10,
              children: [
                ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 17,
                    backgroundColor: PulseColors.fieldGreen,
                    foregroundColor: PulseColors.ink,
                    child: Text(
                      initials(p.displayName),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.displayName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subline != null)
                        Text(
                          subline,
                          style: const TextStyle(
                            fontSize: 12,
                            color: PulseColors.inkMuted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          cell(
            38,
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (p.isSuperAdmin)
                  _RoleChip(
                    label: l10n.peopleSuperAdminChip,
                    background: PulseColors.pulseGreen,
                    foreground: PulseColors.onGreen,
                  ),
                for (final r in p.roles)
                  _RoleChip(
                    label: l10n.peopleRoleChip(
                      r.projectName,
                      roleName(l10n, r.role),
                    ),
                    background: r.role == MemberRole.admin
                        ? PulseColors.surfaceSelected
                        : _RoleChip.userBackground,
                    foreground: r.role == MemberRole.admin
                        ? PulseColors.pulseGreen
                        : PulseColors.ink,
                  ),
                if (!p.isSuperAdmin && p.roles.isEmpty)
                  Text(
                    l10n.peopleNoProject,
                    style: const TextStyle(
                      fontSize: 12,
                      color: PulseColors.inkMuted,
                    ),
                  ),
              ],
            ),
          ),
          cell(
            14,
            Text(
              lastActive,
              style: const TextStyle(fontSize: 13, color: PulseColors.inkMuted),
            ),
          ),
          cell(
            12,
            Text(
              p.invited ? l10n.peopleStatusInvited : l10n.peopleStatusActive,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.invited ? PulseColors.warning : PulseColors.pulseGreen,
              ),
            ),
          ),
          SizedBox(
            width: _PeopleTable._actionsWidth,
            child: canEditPerson(me, p)
                ? Center(
                    child: OutlinedButton(
                      key: Key('edit-${p.userId}'),
                      onPressed: () =>
                          unawaited(showPersonDialog(context, me, p)),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        foregroundColor: PulseColors.ink,
                        side: const BorderSide(color: PulseColors.line),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: Text(
                        l10n.peopleEdit,
                        semanticsLabel: l10n.peopleEditPerson(p.displayName),
                      ),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  /// The canvas colour of a User role chip.
  static const userBackground = Color(0xFF16302A);

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: foreground,
      ),
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.pressed,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool pressed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: pressed,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          backgroundColor: pressed ? PulseColors.pulseGreen : null,
          foregroundColor: pressed ? PulseColors.onGreen : PulseColors.ink,
          side: BorderSide(
            color: pressed ? PulseColors.pulseGreen : PulseColors.line,
          ),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.failure, required this.onRetry});

  final ApiFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.all(PulseSpace.s6),
      child: Column(
        spacing: PulseSpace.s3,
        children: [
          Text(peopleError(l10n, failure.code), textAlign: TextAlign.center),
          OutlinedButton(onPressed: onRetry, child: Text(l10n.loadRetry)),
        ],
      ),
    );
  }
}
