import 'package:test/test.dart';

import 'db.dart';

const _tables = [
  'organisations',
  'projects',
  'profiles',
  'project_members',
  'zones',
  'trees',
  'tree_photos',
  'qc_results',
  'reviews',
  'species_checks',
  'species_list',
  'devices',
  'audit_log',
  'tree_review_state',
];

void main() {
  group('schema', skip: dbMissing, () {
    tearDownAll(closeDb);

    test('schema_has_tables', () async {
      final missing = await asPostgres((tx) async {
        final result = <String>[];
        for (final name in _tables) {
          final row = await tx.execute(
            Sql.named('select to_regclass(@name)::text'),
            parameters: {'name': 'public.$name'},
          );
          if (row.first.first == null) result.add(name);
        }
        return result;
      });
      expect(missing, isEmpty);
    });

    test('tag_unique_per_project', () async {
      await expectLater(
        asPostgres((tx) async {
          await seedFixture(tx);
          await insertTree(
            tx,
            id: '50000000-0000-4000-8000-0000000000ff',
            projectId: projectA,
            collectorId: userA,
            tag: tagUserA,
          );
        }),
        throwsA(isA<ServerException>().having((e) => e.code, 'code', '23505')),
      );
    });

    test('same_tag_allowed_in_other_project', () async {
      final count = await asPostgres((tx) async {
        await seedFixture(tx);
        await insertTree(
          tx,
          id: '50000000-0000-4000-8000-0000000000fe',
          projectId: projectB,
          collectorId: userB,
          tag: tagUserA,
        );
        final rows = await tx.execute(
          Sql.named('select count(*) from public.trees where tag = @tag'),
          parameters: {'tag': tagUserA},
        );
        return rows.first.first;
      });
      expect(count, 2);
    });

    test('tree_without_review_is_new', () async {
      final state = await asPostgres((tx) async {
        await seedFixture(tx);
        final rows = await tx.execute(
          Sql.named(
            'select state from public.tree_review_state '
            'where tree_id = @id:uuid',
          ),
          parameters: {'id': treeUserA},
        );
        return rows.first.first;
      });
      expect(state, 'new');
    });

    test('latest_review_wins', () async {
      final state = await asPostgres((tx) async {
        await seedFixture(tx);
        await tx.execute(
          Sql.named('''
            insert into public.reviews (tree_id, state, reviewer_id, at)
            values (@t:uuid, 'approved', @r:uuid, now() - interval '1 hour'),
                   (@t:uuid, 'resubmitted', null, now())'''),
          parameters: {'t': treeUserA, 'r': adminA},
        );
        final rows = await tx.execute(
          Sql.named(
            'select state from public.tree_review_state '
            'where tree_id = @id:uuid',
          ),
          parameters: {'id': treeUserA},
        );
        return rows.first.first;
      });
      expect(state, 'resubmitted');
    });

    test('collector_code_must_be_2_to_4_uppercase_letters', () async {
      await expectLater(
        asPostgres((tx) async {
          await seedFixture(tx);
          await tx.execute(
            Sql.named('''
              insert into public.project_members
                (project_id, user_id, role, collector_code)
              values (@p:uuid, @u:uuid, 'user', 'ab1')'''),
            parameters: {'p': projectB, 'u': userA},
          );
        }),
        throwsA(isA<ServerException>().having((e) => e.code, 'code', '23514')),
      );
    });

    test('as_user_sets_role_and_claims', () async {
      final row = await asUser(userA, (tx) async {
        final rows = await tx.execute(
          'select current_user::text, '
          "current_setting('request.jwt.claims', true)::jsonb ->> 'sub'",
        );
        return rows.first;
      });
      expect(row, ['authenticated', userA]);
    });
  });
}
