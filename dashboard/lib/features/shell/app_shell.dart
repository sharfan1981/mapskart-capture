import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_core/mapskart_core.dart' hide TreeStatus;
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/core/router.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';
import 'package:mapskart_dashboard/features/shell/nav_items.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:mapskart_dashboard/features/trees/trees_providers.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The frame around every signed-in screen: the sidebar (brand, scope
/// picker, role-aware nav, the person) and a top bar with sign out.
class AppShell extends ConsumerWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Sidebar(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _TopBar(),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar();

  static const width = 248.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final role = ref.watch(roleProvider);
    final scope = ref.watch(scopeProvider);
    final uri = ref.watch(locationProvider);
    final items = navItemsFor(role);
    final active = activeNavItem(items, uri);
    final counts = switch (ref.watch(statusCountsProvider).value) {
      Ok(:final value) => value,
      _ => const <TreeStatus, int>{},
    };
    int? badge(NavDest d) => switch (d) {
      NavDest.reviewQueue =>
        (counts[TreeStatus.isNew] ?? 0) + (counts[TreeStatus.qcFlag] ?? 0),
      NavDest.myFixes => counts[TreeStatus.sentBack],
      _ => null,
    };
    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: PulseColors.surfaceRaised,
        border: Border(right: BorderSide(color: PulseColors.line)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: PulseSpace.s4,
        vertical: PulseSpace.s5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PulseSpace.s5,
        children: [
          _Brand(l10n: l10n),
          const _ScopePicker(),
          Expanded(
            child: Semantics(
              label: l10n.navMain,
              container: true,
              child: ListView(
                children: [
                  for (final item in items)
                    _NavLink(
                      label: item.label(l10n),
                      active: identical(item, active),
                      badge: badge(item.dest),
                      onTap: () => context.go(item.location(scope).toString()),
                    ),
                ],
              ),
            ),
          ),
          const _Person(),
        ],
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        spacing: 10,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: PulseColors.fieldGreen,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: PulseColors.pulseGreen, width: 2),
            ),
            child: const Icon(Icons.park, size: 20, color: PulseColors.ink),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.brandName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.brandTagline,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: PulseColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Scope" (Super Admin: All projects + every project) or "Project" (the
/// person's memberships). Picking one puts it in the URL as `?p=`.
class _ScopePicker extends ConsumerWidget {
  const _ScopePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final me = ref.watch(meProvider);
    final scope = ref.watch(scopeProvider);
    final isSuper = me?.isSuperAdmin ?? false;
    final projects = ref.watch(scopeChoicesProvider).value ?? const [];
    final options = [
      if (isSuper) (AllProjects.allParam, l10n.scopeAllProjects),
      for (final ProjectRef p in projects) (p.id, p.name),
    ];
    final value = options.any((o) => o.$1 == scope.param) ? scope.param : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(
          isSuper ? l10n.scopeLabelAll : l10n.scopeLabelProject,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: PulseColors.inkMuted,
          ),
        ),
        Container(
          height: kMinTouchTarget,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: PulseColors.surface,
            border: Border.all(color: PulseColors.line),
            borderRadius: BorderRadius.circular(10),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              key: const Key('scopePicker'),
              value: value,
              isExpanded: true,
              dropdownColor: PulseColors.surfaceRaised,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: PulseColors.ink,
                fontFamily: kPulseFontFamily,
              ),
              items: [
                for (final (id, name) in options)
                  DropdownMenuItem(
                    value: id,
                    child: Text(name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (id) {
                if (id == null) return;
                final uri = ref.read(locationProvider);
                // A tree page belongs to its project: go back to the list.
                final path = uri.path.startsWith('${Routes.trees}/')
                    ? Routes.trees
                    : uri.path;
                context.go(
                  withQuery(uri.replace(path: path), {'p': id}).toString(),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({
    required this.label,
    required this.active,
    required this.badge,
    required this.onTap,
  });

  final String label;
  final bool active;
  final int? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badge = this.badge;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Semantics(
        selected: active,
        child: Material(
          color: active ? PulseColors.surfaceSelected : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: kMinTouchTarget,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: active
                              ? PulseColors.pulseGreen
                              : PulseColors.ink,
                        ),
                      ),
                    ),
                    if (badge != null && badge > 0)
                      Container(
                        constraints: const BoxConstraints(minWidth: 22),
                        height: 22,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: PulseColors.warning,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Text(
                          '$badge',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: PulseColors.onGreen,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The signed-in person at the foot of the sidebar: initials, name and
/// role in the current scope.
class _Person extends ConsumerWidget {
  const _Person();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final me = ref.watch(meProvider);
    if (me == null) return const SizedBox.shrink();
    final scope = ref.watch(scopeProvider);
    final role = switch (ref.watch(roleProvider)) {
      Role.superAdmin => l10n.roleSuperAdmin,
      Role.admin => l10n.roleAdmin,
      Role.user => l10n.roleUser,
    };
    final project = _projectName(me, scope);
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: PulseColors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: PulseSpace.s4),
        child: Row(
          spacing: 10,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: PulseColors.fieldGreen,
                shape: BoxShape.circle,
              ),
              child: Text(
                initialsOf(me.displayName),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    me.displayName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    project == null ? role : l10n.roleInScope(role, project),
                    overflow: TextOverflow.ellipsis,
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
    );
  }

  static String? _projectName(Me me, ProjectScope scope) {
    for (final m in me.memberships) {
      if (m.projectId == scope.projectId) return m.projectName;
    }
    return null;
  }
}

/// Up to two initials from [name], upper case.
String initialsOf(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words.take(2).map((w) => w.characters.first.toUpperCase()).join();
}

class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: PulseSpace.s8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: PulseColors.line)),
      ),
      child: Row(
        children: [
          const Spacer(),
          TextButton.icon(
            key: const Key('signOut'),
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout, size: 18),
            label: Text(l10n.signOut),
          ),
        ],
      ),
    );
  }
}
