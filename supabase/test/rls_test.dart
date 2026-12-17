// Row-level security: who can read and write what.
//
// Every test seeds the shared fixture inside `asUser(...)` and acts as one
// role. Rows the role must not see are added as the owner with [_asOwner].
import 'package:postgres/postgres.dart' show QueryMode;
import 'package:test/test.dart';

import 'db.dart';

/// Every public table and view; anon must see none of their rows.
const _relations = [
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

const _zoneB = '40000000-0000-4000-8000-00000000000b';

// A second organisation, with one project and one user, for R8.
const _orgO2 = '10000000-0000-4000-8000-000000000002';
const _projectC = '20000000-0000-4000-8000-00000000000c';
const _userC = '30000000-0000-4000-8000-0000000000c1';

final Matcher _deniedRls = throwsA(
  isA<ServerException>().having((e) => e.code, 'code', '42501'),
);

/// Runs [sql] as the connecting (owner) role inside [tx], then returns to
/// the role the test acts as. The JWT claims are left untouched.
Future<void> _asOwner(TxSession tx, String sql) async {
  final current = await tx.execute('select current_user');
  final role = current.first.first! as String;
  await tx.execute('reset role');
  await tx.execute(sql, queryMode: QueryMode.simple);
  await tx.execute('set local role "${role.replaceAll('"', '""')}"');
}

/// Adds rows in project B that userA and adminA must never reach: a zone,
/// a photo, a QC result and a review on userB's tree.
Future<void> _seedProjectBExtras(TxSession tx) => _asOwner(tx, '''
  insert into public.zones (id, project_id, name) values
    ('$_zoneB', '$projectB', 'Zone B');
  insert into public.tree_photos (tree_id, kind, storage_path) values
    ('$treeUserB', 'fullTree',
     'projects/$projectB/trees/$treeUserB/fullTree.jpg');
  insert into public.qc_results (tree_id, check_name, severity) values
    ('$treeUserB', 'gps_accuracy', 'warn');
  insert into public.reviews (tree_id, state, reviewer_id) values
    ('$treeUserB', 'sent_back', '$superId');
''');

Future<int> _count(TxSession tx, String sql, [Map<String, Object?>? p]) async {
  final rows = await tx.execute(Sql.named(sql), parameters: p);
  return rows.first.first! as int;
}

Future<List<String>> _treeIds(TxSession tx) async {
  final rows = await tx.execute(
    'select id::text from public.trees order by id',
  );
  return [for (final r in rows) r.first! as String];
}

/// Inserts a review naming the tree's current version (as the caller sees
/// it; null when the caller can't see the tree).
Future<void> _insertReview(
  TxSession tx,
  String treeId,
  String reviewer, {
  String state = 'approved',
}) => tx.execute(
  Sql.named('''
    insert into public.reviews (tree_id, state, reviewer_id, tree_updated_at)
    values (@t:uuid, @s, @r:uuid,
            (select t.updated_at from public.trees t where t.id = @t:uuid))'''),
  parameters: {'t': treeId, 's': state, 'r': reviewer},
);

/// The ids from org_candidates(project) as the caller.
Future<List<String>> _candidates(TxSession tx, String project) async {
  final rows = await tx.execute(
    Sql.named(
      'select user_id::text from public.org_candidates(@p:uuid) order by 1',
    ),
    parameters: {'p': project},
  );
  return [for (final r in rows) r.first! as String];
}

Future<void> _insertMember(
  TxSession tx, {
  required String project,
  required String user,
  required String role,
  required String code,
}) => tx.execute(
  Sql.named('''
    insert into public.project_members
      (project_id, user_id, role, collector_code)
    values (@p:uuid, @u:uuid, @role, @code)'''),
  parameters: {'p': project, 'u': user, 'role': role, 'code': code},
);

void main() {
  group('rls', skip: dbMissing, () {
    tearDownAll(closeDb);

    test('user_cannot_read_other_project_trees', () async {
      final counts = await asUser(userA, (tx) async {
        await seedFixture(tx);
        return [
          await _count(
            tx,
            'select count(*) from public.trees where project_id = @p:uuid',
            {'p': projectB},
          ),
          // Guessing the id does not help.
          await _count(
            tx,
            'select count(*) from public.trees where id = @t:uuid',
            {'t': treeUserB},
          ),
          await _count(
            tx,
            'select count(*) from public.tree_review_state '
            'where tree_id = @t:uuid',
            {'t': treeUserB},
          ),
        ];
      });
      expect(counts, [0, 0, 0]);
    });

    test('user_cannot_read_other_project_photos', () async {
      final counts = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _seedProjectBExtras(tx);
        return [
          await _count(
            tx,
            'select count(*) from public.tree_photos where tree_id = @t:uuid',
            {'t': treeUserB},
          ),
          await _count(
            tx,
            'select count(*) from public.qc_results where tree_id = @t:uuid',
            {'t': treeUserB},
          ),
        ];
      });
      expect(counts, [0, 0]);
    });

    test('user_sees_only_own_trees', () async {
      final ids = await asUser(userA, (tx) async {
        await seedFixture(tx);
        return await _treeIds(tx);
      });
      expect(ids, [treeUserA]);
    });

    test('user_cannot_read_other_project_members', () async {
      final count = await asUser(userA, (tx) async {
        await seedFixture(tx);
        return await _count(
          tx,
          'select count(*) from public.project_members '
          'where project_id = @p:uuid',
          {'p': projectB},
        );
      });
      expect(count, 0);
    });

    test('user_cannot_read_other_project_reviews', () async {
      final count = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _seedProjectBExtras(tx);
        return await _count(
          tx,
          'select count(*) from public.reviews where tree_id = @t:uuid',
          {'t': treeUserB},
        );
      });
      expect(count, 0);
    });

    test('user_cannot_read_other_project_zones', () async {
      final counts = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _seedProjectBExtras(tx);
        return [
          await _count(
            tx,
            'select count(*) from public.zones where project_id = @p:uuid',
            {'p': projectB},
          ),
          await _count(
            tx,
            'select count(*) from public.zones where id = @z:uuid',
            {'z': _zoneB},
          ),
          // Their own project's zone stays visible.
          await _count(
            tx,
            'select count(*) from public.zones where id = @z:uuid',
            {'z': zoneA},
          ),
        ];
      });
      expect(counts, [0, 0, 1]);
    });

    test('user_reads_reviews_on_own_trees', () async {
      final count = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _asOwner(tx, '''
          insert into public.reviews (tree_id, state, reviewer_id) values
            ('$treeUserA', 'sent_back', '$adminA'),
            ('$treeAdminA', 'approved', '$adminA');
        ''');
        return await _count(tx, 'select count(*) from public.reviews');
      });
      expect(count, 1);
    });

    test('admin_reads_all_trees_in_own_project', () async {
      final ids = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        return await _treeIds(tx);
      });
      expect(ids, containsAll(<String>[treeUserA, treeAdminA]));
      expect(ids, isNot(contains(treeUserB)));
    });

    test('admin_can_review_own_project', () async {
      final count = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        await _insertReview(tx, treeUserA, adminA);
        return await _count(tx, 'select count(*) from public.reviews');
      }, aal: 'aal2');
      expect(count, 1);
    });

    test('admin_cannot_review_other_project', () async {
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await _insertReview(tx, treeUserB, adminA);
        }, aal: 'aal2'),
        _deniedRls,
      );
    });

    test('admin_cannot_review_as_someone_else', () async {
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await _insertReview(tx, treeUserA, superId);
        }, aal: 'aal2'),
        _deniedRls,
      );
    });

    test('admin_cannot_review_stale_tree_version', () async {
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          // The version the Admin saw, one minute before the current one.
          await tx.execute(
            Sql.named('''
              insert into public.reviews
                (tree_id, state, reviewer_id, tree_updated_at)
              select t.id, 'approved', @r:uuid,
                     t.updated_at - interval '1 minute'
                from public.trees t where t.id = @t:uuid'''),
            parameters: {'t': treeUserA, 'r': adminA},
          );
        }, aal: 'aal2'),
        throwsA(
          isA<ServerException>()
              .having((e) => e.code, 'code', '42501')
              .having((e) => e.message, 'message', 'stale_tree_version'),
        ),
      );
      // Without a version at all: also rejected.
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await tx.execute(
            Sql.named('''
              insert into public.reviews (tree_id, state, reviewer_id)
              values (@t:uuid, 'approved', @r:uuid)'''),
            parameters: {'t': treeUserA, 'r': adminA},
          );
        }, aal: 'aal2'),
        _deniedRls,
      );
    });

    test('review_at_uses_clock_time', () async {
      // now() is the transaction start; the review is inserted later in the
      // same transaction, so a clock_timestamp() default is strictly later.
      final later = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        await _insertReview(tx, treeUserA, adminA);
        final rows = await tx.execute(
          Sql.named(
            'select at > now() from public.reviews where tree_id = @t:uuid',
          ),
          parameters: {'t': treeUserA},
        );
        return rows.single.first;
      }, aal: 'aal2');
      expect(later, isTrue);
    });

    test('user_or_admin_cannot_insert_resubmitted_review', () async {
      for (final who in [userA, adminA]) {
        await expectLater(
          asUser(who, (tx) async {
            await seedFixture(tx);
            await _insertReview(tx, treeUserA, who, state: 'resubmitted');
          }, aal: 'aal2'),
          _deniedRls,
          reason: who,
        );
      }
    });

    test('user_cannot_insert_review', () async {
      await expectLater(
        asUser(userA, (tx) async {
          await seedFixture(tx);
          await _insertReview(tx, treeUserA, userA);
        }),
        _deniedRls,
      );
    });

    test('admin_can_add_user_member_not_admin', () async {
      final count = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        // userB is already a member of pB, in pA's organisation o1 (R8).
        await _insertMember(
          tx,
          project: projectA,
          user: userB,
          role: 'user',
          code: 'NC',
        );
        return await _count(
          tx,
          'select count(*) from public.project_members '
          'where project_id = @p:uuid',
          {'p': projectA},
        );
      }, aal: 'aal2');
      expect(count, 3);

      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await _insertMember(
            tx,
            project: projectA,
            user: userB,
            role: 'admin',
            code: 'NC',
          );
        }, aal: 'aal2'),
        _deniedRls,
      );
    });

    test('admin_lists_org_candidates', () async {
      final ids = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        return await _candidates(tx, projectA);
      });
      // userB is in pB (same organisation) and not in pA; adminA and userA
      // are already in pA.
      expect(ids, [userB]);
    });

    test('user_cannot_list_org_candidates', () async {
      final result = await asUser(userA, (tx) async {
        await seedFixture(tx);
        return (
          await _candidates(tx, projectA),
          // shares_organisation answers nothing for a non-Admin either.
          (await tx.execute(
            Sql.named('select public.shares_organisation(@p:uuid, @u:uuid)'),
            parameters: {'p': projectA, 'u': userB},
          )).single.first,
        );
      });
      expect(result.$1, isEmpty);
      expect(result.$2, isFalse);
    });

    test('admin_cannot_list_candidates_of_other_project', () async {
      final ids = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        return await _candidates(tx, projectB);
      });
      expect(ids, isEmpty);
    });

    test('admin_cannot_add_user_from_other_organisation', () async {
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await _asOwner(tx, '''
            insert into auth.users (id, instance_id, aud, role, email)
            values ('$_userC', '00000000-0000-0000-0000-000000000000',
                    'authenticated', 'authenticated', 'user.c@mapskart.test');
            insert into public.organisations (id, name)
            values ('$_orgO2', 'Org Two');
            insert into public.projects (id, organisation_id, name)
            values ('$_projectC', '$_orgO2', 'Project C');
            insert into public.profiles (id, display_name, staff_id)
            values ('$_userC', 'User C', 'S005');
            insert into public.project_members
              (project_id, user_id, role, collector_code)
            values ('$_projectC', '$_userC', 'user', 'UC');
          ''');
          await _insertMember(
            tx,
            project: projectA,
            user: _userC,
            role: 'user',
            code: 'UC',
          );
        }, aal: 'aal2'),
        _deniedRls,
      );
    });

    test('admin_cannot_backdate_or_forward_date_review', () async {
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await tx.execute(
            Sql.named('''
              insert into public.reviews (tree_id, state, reviewer_id, at)
              values (@t:uuid, 'approved', @r:uuid,
                      '2999-01-01T00:00:00Z'::timestamptz)'''),
            parameters: {'t': treeUserA, 'r': adminA},
          );
        }, aal: 'aal2'),
        _deniedRls,
      );
    });

    test('admin_cannot_add_member_to_other_project', () async {
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await _insertMember(
            tx,
            project: projectB,
            user: userA,
            role: 'user',
            code: 'AR',
          );
        }, aal: 'aal2'),
        _deniedRls,
      );
    });

    test('admin_cannot_write_other_project_zones', () async {
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await tx.execute(
            Sql.named('''
              insert into public.zones (project_id, name)
              values (@p:uuid, 'Sneaky')'''),
            parameters: {'p': projectB},
          );
        }),
        _deniedRls,
      );
    });

    test('super_admin_sees_everything', () async {
      final ids = await asUser(superId, (tx) async {
        await seedFixture(tx);
        return await _treeIds(tx);
      });
      // containsAll, not equals: a live database also holds real trees,
      // which a super admin rightly sees too.
      expect(ids, containsAll(<String>[treeAdminA, treeUserA, treeUserB]));
    });

    test('anon_sees_nothing', () async {
      final counts = await asUser(null, (tx) async {
        await seedFixture(tx);
        await _seedProjectBExtras(tx);
        return {
          for (final name in _relations)
            name: await _count(tx, 'select count(*) from public.$name'),
        };
      });
      expect(counts.values.toSet(), {0}, reason: '$counts');
    });

    // Edge Functions write with the service role. It bypasses RLS but still
    // needs table privileges, which hosted projects no longer grant it by
    // default.
    test('service_role_can_read_and_write_every_table', () async {
      final missing = await asUser(null, (tx) async {
        final out = <String>[];
        for (final name in _relations) {
          for (final p in const ['select', 'insert', 'update', 'delete']) {
            final rows = await tx.execute(
              "select has_table_privilege('service_role', 'public.$name', "
              "'$p')",
            );
            if (rows.first.first != true) out.add('$name:$p');
          }
        }
        return out;
      });
      expect(missing, isEmpty);
    });

    test('user_cannot_write_trees_directly', () async {
      await expectLater(
        asUser(userA, (tx) async {
          await seedFixture(tx);
          await insertTree(
            tx,
            id: '50000000-0000-4000-8000-0000000000fd',
            projectId: projectA,
            collectorId: userA,
            tag: 'T-AR-00099',
          );
        }),
        _deniedRls,
      );
      await expectLater(
        asUser(userA, (tx) async {
          await seedFixture(tx);
          await tx.execute(
            Sql.named(
              'update public.trees set height_m = 99 where id = @t:uuid',
            ),
            parameters: {'t': treeUserA},
          );
        }),
        _deniedRls,
      );
    });

    test('user_can_rename_self_but_not_promote', () async {
      final name = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await tx.execute(
          Sql.named(
            "update public.profiles set display_name = 'Renamed' "
            'where id = @u:uuid',
          ),
          parameters: {'u': userA},
        );
        final rows = await tx.execute(
          Sql.named(
            'select display_name from public.profiles where id = @u:uuid',
          ),
          parameters: {'u': userA},
        );
        return rows.first.first;
      });
      expect(name, 'Renamed');

      await expectLater(
        asUser(userA, (tx) async {
          await seedFixture(tx);
          await tx.execute(
            Sql.named(
              'update public.profiles set is_super_admin = true '
              'where id = @u:uuid',
            ),
            parameters: {'u': userA},
          );
        }),
        _deniedRls,
      );
    });
  });
}
