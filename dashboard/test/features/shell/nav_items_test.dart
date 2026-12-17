import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_dashboard/features/shell/nav_items.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';

void main() {
  test('nav_items_by_role', () {
    List<NavDest> dests(Role r) => [for (final i in navItemsFor(r)) i.dest];
    const admin = [
      NavDest.overview,
      NavDest.records,
      NavDest.reviewQueue,
      NavDest.people,
    ];
    expect(dests(Role.superAdmin), admin);
    expect(dests(Role.admin), admin);
    expect(dests(Role.user), [
      NavDest.overview,
      NavDest.records,
      NavDest.myFixes,
    ]);
  });

  test('review_queue_and_my_fixes_open_filtered_records', () {
    NavItem item(Role r, NavDest d) =>
        navItemsFor(r).firstWhere((i) => i.dest == d);
    final queue = item(Role.admin, NavDest.reviewQueue);
    expect(queue.path, '/trees');
    expect(queue.status, 'waiting');
    final fixes = item(Role.user, NavDest.myFixes);
    expect(fixes.path, '/trees');
    expect(fixes.status, 'sent_back');
    expect(item(Role.user, NavDest.records).status, isNull);
  });
}
