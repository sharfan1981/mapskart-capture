import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/core/router.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';

/// The M1 screens the sidebar links to. The canvas's later items
/// (Projects, Sync & devices, Reports, Settings...) come with their
/// milestone.
enum NavDest { overview, records, reviewQueue, myFixes, people }

/// One sidebar link: a path and, for the filtered records views, the
/// `status` URL query.
class NavItem {
  const NavItem(this.dest, this.path, {this.status});

  final NavDest dest;
  final String path;
  final String? status;

  String label(AppLocalizations l10n) => switch (dest) {
    NavDest.overview => l10n.navOverview,
    NavDest.records => l10n.navRecords,
    NavDest.reviewQueue => l10n.navReviewQueue,
    NavDest.myFixes => l10n.navMyFixes,
    NavDest.people => l10n.navPeople,
  };

  /// Where the link goes, keeping the current [scope].
  Uri location(ProjectScope scope) =>
      Uri(path: path, queryParameters: {'p': scope.param, 'status': ?status});

  /// True when [uri] shows this item's screen (ignoring which item wins
  /// when several match; see [activeNavItem]).
  bool matches(Uri uri) {
    final onPath = path == Routes.home
        ? uri.path == Routes.home
        : uri.path == path || uri.path.startsWith('$path/');
    return onPath &&
        (status == null || uri.queryParameters['status'] == status);
  }
}

const _overview = NavItem(NavDest.overview, Routes.home);
const _records = NavItem(NavDest.records, Routes.trees);

/// The sidebar for [role]. Admins and Super Admins get the review queue
/// and people; Users get their own fixes.
List<NavItem> navItemsFor(Role role) => switch (role) {
  Role.superAdmin || Role.admin => const [
    _overview,
    _records,
    NavItem(NavDest.reviewQueue, Routes.trees, status: waitingParam),
    NavItem(NavDest.people, Routes.people),
  ],
  Role.user => [
    _overview,
    _records,
    NavItem(NavDest.myFixes, Routes.trees, status: TreeStatus.sentBack.param),
  ],
};

/// The item to highlight for [uri]: the most specific match.
NavItem? activeNavItem(List<NavItem> items, Uri uri) {
  NavItem? best;
  for (final item in items) {
    if (!item.matches(uri)) continue;
    if (best == null || (best.status == null && item.status != null)) {
      best = item;
    }
  }
  return best;
}
