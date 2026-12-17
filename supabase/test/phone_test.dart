// Phone sign-in server additions: the password-change trigger and the
// my_tag_high_water RPC.
import 'package:test/test.dart';

import 'db.dart';

Future<bool> _mustChange(TxSession tx, String user) async {
  final rows = await tx.execute(
    Sql.named(
      'select must_change_password from public.profiles where id = @u:uuid',
    ),
    parameters: {'u': user},
  );
  return rows.single.first! as bool;
}

/// Inserts an extra tree as the owner, then returns to the calling user.
Future<void> _addTree(
  TxSession tx, {
  required String id,
  required String project,
  required String collector,
  required String tag,
}) async {
  await tx.execute('reset role');
  await insertTree(
    tx,
    id: id,
    projectId: project,
    collectorId: collector,
    tag: tag,
  );
  await tx.execute('set local role authenticated');
}

Future<int> _highWater(TxSession tx, String project) async {
  final rows = await tx.execute(
    Sql.named('select public.my_tag_high_water(@p:uuid)'),
    parameters: {'p': project},
  );
  return rows.single.first! as int;
}

String _id(int n) =>
    '60000000-0000-4000-8000-${n.toRadixString(16).padLeft(12, '0')}';

void main() {
  group('phone server additions', skip: dbMissing, () {
    tearDownAll(closeDb);

    test('password_change_clears_must_change_password', () async {
      final flags = await asPostgres((tx) async {
        await seedFixture(tx);
        final before = await _mustChange(tx, userA);
        await tx.execute(
          Sql.named('''
            update auth.users
               set encrypted_password =
                     extensions.crypt('n3w-pass', extensions.gen_salt('bf'))
             where id = @u:uuid'''),
          parameters: {'u': userA},
        );
        return (
          before: before,
          after: await _mustChange(tx, userA),
          other: await _mustChange(tx, userB),
        );
      });
      expect(flags.before, isTrue);
      expect(flags.after, isFalse);
      // Another user's flag is untouched.
      expect(flags.other, isTrue);
    });

    test('other_auth_updates_keep_must_change_password', () async {
      final after = await asPostgres((tx) async {
        await seedFixture(tx);
        await tx.execute(
          Sql.named('''
            update auth.users
               set raw_user_meta_data = '{"note":"x"}'::jsonb
             where id = @u:uuid'''),
          parameters: {'u': userA},
        );
        return await _mustChange(tx, userA);
      });
      expect(after, isTrue);
    });

    test('tag_high_water_is_max_of_own_tags', () async {
      final value = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _addTree(
          tx,
          id: _id(1),
          project: projectA,
          collector: userA,
          tag: 'T-AR-00003',
        );
        await _addTree(
          tx,
          id: _id(2),
          project: projectA,
          collector: userA,
          tag: 'T-AR-00012',
        );
        return await _highWater(tx, projectA);
      });
      expect(value, 12);
    });

    test('tag_high_water_ignores_other_collectors_and_typed_tags', () async {
      final value = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _addTree(
          tx,
          id: _id(1),
          project: projectA,
          collector: userA,
          tag: 'T-AR-00012',
        );
        await _addTree(
          tx,
          id: _id(2),
          project: projectA,
          collector: adminA,
          tag: 'T-BK-00090',
        );
        await _addTree(
          tx,
          id: _id(3),
          project: projectA,
          collector: userA,
          tag: 'OAK-7',
        );
        // Own prefix, but not digits only.
        await _addTree(
          tx,
          id: _id(4),
          project: projectA,
          collector: userA,
          tag: 'T-AR-00099x',
        );
        return await _highWater(tx, projectA);
      });
      expect(value, 12);
    });

    test('tag_high_water_zero_without_trees', () async {
      final value = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await tx.execute('reset role');
        await tx.execute(
          Sql.named('delete from public.trees where id = @t:uuid'),
          parameters: {'t': treeUserA},
        );
        await tx.execute('set local role authenticated');
        return await _highWater(tx, projectA);
      });
      expect(value, 0);
    });

    test('tag_high_water_zero_for_non_member', () async {
      final value = await asUser(userA, (tx) async {
        await seedFixture(tx);
        return await _highWater(tx, projectB);
      });
      expect(value, 0);
    });
  });
}
