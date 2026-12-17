// Shared helpers for the database test suite.
//
// Every helper runs its work in one transaction that is always rolled back,
// so the tests never leave rows behind. The connection URL comes from the
// environment variable MAPSKART_DB_URL; without it the suite skips.
import 'dart:convert';
import 'dart:io';

import 'package:postgres/postgres.dart';

export 'package:postgres/postgres.dart' show ServerException, Sql, TxSession;

// ---------------------------------------------------------------------------
// Fixture ids: fixed and readable, so later tests can refer to them.
// Leading digit: 1 org, 2 project, 3 user, 4 zone, 5 tree.
// ---------------------------------------------------------------------------

const orgO1 = '10000000-0000-4000-8000-000000000001';
const projectA = '20000000-0000-4000-8000-00000000000a';
const projectB = '20000000-0000-4000-8000-00000000000b';
const superId = '30000000-0000-4000-8000-000000000001';
const adminA = '30000000-0000-4000-8000-0000000000a1';
const userA = '30000000-0000-4000-8000-0000000000a2';
const userB = '30000000-0000-4000-8000-0000000000b1';
const zoneA = '40000000-0000-4000-8000-00000000000a';
const treeAdminA = '50000000-0000-4000-8000-0000000000a1';
const treeUserA = '50000000-0000-4000-8000-0000000000a2';
const treeUserB = '50000000-0000-4000-8000-0000000000b1';

/// Tags of the fixture trees, `{tag_prefix}{collector_code}-{NNNNN}`.
const tagAdminA = 'T-AD-00001';
const tagUserA = 'T-AR-00001';
const tagUserB = 'T-NB-00001';

const _skipMessage = 'set MAPSKART_DB_URL to run database tests';

String? get _dbUrl {
  final url = Platform.environment['MAPSKART_DB_URL'];
  return (url == null || url.isEmpty) ? null : url;
}

bool _announced = false;

/// True when there is no database to test against. The first call prints
/// the hint once; pass the result as `skip:` to a `group`.
bool get dbMissing {
  final missing = _dbUrl == null;
  if (missing && !_announced) {
    _announced = true;
    // The one line the skipped suite prints.
    // ignore: avoid_print
    print(_skipMessage);
  }
  return missing;
}

Connection? _connection;

Future<Connection> _open() async =>
    _connection ??= await Connection.openFromUrl(_dbUrl!);

/// Closes the shared connection; call from `tearDownAll`.
Future<void> closeDb() async {
  await _connection?.close();
  _connection = null;
}

/// Thrown after the body succeeds to force `runTx` to roll back.
class _Rollback<T> implements Exception {
  _Rollback(this.value);
  final T value;
}

Future<T> _rolledBack<T>(
  Future<T> Function(TxSession tx) body, {
  required Future<void> Function(TxSession tx) setUp,
}) async {
  final conn = await _open();
  try {
    await conn.runTx<void>((tx) async {
      await setUp(tx);
      final value = await body(tx);
      await tx.execute('reset role');
      throw _Rollback<T>(value);
    });
  } on _Rollback<T> catch (r) {
    return r.value;
  }
  // runTx only returns by throwing above; this line is unreachable.
  throw StateError('transaction was not rolled back');
}

/// Runs [body] as the connecting (postgres) role in a transaction that is
/// always rolled back.
Future<T> asPostgres<T>(Future<T> Function(TxSession tx) body) =>
    _rolledBack(body, setUp: (_) async {});

/// Runs [body] as [userId] (role `authenticated`), or as `anon` when
/// [userId] is null, in a transaction that is always rolled back, also
/// when [body] throws.
///
/// [aal] is the JWT's authenticator assurance level: `aal1` (password only)
/// or `aal2` (2-step done). Admin writes need `aal2`.
Future<T> asUser<T>(
  String? userId,
  Future<T> Function(TxSession tx) body, {
  String aal = 'aal1',
}) => _rolledBack(
  body,
  setUp: (tx) async {
    final role = userId == null ? 'anon' : 'authenticated';
    final claims = jsonEncode({'sub': ?userId, 'role': role, 'aal': aal});
    await tx.execute(
      Sql.named("select set_config('request.jwt.claims', @claims, true)"),
      parameters: {'claims': claims},
    );
    await tx.execute('set local role $role');
  },
);

