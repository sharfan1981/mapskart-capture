// Dashboard server additions: 2-step (aal2) on Admin writes, the read
// views tree_rows and zone_shapes, dashboard_overview, Admin species
// checks, collector codes and the audit triggers.
//
// Every test seeds the shared fixture and rolls back. Admin writes pass
// `aal: 'aal2'` unless the test is about the missing 2-step.
import 'package:postgres/postgres.dart' show QueryMode;
import 'package:test/test.dart';

import 'db.dart';

// Trees added by these tests (leading 7).
const _extraTree1 = '70000000-0000-4000-8000-000000000001';
const _extraTree2 = '70000000-0000-4000-8000-000000000002';

final Matcher _denied = throwsA(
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

Future<List<List<Object?>>> _rows(
  TxSession tx,
  String sql, [
  Map<String, Object?>? p,
]) async {
  final result = await tx.execute(Sql.named(sql), parameters: p);
  return [for (final r in result) r.toList()];
}

Future<int> _count(TxSession tx, String sql, [Map<String, Object?>? p]) async {
  final rows = await _rows(tx, sql, p);
  return rows.first.first! as int;
}

/// Inserts a review in the caller's name, naming the tree's current
/// version (as the caller sees it).
Future<void> _review(TxSession tx, String treeId, String state) => tx.execute(
  Sql.named('''
    insert into public.reviews
      (tree_id, state, reviewer_id, tree_updated_at)
    values (@t:uuid, @s, auth.uid(),
            (select t.updated_at from public.trees t where t.id = @t:uuid))'''),
  parameters: {'t': treeId, 's': state},
);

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

Future<void> _speciesCheck(
  TxSession tx,
  String treeId, {
  required String source,
}) => tx.execute(
  Sql.named('''
    insert into public.species_checks (tree_id, source, organs, matches, by)
    values (@t:uuid, @s, array['leaf'], '[]'::jsonb, auth.uid())'''),
  parameters: {'t': treeId, 's': source},
);

Future<Map<String, Object?>> _overview(TxSession tx, String? project) async {
  final rows = await tx.execute(
    Sql.named('select public.dashboard_overview(@p:uuid)'),
    parameters: {'p': project},
  );
  return rows.single.first! as Map<String, Object?>;
}

void main() {
  group('dashboard', skip: dbMissing, () {
    tearDownAll(closeDb);

    test('review_insert_needs_aal2', () async {
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await _review(tx, treeUserA, 'approved');
        }),
        _denied,
      );
      final count = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        await _review(tx, treeUserA, 'approved');
        return await _count(tx, 'select count(*) from public.reviews');
      }, aal: 'aal2');
      expect(count, 1);
    });

    test('member_insert_needs_aal2', () async {
      // userB is in pB, same organisation, so an Admin of pA may add them.
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await _insertMember(
            tx,
            project: projectA,
            user: userB,
            role: 'user',
            code: 'NC',
          );
        }),
        _denied,
      );
      final count = await asUser(adminA, (tx) async {
        await seedFixture(tx);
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
    });

    test('tree_rows_hides_other_projects', () async {
      final adminSees = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        return await _count(
          tx,
          'select count(*) from public.tree_rows where id = @t:uuid',
          {'t': treeUserB},
        );
      }, aal: 'aal2');
      expect(adminSees, 0);

      final userSees = await asUser(userA, (tx) async {
        await seedFixture(tx);
        return await _rows(tx, 'select id::text from public.tree_rows');
      });
      expect(userSees, [
        [treeUserA],
      ]);
    });

    test('tree_rows_status_and_flags', () async {
      final row = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        await _asOwner(tx, '''
          insert into public.qc_results (tree_id, check_name, severity) values
            ('$treeUserA', 'gps_accuracy', 'warn'),
            ('$treeUserA', 'height_range', 'pass');
        ''');
        final rows = await _rows(
          tx,
          'select review_state, review_note, qc_flags, zone_name, '
          'collector_name, tag, lat, lng from public.tree_rows '
          'where id = @t:uuid',
          {'t': treeUserA},
        );
        return rows.single;
      }, aal: 'aal2');
      expect(row.sublist(0, 6), ['new', null, 1, 'Zone A', 'User A', tagUserA]);
      expect(row[6], closeTo(3.14, 1e-9));
      expect(row[7], closeTo(101.69, 1e-9));
    });

    test('zone_shapes_returns_geojson', () async {
      final row = await asUser(userA, (tx) async {
        await seedFixture(tx);
        final rows = await _rows(
          tx,
          "select id::text, name, colour, geojson ->> 'type' "
          'from public.zone_shapes',
        );
        return rows.single;
      });
      expect(row, [zoneA, 'Zone A', '#2E7D32', 'Polygon']);
    });

    test('overview_counts_by_state', () async {
      final overview = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        await _review(tx, treeUserA, 'approved');
        await _review(tx, treeAdminA, 'sent_back');
        return await _overview(tx, projectA);
      }, aal: 'aal2');
      expect(overview['captured'], 2);
      expect(overview['captured_week'], 2);
      expect(overview['approved'], 1);
      expect(overview['sent_back'], 1);
      expect(overview['waiting'], 0);
      expect(overview['qc_flagged'], 0);
      expect(overview['pending_on_phones'], 0);
      final perDay = overview['per_day']! as List<Object?>;
      expect(perDay, hasLength(14));
      // The fixture trees were captured now(): the last day (today, in
      // Kuala Lumpur) holds both.
      expect((perDay.last! as Map<String, Object?>)['n'], 2);
      expect((perDay.first! as Map<String, Object?>)['n'], 0);
      final byProject = overview['by_project']! as List<Object?>;
      expect(byProject, hasLength(1));
      expect(byProject.single, containsPair('project_id', projectA));
      expect(byProject.single, containsPair('organisation', 'Org One'));
      expect(byProject.single, containsPair('zones', 1));
      expect(byProject.single, containsPair('trees', 2));
      expect(byProject.single, containsPair('fixes', 1));
      expect(overview['by_collector'], hasLength(2));
    });

    test('overview_null_scope_is_rls_scoped', () async {
      final overview = await asUser(userA, (tx) async {
        await seedFixture(tx);
        return await _overview(tx, null);
      });
      expect(overview['captured'], 1);
      expect(overview['waiting'], 1);
      final byCollector = overview['by_collector']! as List<Object?>;
      expect(byCollector, hasLength(1));
      expect(byCollector.single, containsPair('user_id', userA));
      final byProject = overview['by_project']! as List<Object?>;
      expect(byProject, hasLength(1));
      expect(byProject.single, containsPair('project_id', projectA));
      expect(byProject.single, containsPair('trees', 1));
    });

    test('species_check_insert_admin_only', () async {
      final count = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        await _speciesCheck(tx, treeUserA, source: 'dashboard');
        return await _count(tx, 'select count(*) from public.species_checks');
      }, aal: 'aal2');
      expect(count, 1);

      // A User may not, even at aal2.
      await expectLater(
        asUser(userA, (tx) async {
          await seedFixture(tx);
          await _speciesCheck(tx, treeUserA, source: 'dashboard');
        }, aal: 'aal2'),
        _denied,
      );
      // Only source 'dashboard'.
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await _speciesCheck(tx, treeUserA, source: 'phone');
        }, aal: 'aal2'),
        _denied,
      );
      // Not without 2-step.
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await _speciesCheck(tx, treeUserA, source: 'dashboard');
        }),
        _denied,
      );
      // Not on another project's tree.
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await _speciesCheck(tx, treeUserB, source: 'dashboard');
        }, aal: 'aal2'),
        _denied,
      );
    });

    test('next_collector_code_skips_used', () async {
      final (code, fresh, inUse) = await asPostgres((tx) async {
        await seedFixture(tx);
        // pA has AR (userA's code); ARA is used in a tag.
        await insertTree(
          tx,
          id: _extraTree1,
          projectId: projectA,
          collectorId: userA,
          tag: 'T-ARA-00001',
        );
        final code =
            (await _rows(
                  tx,
                  "select public.next_collector_code(@p:uuid, 'Aiman Rahman')",
                  {'p': projectA},
                )).single.first!
                as String;
        final fresh = (await _rows(
          tx,
          "select public.next_collector_code(@p:uuid, 'Siti Nurhaliza')",
          {'p': projectA},
        )).single.first;
        final inUse = await _count(
          tx,
          '''
          select (select count(*) from public.project_members m
                   where m.project_id = @p:uuid and m.collector_code = @c)
               + (select count(*) from public.trees t
                   where t.project_id = @p:uuid
                     and left(t.tag, length('T-' || @c || '-'))
                         = 'T-' || @c || '-')''',
          {'p': projectA, 'c': code},
        );
        return (code, fresh, inUse);
      });
      expect(code, isNot(anyOf('AR', 'ARA')));
      expect(code, matches(RegExp(r'^[A-Z]{2,4}$')));
      expect(inUse, 0);
      expect(fresh, 'SN');

      // Granted to service_role only.
      await expectLater(
        asUser(adminA, (tx) async {
          await seedFixture(tx);
          await tx.execute(
            Sql.named(
              "select public.next_collector_code(@p:uuid, 'Aiman Rahman')",
            ),
            parameters: {'p': projectA},
          );
        }, aal: 'aal2'),
        _denied,
      );
    });

    test('member_code_in_tags_rejected', () async {
      await expectLater(
        asPostgres((tx) async {
          await seedFixture(tx);
          // userA made a tree with code ZZ in pA.
          await insertTree(
            tx,
            id: _extraTree2,
            projectId: projectA,
            collectorId: userA,
            tag: 'T-ZZ-00001',
          );
          await _insertMember(
            tx,
            project: projectA,
            user: userB,
            role: 'user',
            code: 'ZZ',
          );
        }),
        throwsA(
          isA<ServerException>()
              .having((e) => e.code, 'code', '23505')
              .having((e) => e.message, 'message', 'collector_code_in_use'),
        ),
      );
    });

    test('audit_rows_written', () async {
      final rows = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        // The fixture's own member rows are audited too; count after them.
        final before = await _count(
          tx,
          'select coalesce(max(id), 0)::int from public.audit_log',
        );
        await _review(tx, treeUserA, 'approved');
        await _insertMember(
          tx,
          project: projectA,
          user: userB,
          role: 'user',
          code: 'NC',
        );
        return await _rows(
          tx,
          'select action, actor_id::text, project_id::text, target_id, '
          'details from public.audit_log where id > @m order by id',
          {'m': before},
        );
      }, aal: 'aal2');
      expect(rows, [
        [
          'review',
          adminA,
          projectA,
          treeUserA,
          {'state': 'approved', 'note': null},
        ],
        [
          'member_add',
          adminA,
          projectA,
          userB,
          {'role': 'user', 'code': 'NC'},
        ],
      ]);
    });

    test('anon_cannot_read_views_or_overview', () async {
      // tree_rows and zone_shapes are revoked from anon, and so is
      // dashboard_overview: each is refused outright, not just empty.
      for (final sql in [
        'select count(*) from public.tree_rows',
        'select count(*) from public.zone_shapes',
        'select public.dashboard_overview(null)',
      ]) {
        await expectLater(
          asUser(null, (tx) async {
            await seedFixture(tx);
            await tx.execute(sql);
          }),
          _denied,
          reason: sql,
        );
      }
    });

    test('member_update_and_delete_need_aal2', () async {
      Future<int> deleteUserA(TxSession tx) => _count(
        tx,
        'with d as (delete from public.project_members '
        'where project_id = @p:uuid and user_id = @u:uuid returning 1) '
        'select count(*)::int from d',
        {'p': projectA, 'u': userA},
      );
      Future<int> updateUserA(TxSession tx) => _count(
        tx,
        'with d as (update public.project_members set role = @r '
        'where project_id = @p:uuid and user_id = @u:uuid returning 1) '
        'select count(*)::int from d',
        {'p': projectA, 'u': userA, 'r': 'user'},
      );

      // An Admin of pA removes a User of pA only at aal2. Row-level
      // security filters the rows, so aal1 changes none (no error).
      for (final (aal, expected) in [('aal1', 0), ('aal2', 1)]) {
        final deleted = await asUser(adminA, (tx) async {
          await seedFixture(tx);
          return await deleteUserA(tx);
        }, aal: aal);
        expect(deleted, expected, reason: 'admin delete at $aal');
      }

      // Role changes are Super Admin only, and also need aal2; an Admin
      // changes none at either level.
      for (final (who, aal, expected) in [
        (adminA, 'aal1', 0),
        (adminA, 'aal2', 0),
        (superId, 'aal1', 0),
        (superId, 'aal2', 1),
      ]) {
        final updated = await asUser(who, (tx) async {
          await seedFixture(tx);
          return await updateUserA(tx);
        }, aal: aal);
        expect(updated, expected, reason: 'update by $who at $aal');
      }
    });
  });
}
