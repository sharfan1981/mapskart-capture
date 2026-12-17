// Sync RPCs: my_projects, sync_push and my_reviews_since.
//
// Every test seeds the shared fixture inside `asUser(...)` and calls the
// RPCs as that user. [_switchUser] changes who the JWT says is calling,
// inside the same rolled-back transaction.
import 'dart:convert';

import 'package:postgres/postgres.dart' show QueryMode;
import 'package:test/test.dart';

import 'db.dart';

// Trees pushed by the tests (leading 6: pushed records).
const _pushed1 = '60000000-0000-4000-8000-000000000001';
const _pushed2 = '60000000-0000-4000-8000-000000000002';
const _pushed3 = '60000000-0000-4000-8000-000000000003';

/// A zone in project B that covers the same ground as zone A's corner.
const _zoneB = '40000000-0000-4000-8000-00000000000b';

/// Inside zone A (101.68..101.70, 3.13..3.15).
const ({double lat, double lng}) _insideA = (lat: 3.14, lng: 101.69);

/// Outside zone A, inside [_zoneB].
const ({double lat, double lng}) _outsideA = (lat: 3.16, lng: 101.69);

const _t0 = '2026-12-14T10:00:00.000Z';
const _t1 = '2026-12-14T11:00:00.000Z';
const _t2 = '2026-12-14T12:00:00.000Z';

/// The phone's last Pl@ntNet check, as PlantNetCheck.toJson() writes it.
const _check = <String, Object?>{
  'organs': ['leaf'],
  'matches': [
    {'sci': 'Samanea saman', 'local': 'Pukul lima', 'score': 0.91},
    {'sci': 'Albizia lebbeck', 'local': 'Kokko', 'score': 0.04},
  ],
  'at': '2026-12-14T09:30:00.000Z',
};

const _checkLater = <String, Object?>{
  'organs': ['leaf'],
  'matches': [
    {'sci': 'Albizia lebbeck', 'local': 'Kokko', 'score': 0.62},
  ],
  'at': '2026-12-14T10:45:00.000Z',
};

const _checksSql =
    'select source, by::text, organs, matches, at = @at::timestamptz '
    'from public.species_checks where tree_id = @t:uuid order by at';

String _photoPath(String project, String tree, String kind) =>
    'projects/$project/trees/$tree/$kind.jpg';

/// One push item shaped like the phone's payload: TreeRecord.toJson(),
/// TreeSummary.toJson() and the uploaded photos.
Map<String, Object?> _item({
  required String id,
  required String tag,
  String project = projectA,
  String collector = userA,
  ({double lat, double lng}) at = _insideA,
  String createdAt = _t0,
  String updatedAt = _t0,
  double girthCm = 120,
  Map<String, Object?>? device,
  List<Map<String, Object?>>? photos,
  Map<String, Object?>? plantNetCheck,
}) => {
  'record': {
    'id': id,
    'tag': tag,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
    'status': 'saved',
    'synced': false,
    'photos': {'fullTree': '/local/full.jpg', 'trunk': '/local/trunk.jpg'},
    'gps': {'lat': at.lat, 'lng': at.lng, 'acc': 3.5, 'src': 'device'},
    'height': {'method': 'manual', 'manual': 12.5},
    'canopyNs': 6.0,
    'canopyEw': 5.5,
    'girthCm': girthCm,
    'multiStem': false,
    'dimsConfirmed': true,
    'species': {
      'sci': 'Samanea saman',
      'local': 'Pukul lima',
      'score': 0.91,
      'confirmed': true,
      'src': 'plantNet',
    },
    'health': 'good',
    'defects': ['deadBranches'],
    'leanDeg': 4.0,
    'leanToward': 'NE',
    'dbhMethod': 'girth',
    'photoMeasures': <String, Object?>{},
    'projectId': project,
    'collectorId': collector,
    'plantNetCheck': ?plantNetCheck,
  },
  'summary': {
    'heightM': 12.5,
    'dbhCm': girthCm / 3.141592653589793,
    'canopyNsM': 6.0,
    'canopyEwM': 5.5,
    'risk': 'low',
    'qc': [
      {'check': 'gps', 'severity': 'pass', 'detail': 'good'},
      {'check': 'species', 'severity': 'pass', 'detail': 'confirmed'},
    ],
  },
  'photos':
      photos ??
      [
        for (final kind in ['fullTree', 'trunk'])
          {
            'kind': kind,
            'path': _photoPath(project, id, kind),
            'width': 1600,
            'height': 1200,
          },
      ],
  'device': ?device,
};