/// Inserts the shared fixture as the connecting role, inside [tx]:
/// org o1; projects pA and pB; users super, adminA (admin of pA, `AD`),
/// userA (user of pA, `AR`) and userB (user of pB, `NB`); one zone in pA;
/// one tree per collecting member. The role in force before the call is
/// restored afterwards.
Future<void> seedFixture(TxSession tx) async {
  final current = await tx.execute('select current_user');
  final previousRole = current.first.first! as String;
  await tx.execute('reset role');

  for (final (id, email) in [
    (superId, 'super@mapskart.test'),
    (adminA, 'admin.a@mapskart.test'),
    (userA, 'user.a@mapskart.test'),
    (userB, 'user.b@mapskart.test'),
  ]) {
    await tx.execute(
      Sql.named('''
        insert into auth.users (id, instance_id, aud, role, email)
        values (@id:uuid, '00000000-0000-0000-0000-000000000000',
                'authenticated', 'authenticated', @email)'''),
      parameters: {'id': id, 'email': email},
    );
  }

  await tx.execute('''
    insert into public.organisations (id, name) values ('$orgO1', 'Org One');

    insert into public.projects (id, organisation_id, name, client, tag_prefix)
    values ('$projectA', '$orgO1', 'Project A', 'Client A', 'T-'),
           ('$projectB', '$orgO1', 'Project B', 'Client B', 'T-');

    insert into public.profiles
      (id, display_name, staff_id, email, is_super_admin)
    values
      ('$superId', 'Super', 'S001', 'super@mapskart.test', true),
      ('$adminA', 'Admin A', 'S002', 'admin.a@mapskart.test', false),
      ('$userA', 'User A', 'S003', 'user.a@mapskart.test', false),
      ('$userB', 'User B', 'S004', 'user.b@mapskart.test', false);

    insert into public.project_members
      (project_id, user_id, role, collector_code)
    values ('$projectA', '$adminA', 'admin', 'AD'),
           ('$projectA', '$userA', 'user', 'AR'),
           ('$projectB', '$userB', 'user', 'NB');

    insert into public.zones (id, project_id, name, colour, geom, assigned)
    values ('$zoneA', '$projectA', 'Zone A', '#2E7D32',
      'SRID=4326;POLYGON((101.68 3.13, 101.70 3.13, 101.70 3.15,
                          101.68 3.15, 101.68 3.13))'::extensions.geography,
      array['$userA']::uuid[]);
  ''', queryMode: QueryMode.simple);

  for (final (id, project, collector, tag, zone) in [
    (treeAdminA, projectA, adminA, tagAdminA, zoneA),
    (treeUserA, projectA, userA, tagUserA, zoneA),
    (treeUserB, projectB, userB, tagUserB, null),
  ]) {
    await insertTree(
      tx,
      id: id,
      projectId: project,
      collectorId: collector,
      tag: tag,
      zoneId: zone,
    );
  }

  await tx.execute('set local role "${previousRole.replaceAll('"', '""')}"');
}

/// Inserts a minimal tree row as the current role. Used by the fixture and
/// by tests that need an extra tree.
Future<void> insertTree(
  TxSession tx, {
  required String id,
  required String projectId,
  required String collectorId,
  required String tag,
  String? zoneId,
}) async {
  final record = {
    'id': id,
    'tag': tag,
    'projectId': projectId,
    'collectorId': collectorId,
  };
  await tx.execute(
    Sql.named('''
      insert into public.trees
        (id, project_id, zone_id, collector_id, tag, captured_at, updated_at,
         location, gps_accuracy_m, record)
      values (@id:uuid, @project:uuid, @zone:uuid, @collector:uuid, @tag,
        now(), now(),
        'SRID=4326;POINT(101.69 3.14)'::extensions.geography, 4.5,
        @record:jsonb)'''),
    parameters: {
      'id': id,
      'project': projectId,
      'zone': zoneId,
      'collector': collectorId,
      'tag': tag,
      'record': record,
    },
  );
}
