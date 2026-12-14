// Photo storage: who can read and write objects in the `tree-photos` bucket.
//
// Every test seeds the shared fixture inside `asUser(...)` and acts as one
// role. Objects the role must not reach are added as the owner with
// [_ownerInsertPhoto]; the role's own uploads go straight into
// storage.objects, so the bucket's policies decide.
import 'package:postgres/postgres.dart' show QueryMode;
import 'package:test/test.dart';

import 'db.dart';

/// A tree id that is not in `trees` yet: photos upload before the record.
const _pendingTree = '70000000-0000-4000-8000-000000000001';

final Matcher _deniedRls = throwsA(
  isA<ServerException>().having((e) => e.code, 'code', '42501'),
);

String _path(String project, String tree, [String kind = 'fullTree']) =>
    'projects/$project/trees/$tree/$kind.jpg';

/// Inserts an object row as the connecting (owner) role, then returns to
/// the role the test acts as.
Future<void> _ownerInsertPhoto(
  TxSession tx,
  String name, {
  required String ownerId,
}) async {
  final current = await tx.execute('select current_user');
  final role = current.first.first! as String;
  await tx.execute('reset role');
  await _insertPhoto(tx, name, ownerId: ownerId);
  await tx.execute(
    'set local role "${role.replaceAll('"', '""')}"',
    queryMode: QueryMode.simple,
  );
}

/// Inserts an object row as the current role (RLS applies to clients).
Future<void> _insertPhoto(
  TxSession tx,
  String name, {
  required String ownerId,
}) => tx.execute(
  Sql.named('''
    insert into storage.objects (bucket_id, name, owner_id)
    values ('tree-photos', @name, @owner)'''),
  parameters: {'name': name, 'owner': ownerId},
);

Future<int> _visible(TxSession tx, String name) async {
  final rows = await tx.execute(
    Sql.named('''
      select count(*) from storage.objects
       where bucket_id = 'tree-photos' and name = @name'''),
    parameters: {'name': name},
  );
  return rows.first.first! as int;
}

Future<bool> _call(TxSession tx, String fn, String name) async {
  final rows = await tx.execute(
    Sql.named('select public.$fn(@name)'),
    parameters: {'name': name},
  );
  return rows.first.first! as bool;
}

void main() {
  group('storage', skip: dbMissing, () {
    tearDownAll(closeDb);

    test('user_can_insert_photo_under_own_project', () async {
      final visible = await asUser(userA, (tx) async {
        await seedFixture(tx);
        // Their own tree, and a tree whose record is not pushed yet.
        await _insertPhoto(tx, _path(projectA, treeUserA), ownerId: userA);
        await _insertPhoto(
          tx,
          _path(projectA, _pendingTree, 'trunk'),
          ownerId: userA,
        );
        return [
          await _visible(tx, _path(projectA, treeUserA)),
          await _visible(tx, _path(projectA, _pendingTree, 'trunk')),
        ];
      });
      expect(visible, [1, 1]);
    });

    test('user_cannot_insert_photo_under_other_project', () async {
      // A new tree id under project B, where userA is not a member.
      await expectLater(
        asUser(userA, (tx) async {
          await seedFixture(tx);
          await _insertPhoto(tx, _path(projectB, _pendingTree), ownerId: userA);
        }),
        _deniedRls,
      );
      // userB's tree id, filed under project A: the tree is in project B.
      await expectLater(
        asUser(userA, (tx) async {
          await seedFixture(tx);
          await _insertPhoto(tx, _path(projectA, treeUserB), ownerId: userA);
        }),
        _deniedRls,
      );
    });

    test('user_cannot_read_other_project_photo', () async {
      final result = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _ownerInsertPhoto(tx, _path(projectB, treeUserB), ownerId: userB);
        return (
          await _visible(tx, _path(projectB, treeUserB)),
          await _call(tx, 'can_read_tree_photo', _path(projectB, treeUserB)),
        );
      });
      expect(result, (0, false));
    });

    test('user_cannot_write_photo_under_another_users_existing_tree', () async {
      // adminA's tree is in project A, but it is not userA's.
      await expectLater(
        asUser(userA, (tx) async {
          await seedFixture(tx);
          await _insertPhoto(tx, _path(projectA, treeAdminA), ownerId: userA);
        }),
        _deniedRls,
      );
      // Nor may userA read it.
      final read = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _ownerInsertPhoto(
          tx,
          _path(projectA, treeAdminA),
          ownerId: adminA,
        );
        return await _visible(tx, _path(projectA, treeAdminA));
      });
      expect(read, 0);
    });

    test('admin_can_read_member_photo', () async {
      final result = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        await _ownerInsertPhoto(tx, _path(projectA, treeUserA), ownerId: userA);
        return (
          await _visible(tx, _path(projectA, treeUserA)),
          await _call(tx, 'can_read_tree_photo', _path(projectA, treeUserA)),
        );
      });
      expect(result, (1, true));
    });

    test('malformed_path_is_denied', () async {
      final bad = [
        'projects/not-a-uuid/trees/x/fullTree.jpg',
        '',
        '/',
        '//',
        'fullTree.jpg',
        'projects/$projectA/trees/$treeUserA',
        'projects/$projectA/trees/$treeUserA/selfie.jpg',
        'projects/$projectA/trees/$treeUserA/fullTree.png',
        'projects/$projectA/trees/$treeUserA/extra/fullTree.jpg',
        'projects/$projectA/zones/$treeUserA/fullTree.jpg',
        'other/$projectA/trees/$treeUserA/fullTree.jpg',
        'projects/$projectA/trees/../fullTree.jpg',
        "projects/$projectA'/trees/$treeUserA/fullTree.jpg",
        // Upper-case uuids: sync_push never references such a path.
        'projects/${projectA.toUpperCase()}/trees/$treeUserA/fullTree.jpg',
        'projects/$projectA/trees/${treeUserA.toUpperCase()}/fullTree.jpg',
      ];
      final results = await asUser(userA, (tx) async {
        await seedFixture(tx);
        return [
          for (final name in bad) ...[
            await _call(tx, 'can_read_tree_photo', name),
            await _call(tx, 'can_write_tree_photo', name),
          ],
        ];
      });
      expect(results, everyElement(isFalse));
      expect(results, hasLength(bad.length * 2));
    });
  });
}