/// Calls sync_push in [tx] as whoever the JWT names, and returns its
/// result `{accepted: [...], rejected: [...]}`.
Future<Map<String, Object?>> _push(
  TxSession tx,
  String project,
  List<Map<String, Object?>> items,
) async {
  final rows = await tx.execute(
    Sql.named('select public.sync_push(@p:uuid, @items:jsonb)::text'),
    parameters: {'p': project, 'items': items},
  );
  return jsonDecode(rows.first.first! as String) as Map<String, Object?>;
}

/// Seeds the fixture as [userId] and runs [_push]; returns the result.
Future<Map<String, Object?>> pushAs(
  String userId,
  String project,
  List<Map<String, Object?>> items,
) => asUser(userId, (tx) async {
  await seedFixture(tx);
  return await _push(tx, project, items);
});

/// Makes the JWT in [tx] name [userId] at assurance level [aal]; the role
/// stays `authenticated`. Admin writes (reviews) need `aal2`.
Future<void> _switchUser(TxSession tx, String userId, {String aal = 'aal1'}) =>
    tx.execute(
      Sql.named("select set_config('request.jwt.claims', @claims, true)"),
      parameters: {
        'claims': jsonEncode({
          'sub': userId,
          'role': 'authenticated',
          'aal': aal,
        }),
      },
    );

