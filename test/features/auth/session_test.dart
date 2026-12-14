import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/core/server/server_config.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_server_api.dart';

const _p1 = Membership(
  projectId: '11111111-1111-4111-8111-111111111111',
  projectName: 'POC Nilai',
  role: 'user',
  tagPrefix: 'T-',
  collectorCode: 'AR',
);
const _p2 = Membership(
  projectId: '22222222-2222-4222-8222-222222222222',
  projectName: 'Putrajaya Park',
  role: 'admin',
  tagPrefix: 'PJ-',
  collectorCode: 'AR',
);

const _session = Session(
  userId: 'user-1',
  displayName: 'Ahmad Rahman',
  staffId: 'AR123',
  memberships: [_p1, _p2],
  activeProjectId: '22222222-2222-4222-8222-222222222222',
);

Future<(ProviderContainer, FakeServerApi)> _container(
  Map<String, Object> prefsValues, {
  FakeServerApi? api,
}) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  final fake = api ?? FakeServerApi();
  final container = ProviderContainer.test(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      serverConfigProvider.overrideWithValue(
        const ServerConfig(url: 'https://x.supabase.co', anonKey: 'k'),
      ),
      serverApiProvider.overrideWithValue(fake),
    ],
  );
  return (container, fake);
}

void main() {
  test('session_round_trips_json', () {
    final json = jsonDecode(jsonEncode(_session.toJson())) as Map;
    final back = Session.fromJson(json.cast<String, Object?>());
    expect(back.toJson(), _session.toJson());
    expect(back.userId, 'user-1');
    expect(back.staffId, 'AR123');
    expect(back.memberships, hasLength(2));
    expect(back.active?.tagPrefix, 'PJ-');
    expect(back.projectName, 'Putrajaya Park');
    expect(back.role, 'admin');
    expect(back.initials, 'AR');
    expect(back.mustChangePassword, isFalse);
  });

  test('single_membership_is_chosen_automatically', () async {
    final (c, api) = await _container({});
    api.projects = const [_p1];
    final result = await c
        .read(sessionProvider.notifier)
        .signIn(' AR123 ', 'pw', keepSignedIn: true);
    expect(result, isA<Ok<Session, AuthFailure>>());
    expect(api.calls.first.$1, 'signIn');
    expect(api.calls.first.$2, ['ar123@staff.mapskart.com.my', 'pw']);
    expect(api.methodsCalled, containsAll(['myProfile', 'myProjects']));
    final s = c.read(sessionProvider)!;
    expect(s.activeProjectId, _p1.projectId);
    expect(s.displayName, 'Ahmad Rahman');
  });

  test('several_memberships_need_a_choice', () async {
    final (c, api) = await _container({});
    api.projects = const [_p1, _p2];
    await c
        .read(sessionProvider.notifier)
        .signIn('AR123', 'pw', keepSignedIn: true);
    final s = c.read(sessionProvider)!;
    expect(s.activeProjectId, isNull);
    expect(s.memberships, hasLength(2));

    await c.read(sessionProvider.notifier).chooseProject(_p2.projectId);
    expect(c.read(sessionProvider)!.projectName, 'Putrajaya Park');
  });

  test('no_memberships_fails_and_signs_out', () async {
    final (c, api) = await _container({});
    api.projects = const [];
    final result = await c
        .read(sessionProvider.notifier)
        .signIn('AR123', 'pw', keepSignedIn: true);
    expect(result, isA<Err<Session, AuthFailure>>());
    expect((result as Err<Session, AuthFailure>).failure.code, 'no_projects');
    expect(api.methodsCalled, contains('signOut'));
    expect(c.read(sessionProvider), isNull);
  });

  test('invalid_credentials_maps_to_auth_failure', () async {
    final (c, api) = await _container({});
    api.passwords = {'ar123@staff.mapskart.com.my': 'right'};
    final result = await c
        .read(sessionProvider.notifier)
        .signIn('AR123', 'wrong', keepSignedIn: true);
    expect(
      (result as Err<Session, AuthFailure>).failure.code,
      'invalid_credentials',
    );
    expect(c.read(sessionProvider), isNull);
  });

  test('offline_start_keeps_session', () async {
    final api = FakeServerApi();
    for (final m in ['signIn', 'myProfile', 'myProjects', 'changePassword']) {
      api.failNext(m, const ServerFailure('offline'));
    }
    final (c, _) = await _container({
      'session.v2': jsonEncode(_session.toJson()),
    }, api: api);
    expect(c.read(sessionProvider)?.toJson(), _session.toJson());
    // Let the background refresh run and fail.
    await pumpEventQueue();
    expect(c.read(sessionProvider)?.toJson(), _session.toJson());
    expect(api.methodsCalled, isNot(contains('signOut')));
  });

  test('legacy_v1_session_is_ignored', () async {
    final (c, _) = await _container({
      'session.v1':
          '{"staffId":"a","displayName":"a","role":"r","projectName":"P"}',
    });
    expect(c.read(sessionProvider), isNull);
    await pumpEventQueue();
    expect(
      c.read(sharedPreferencesProvider).containsKey('session.v1'),
      isFalse,
      reason: 'the old key is removed',
    );
  });

  test('not_kept_session_signs_out_on_next_cold_start', () async {
    final (c, api) = await _container({});
    await c
        .read(sessionProvider.notifier)
        .signIn('AR123', 'pw', keepSignedIn: false);
    expect(c.read(sessionProvider), isNotNull);
    final prefs = c.read(sharedPreferencesProvider);
    expect(prefs.getString('session.v2'), isNull);

    // Cold start: a new container over the same prefs.
    final api2 = FakeServerApi();
    final c2 = ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        serverConfigProvider.overrideWithValue(
          const ServerConfig(url: 'https://x.supabase.co', anonKey: 'k'),
        ),
        serverApiProvider.overrideWithValue(api2),
      ],
    );
    expect(c2.read(sessionProvider), isNull);
    await pumpEventQueue();
    expect(api2.methodsCalled, contains('signOut'));
    expect(api.methodsCalled, isNot(contains('signOut')));
  });

  test('change_password_clears_flag_and_checks_length', () async {
    final (c, api) = await _container({});
    api.profile = const Profile(
      userId: 'user-1',
      displayName: 'Ahmad Rahman',
      staffId: 'AR123',
      mustChangePassword: true,
    );
    final n = c.read(sessionProvider.notifier);
    await n.signIn('AR123', 'pw', keepSignedIn: true);
    expect(c.read(sessionProvider)!.mustChangePassword, isTrue);

    final short = await n.changePassword('short');
    expect((short as Err<void, AuthFailure>).failure.code, 'too_short');
    expect(api.methodsCalled, isNot(contains('changePassword')));

    api.failNext('changePassword', const ServerFailure('server'));
    final rejected = await n.changePassword('long-enough');
    expect((rejected as Err<void, AuthFailure>).failure.code, 'server');
    expect(c.read(sessionProvider)!.mustChangePassword, isTrue);

    final ok = await n.changePassword('long-enough');
    expect(ok, isA<Ok<void, AuthFailure>>());
    expect(c.read(sessionProvider)!.mustChangePassword, isFalse);
    final stored = c.read(sharedPreferencesProvider).getString('session.v2')!;
    expect(stored, contains('"mustChangePassword":false'));
  });

  test('refresh_memberships_keeps_old_list_on_failure', () async {
    final (c, api) = await _container({});
    api.projects = const [_p1, _p2];
    final n = c.read(sessionProvider.notifier);
    await n.signIn('AR123', 'pw', keepSignedIn: true);
    await n.chooseProject(_p2.projectId);

    api.failNext('myProjects', const ServerFailure('offline'));
    await n.refreshMemberships();
    expect(c.read(sessionProvider)!.memberships, hasLength(2));

    api.projects = const [_p1];
    await n.refreshMemberships();
    final s = c.read(sessionProvider)!;
    expect(s.memberships, hasLength(1));
    // The active project is gone; the only one left is chosen.
    expect(s.activeProjectId, _p1.projectId);
  });

  test('stub_service_gives_one_membership', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer.test(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    await c
        .read(sessionProvider.notifier)
        .signIn('aina', 'x', keepSignedIn: true);
    final s = c.read(sessionProvider)!;
    expect(s.activeProjectId, '00000000-0000-4000-8000-000000000001');
    expect(s.projectName, 'POC Nilai');
    expect(s.role, 'user');
    expect(s.active?.tagPrefix, 'T-');
    expect(s.active?.collectorCode, 'XX');
  });
}
