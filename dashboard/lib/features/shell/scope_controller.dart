import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_dashboard/core/router.dart';
import 'package:mapskart_dashboard/features/auth/auth_api.dart';
import 'package:mapskart_dashboard/features/auth/auth_controller.dart';

/// Which projects the dashboard shows: every project (Super Admin only)
/// or one.
@immutable
sealed class ProjectScope {
  const ProjectScope();

  const factory ProjectScope.project(String id) = OneProject;

  static const all = AllProjects();

  /// The project id, or null for [all].
  String? get projectId;

  /// The value of the `p` URL query.
  String get param;
}

class AllProjects extends ProjectScope {
  const AllProjects();

  @override
  String? get projectId => null;

  @override
  String get param => allParam;

  static const allParam = 'all';

  @override
  bool operator ==(Object other) => other is AllProjects;

  @override
  int get hashCode => (AllProjects).hashCode;
}

class OneProject extends ProjectScope {
  const OneProject(this.id);
  final String id;

  @override
  String? get projectId => id;

  @override
  String get param => id;

  @override
  bool operator ==(Object other) => other is OneProject && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// The person's role in the current scope. `all` counts as Super Admin.
enum Role { superAdmin, admin, user }

/// The scope for the `p` URL query [param]. With no valid [param]: the
/// first membership, or `all` for a Super Admin. Only a Super Admin may
/// pick `all` or a project they aren't a member of.
ProjectScope resolveScope(Me me, String? param) {
  if (me.isSuperAdmin) {
    return param == null || param.isEmpty || param == AllProjects.allParam
        ? ProjectScope.all
        : ProjectScope.project(param);
  }
  final ids = [for (final m in me.memberships) m.projectId];
  if (ids.contains(param)) return ProjectScope.project(param!);
  return ids.isEmpty ? ProjectScope.all : ProjectScope.project(ids.first);
}

Role roleIn(Me me, ProjectScope scope) {
  if (me.isSuperAdmin) return Role.superAdmin;
  for (final m in me.memberships) {
    if (m.projectId == scope.projectId) {
      return m.isAdmin ? Role.admin : Role.user;
    }
  }
  return Role.user;
}

/// The signed-in person, or null before the dashboard is ready.
final meProvider = Provider<Me?>(
  (ref) => switch (ref.watch(authControllerProvider).value) {
    Ready(:final me) => me,
    _ => null,
  },
);

/// The signed-in person's id, or null when nobody is signed in. Every
/// provider that holds server data watches it, so what was read for one
/// person is dropped when they sign out or someone else signs in (in the
/// same tab).
final sessionUserIdProvider = Provider<String?>(
  (ref) => ref.watch(meProvider.select((me) => me?.userId)),
);

/// The router's current location, kept in step with every navigation.
final locationProvider = NotifierProvider<LocationController, Uri>(
  LocationController.new,
);

class LocationController extends Notifier<Uri> {
  @override
  Uri build() {
    final delegate = ref.watch(routerProvider).routerDelegate;
    void update() {
      final uri = delegate.currentConfiguration.uri;
      if (uri != state) state = uri;
    }

    delegate.addListener(update);
    ref.onDispose(() => delegate.removeListener(update));
    return delegate.currentConfiguration.uri;
  }
}

/// The current scope, from the `p` URL query (see [resolveScope]).
final scopeProvider = Provider<ProjectScope>((ref) {
  final me = ref.watch(meProvider);
  final param = ref.watch(
    locationProvider.select((uri) => uri.queryParameters['p']),
  );
  return me == null ? ProjectScope.all : resolveScope(me, param);
});

/// The person's role in the current scope.
final roleProvider = Provider<Role>((ref) {
  final me = ref.watch(meProvider);
  return me == null ? Role.user : roleIn(me, ref.watch(scopeProvider));
});

/// [uri] with the query values in [changes] set, or removed when null.
Uri withQuery(Uri uri, Map<String, String?> changes) {
  final query = Map<String, String>.of(uri.queryParameters);
  for (final MapEntry(:key, :value) in changes.entries) {
    if (value == null) {
      query.remove(key);
    } else {
      query[key] = value;
    }
  }
  return Uri(path: uri.path, queryParameters: query.isEmpty ? null : query);
}