/// Runs [sql] as the connecting (owner) role, then returns to the role
/// the test acts as.
Future<void> _asOwner(TxSession tx, String sql) async {
  final current = await tx.execute('select current_user');
  final role = current.first.first! as String;
  await tx.execute('reset role');
  await tx.execute(sql, queryMode: QueryMode.simple);
  await tx.execute('set local role "${role.replaceAll('"', '""')}"');
}

Future<void> _review(
  TxSession tx,
  String treeId,
  String state, {
  String? note,
}) => tx.execute(
  Sql.named('''
    insert into public.reviews
      (tree_id, state, note, reviewer_id, tree_updated_at)
    values (@t:uuid, @s, @n, auth.uid(),
            (select t.updated_at from public.trees t where t.id = @t:uuid))'''),
  parameters: {'t': treeId, 's': state, 'n': note},
);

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

List<Object?> _rejected(Map<String, Object?> result) =>
    result['rejected']! as List<Object?>;

void main() {
  group('sync', skip: dbMissing, () {
    tearDownAll(closeDb);

    test('push_inserts_tree_with_zone', () async {
      final (result, row) = await asUser(userA, (tx) async {
        await seedFixture(tx);
        final result = await _push(tx, projectA, [
          // The record names someone else; the server stamps the caller.
          _item(id: _pushed1, tag: 'T-AR-00002', collector: superId),
        ]);
        final rows = await _rows(
          tx,
          '''
          select collector_id::text, zone_id::text, project_id::text, tag,
                 height_m, girth_cm, canopy_ns_m, health, risk,
                 species_scientific, species_confirmed, defects,
                 extensions.st_y(location::extensions.geometry),
                 gps_accuracy_m, record->>'collectorId'
            from public.trees where id = @t:uuid''',
          {'t': _pushed1},
        );
        return (result, rows.single);
      });
      expect(result['accepted'], [_pushed1]);
      expect(result['rejected'], isEmpty);
      expect(row, [
        userA,
        zoneA,
        projectA,
        'T-AR-00002',
        12.5,
        120.0,
        6.0,
        'good',
        'low',
        'Samanea saman',
        true,
        ['deadBranches'],
        closeTo(3.14, 1e-9),
        3.5,
        userA,
      ]);
    });

    test('push_is_idempotent', () async {
      final counts = await asUser(userA, (tx) async {
        await seedFixture(tx);
        final items = [_item(id: _pushed1, tag: 'T-AR-00002')];
        final first = await _push(tx, projectA, items);
        final syncedFirst = await _rows(
          tx,
          'select synced_at from public.trees where id = @t:uuid',
          {'t': _pushed1},
        );
        final second = await _push(tx, projectA, items);
        final syncedSecond = await _rows(
          tx,
          'select synced_at from public.trees where id = @t:uuid',
          {'t': _pushed1},
        );
        final p = {'t': _pushed1};
        return {
          'first': first['accepted'],
          'second': second['accepted'],
          'trees': await _count(
            tx,
            'select count(*) from public.trees where id = @t:uuid',
            p,
          ),
          'photoKinds': await _rows(
            tx,
            'select kind, count(*) from public.tree_photos '
            'where tree_id = @t:uuid group by kind order by kind',
            p,
          ),
          'qc': await _count(
            tx,
            'select count(*) from public.qc_results where tree_id = @t:uuid',
            p,
          ),
          'reviews': await _count(
            tx,
            'select count(*) from public.reviews where tree_id = @t:uuid',
            p,
          ),
          'syncedNotEarlier': !(syncedSecond.single.first! as DateTime)
              .isBefore(syncedFirst.single.first! as DateTime),
        };
      });
      expect(counts, {
        'first': [_pushed1],
        'second': [_pushed1],
        'trees': 1,
        'photoKinds': [
          ['fullTree', 1],
          ['trunk', 1],
        ],
        'qc': 2,
        'reviews': 0,
        'syncedNotEarlier': true,
      });
    });

    test('push_rejects_non_member_project', () async {
      await expectLater(
        pushAs(userA, projectB, [
          _item(id: _pushed1, tag: 'T-AR-00002', project: projectB),
        ]),
        throwsA(
          isA<ServerException>()
              .having((e) => e.code, 'code', '42501')
              .having((e) => e.message, 'message', contains('not_member')),
        ),
      );
      // An Admin of A is no member of B either.
      await expectLater(
        pushAs(adminA, projectB, [
          _item(id: _pushed1, tag: 'T-AD-00002', project: projectB),
        ]),
        throwsA(isA<ServerException>().having((e) => e.code, 'code', '42501')),
      );
    });

    test('push_rejects_batch_over_200', () async {
      await expectLater(
        pushAs(userA, projectA, [
          for (var i = 0; i < 201; i++) <String, Object?>{},
        ]),
        throwsA(
          isA<ServerException>()
              .having((e) => e.code, 'code', '22023')
              .having((e) => e.message, 'message', 'invalid'),
        ),
      );
    });

    test('push_rejects_timestamp_without_offset', () async {
      final result = await pushAs(userA, projectA, [
        // Local time from toIso8601String(): no Z, no offset.
        _item(
          id: _pushed1,
          tag: 'T-AR-00002',
          updatedAt: '2026-12-14T18:00:00.000',
        ),
        _item(
          id: _pushed2,
          tag: 'T-AR-00003',
          createdAt: '2026-12-14T18:00:00.000',
        ),
        // Explicit offsets are fine, with or without the colon.
        _item(
          id: _pushed3,
          tag: 'T-AR-00004',
          createdAt: '2026-12-14T18:00:00.000+0800',
          updatedAt: '2026-12-14T18:00:00.000+08:00',
        ),
      ]);
      expect(result['accepted'], [_pushed3]);
      expect(_rejected(result), [
        {'id': _pushed1, 'code': 'invalid'},
        {'id': _pushed2, 'code': 'invalid'},
      ]);
    });

    test('push_ignores_older_version_of_tree', () async {
      final (result, row) = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _push(tx, projectA, [
          _item(id: _pushed1, tag: 'T-AR-00002', updatedAt: _t1, girthCm: 130),
        ]);
        // v1 arrives late (an old retry): it must not undo v2.
        final result = await _push(tx, projectA, [
          _item(
            id: _pushed1,
            tag: 'T-AR-00002',
            girthCm: 120,
            device: {'name': 'Pixel 8', 'appVersion': '1.2.0'},
          ),
        ]);
        final rows = await _rows(
          tx,
          'select girth_cm, updated_at = @u::timestamptz, '
          "record->>'updatedAt', "
          '(select count(*) from public.devices where user_id = @me:uuid) '
          'from public.trees where id = @t:uuid',
          {'t': _pushed1, 'u': _t1, 'me': userA},
        );
        return (result, rows.single);
      });
      expect(result['accepted'], [_pushed1]);
      expect(result['rejected'], isEmpty);
      expect(row, [130.0, true, _t1, 0]);
    });

    test('push_rejects_item_for_other_project', () async {
      final (result, count) = await asUser(userA, (tx) async {
        await seedFixture(tx);
        final result = await _push(tx, projectA, [
          _item(id: _pushed1, tag: 'T-AR-00002', project: projectB),
        ]);
        final count = await _asPostgresCount(tx, _pushed1);
        return (result, count);
      });
      expect(result['accepted'], isEmpty);
      expect(_rejected(result), [
        {'id': _pushed1, 'code': 'wrong_project'},
      ]);
      expect(count, 0);
    });

    test('push_reports_duplicate_tag_per_record', () async {
      final (result, ids) = await asUser(userA, (tx) async {
        await seedFixture(tx);
        final result = await _push(tx, projectA, [
          _item(id: _pushed1, tag: 'T-AR-00002'),
          // A typed physical tag that adminA's tree already has.
          _item(id: _pushed2, tag: tagAdminA),
        ]);
        final ids = await _rows(
          tx,
          'select id::text from public.trees where id = any(@ids:_uuid) '
          'order by id',
          {
            'ids': [_pushed1, _pushed2],
          },
        );
        return (result, ids);
      });
      expect(result['accepted'], [_pushed1]);
      expect(_rejected(result), [
        {'id': _pushed2, 'code': 'duplicate_tag'},
      ]);
      expect(ids, [
        [_pushed1],
      ]);
    });

    test('push_rejects_overwriting_another_users_tree', () async {
      final (result, owners) = await asUser(userA, (tx) async {
        await seedFixture(tx);
        final result = await _push(tx, projectA, [
          // adminA's tree, same project.
          _item(id: treeAdminA, tag: 'T-AR-00002'),
          // userB's tree, another project.
          _item(id: treeUserB, tag: 'T-AR-00003'),
          // The rest of the batch still lands.
          _item(id: _pushed1, tag: 'T-AR-00004'),
        ]);
        await tx.execute('reset role');
        final owners = await _rows(
          tx,
          'select id::text, collector_id::text, tag from public.trees '
          'where id = any(@ids:_uuid) order by id',
          {
            'ids': [treeAdminA, treeUserB],
          },
        );
        return (result, owners);
      });
      expect(result['accepted'], [_pushed1]);
      expect(_rejected(result), [
        {'id': treeAdminA, 'code': 'not_owner'},
        {'id': treeUserB, 'code': 'not_owner'},
      ]);
      expect(owners, [
        [treeAdminA, adminA, tagAdminA],
        [treeUserB, userB, tagUserB],
      ]);
    });

    test('push_rejects_invalid_item_and_keeps_rest', () async {
      final result = await pushAs(userA, projectA, [
        _item(id: _pushed1, tag: 'T-AR-00002'),
        // A photo path outside this tree's folder.
        _item(
          id: _pushed2,
          tag: 'T-AR-00003',
          photos: [
            {
              'kind': 'fullTree',
              'path': _photoPath(projectB, treeUserB, 'fullTree'),
            },
          ],
        ),
        // Latitude out of range.
        _item(id: _pushed3, tag: 'T-AR-00004', at: (lat: 91.0, lng: 101.69)),
      ]);
      expect(result['accepted'], [_pushed1]);
      expect(_rejected(result), [
        {'id': _pushed2, 'code': 'invalid'},
        {'id': _pushed3, 'code': 'invalid'},
      ]);
    });

    test('push_assigns_only_zones_of_the_same_project', () async {
      final zone = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _asOwner(tx, '''
          insert into public.zones (id, project_id, name, geom) values
            ('$_zoneB', '$projectB', 'Zone B',
             'SRID=4326;POLYGON((101.60 3.10, 101.80 3.10, 101.80 3.20,
                                 101.60 3.20, 101.60 3.10))'
               ::extensions.geography);
        ''');
        await _push(tx, projectA, [
          _item(id: _pushed1, tag: 'T-AR-00002', at: _outsideA),
        ]);
        final rows = await _rows(
          tx,
          'select zone_id::text from public.trees where id = @t:uuid',
          {'t': _pushed1},
        );
        return rows.single.first;
      });
      expect(zone, isNull);
    });

    test('push_replaces_qc_results_on_repush', () async {
      final checks = await asUser(userA, (tx) async {
        await seedFixture(tx);
        final item = _item(id: _pushed1, tag: 'T-AR-00002');
        await _push(tx, projectA, [item]);
        final summary = item['summary']! as Map<String, Object?>;
        summary['qc'] = [
          {'check': 'gps', 'severity': 'warn', 'detail': 'tooCoarse'},
        ];
        await _push(tx, projectA, [item]);
        return await _rows(
          tx,
          'select check_name, severity, detail from public.qc_results '
          'where tree_id = @t:uuid',
          {'t': _pushed1},
        );
      });
      expect(checks, [
        ['gps', 'warn', 'tooCoarse'],
      ]);
    });

    test('push_records_device_sync', () async {
      final devices = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _push(tx, projectA, [
          _item(
            id: _pushed1,
            tag: 'T-AR-00002',
            device: {'name': 'Pixel 8', 'appVersion': '1.2.0'},
          ),
          // No device: nothing to record.
          _item(id: _pushed2, tag: 'T-AR-00003'),
        ]);
        return await _rows(
          tx,
          'select device_name, app_version, last_sync_at is not null '
          'from public.devices where user_id = @u:uuid',
          {'u': userA},
        );
      });
      expect(devices, [
        ['Pixel 8', '1.2.0', true],
      ]);
    });

    test('repush_after_review_marks_resubmitted', () async {
      final (state, history) = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _push(tx, projectA, [_item(id: _pushed1, tag: 'T-AR-00002')]);
        await _switchUser(tx, adminA, aal: 'aal2');
        await _review(tx, _pushed1, 'approved');
        await _switchUser(tx, userA);
        // The collector edits the tree and syncs again.
        await _push(tx, projectA, [
          _item(id: _pushed1, tag: 'T-AR-00002', updatedAt: _t1, girthCm: 130),
        ]);
        final state = await _rows(
          tx,
          'select state from public.tree_review_state where tree_id = @t:uuid',
          {'t': _pushed1},
        );
        final history = await _rows(
          tx,
          'select state, reviewer_id::text, '
          'tree_updated_at = @u::timestamptz from public.reviews '
          'where tree_id = @t:uuid order by id',
          {'t': _pushed1, 'u': _t1},
        );
        return (state.single.first, history);
      });
      expect(state, 'resubmitted');
      // The system row names the new version; the approval the old one.
      expect(history, [
        ['approved', adminA, false],
        ['resubmitted', null, true],
      ]);
    });

    test('repush_unchanged_after_review_keeps_state', () async {
      final states = await asUser(userA, (tx) async {
        await seedFixture(tx);
        final item = _item(id: _pushed1, tag: 'T-AR-00002');
        await _push(tx, projectA, [item]);
        await _switchUser(tx, adminA, aal: 'aal2');
        await _review(tx, _pushed1, 'sent_back', note: 'Re-measure girth');
        await _switchUser(tx, userA);
        // A retry of the same batch: nothing changed on the phone.
        await _push(tx, projectA, [item]);
        return await _rows(
          tx,
          'select state from public.reviews where tree_id = @t:uuid '
          'order by id',
          {'t': _pushed1},
        );
      });
      expect(states, [
        ['sent_back'],
      ]);
    });

    test('push_records_phone_species_check', () async {
      final rows = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _push(tx, projectA, [
          _item(id: _pushed1, tag: 'T-AR-00002', plantNetCheck: _check),
          // No check on the record: no species check.
          _item(id: _pushed2, tag: 'T-AR-00003'),
        ]);
        return await _rows(
          tx,
          'select tree_id::text, source, by::text, organs, matches, '
          'at = @at::timestamptz from public.species_checks '
          'where tree_id = any(@ids:_uuid)',
          {
            'at': _check['at'],
            'ids': [_pushed1, _pushed2],
          },
        );
      });
      expect(rows, [
        [
          _pushed1,
          'phone',
          userA,
          ['leaf'],
          _check['matches'],
          true,
        ],
      ]);
    });

    test('repush_same_check_adds_none', () async {
      final rows = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _push(tx, projectA, [
          _item(id: _pushed1, tag: 'T-AR-00002', plantNetCheck: _check),
        ]);
        // An edit elsewhere on the tree: the record still carries the check.
        final result = await _push(tx, projectA, [
          _item(
            id: _pushed1,
            tag: 'T-AR-00002',
            updatedAt: _t1,
            girthCm: 130,
            plantNetCheck: _check,
          ),
        ]);
        expect(result['accepted'], [_pushed1]);
        return await _rows(tx, _checksSql, {'t': _pushed1, 'at': _check['at']});
      });
      expect(rows, [
        [
          'phone',
          userA,
          ['leaf'],
          _check['matches'],
          true,
        ],
      ]);
    });

    test('new_check_adds_a_row', () async {
      final rows = await asUser(userA, (tx) async {
        await seedFixture(tx);
        await _push(tx, projectA, [
          _item(id: _pushed1, tag: 'T-AR-00002', plantNetCheck: _check),
        ]);
        await _push(tx, projectA, [
          _item(
            id: _pushed1,
            tag: 'T-AR-00002',
            updatedAt: _t2,
            plantNetCheck: _checkLater,
          ),
        ]);
        return await _rows(tx, _checksSql, {
          't': _pushed1,
          'at': _checkLater['at'],
        });
      });
      expect(rows, [
        [
          'phone',
          userA,
          ['leaf'],
          _check['matches'],
          false,
        ],
        [
          'phone',
          userA,
          ['leaf'],
          _checkLater['matches'],
          true,
        ],
      ]);
    });

    test('malformed_check_is_rejected_invalid', () async {
      final (result, trees, checks) = await asUser(userA, (tx) async {
        await seedFixture(tx);
        final result = await _push(tx, projectA, [
          _item(
            id: _pushed1,
            tag: 'T-AR-00002',
            plantNetCheck: {'organs': 'leaf'},
          ),
          // The rest of the batch still lands.
          _item(id: _pushed2, tag: 'T-AR-00003', plantNetCheck: _check),
        ]);
        final trees = await _asPostgresCount(tx, _pushed1);
        final checks = await _count(
          tx,
          'select count(*) from public.species_checks '
          'where tree_id = any(@ids:_uuid)',
          {
            'ids': [_pushed1, _pushed2],
          },
        );
        return (result, trees, checks);
      });
      expect(result['accepted'], [_pushed2]);
      expect(_rejected(result), [
        {'id': _pushed1, 'code': 'invalid'},
      ]);
      expect(trees, 0);
      expect(checks, 1);
    });

    test('my_projects_lists_role_and_code', () async {
      final rows = await asUser(userA, (tx) async {
        await seedFixture(tx);
        return await _rows(
          tx,
          'select project_id::text, name, role, tag_prefix, collector_code, '
          'settings from public.my_projects()',
        );
      });
      expect(rows, [
        [projectA, 'Project A', 'user', 'T-', 'AR', <String, Object?>{}],
      ]);
    });

    test('my_reviews_since_returns_sent_back', () async {
      final rows = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        await _review(tx, treeUserA, 'sent_back', note: 'Re-measure girth');
        // A review on someone else's tree must not show up for userA.
        await _review(tx, treeAdminA, 'approved');
        await _switchUser(tx, userA);
        return await _rows(
          tx,
          'select tree_id::text, state, note from public.my_reviews_since( '
          "now() - interval '1 day')",
        );
      }, aal: 'aal2');
      expect(rows, [
        [treeUserA, 'sent_back', 'Re-measure girth'],
      ]);
    });

    test('my_reviews_since_skips_older_reviews', () async {
      final count = await asUser(adminA, (tx) async {
        await seedFixture(tx);
        await _review(tx, treeUserA, 'sent_back', note: 'Re-measure girth');
        await _switchUser(tx, userA);
        return await _count(
          tx,
          'select count(*) from public.my_reviews_since( '
          "now() + interval '1 minute')",
        );
      }, aal: 'aal2');
      expect(count, 0);
    });

    test('anon_cannot_call_sync_rpcs', () async {
      for (final sql in [
        'select * from public.my_projects()',
        "select public.sync_push('$projectA', '[]'::jsonb)",
        'select * from public.my_reviews_since(now())',
      ]) {
        await expectLater(
          asUser(null, (tx) => tx.execute(sql)),
          throwsA(
            isA<ServerException>().having((e) => e.code, 'code', '42501'),
          ),
        );
      }
    });
  });
}

/// Counts trees with id [treeId] as the owner role (bypassing RLS), then
/// returns to the role the test acts as.
Future<int> _asPostgresCount(TxSession tx, String treeId) async {
  final current = await tx.execute('select current_user');
  final role = current.first.first! as String;
  await tx.execute('reset role');
  final n = await _count(
    tx,
    'select count(*) from public.trees where id = @t:uuid',
    {'t': treeId},
  );
  await tx.execute('set local role "${role.replaceAll('"', '""')}"');
  return n;
}
