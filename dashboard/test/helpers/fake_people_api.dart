import 'package:mapskart_core/mapskart_core.dart';
import 'package:mapskart_dashboard/core/api_failure.dart';
import 'package:mapskart_dashboard/features/people/people_api.dart';
import 'package:mapskart_dashboard/features/shell/scope_controller.dart';

ProjectRole _r(String id, String name, MemberRole role) =>
    (projectId: id, projectName: name, role: role);

/// The people of the fake organisation: a Super Admin, Farah (Admin of
/// Alpha), Aiman (a staff-ID collector in Alpha), Nurul (invited by email
/// to Alpha) and Daniel (Admin of Beta, User in Alpha).
List<Person> fakePeople() => [
  const Person(
    userId: 's1',
    displayName: 'Nadia Hassan',
    email: 'nadia@example.com',
    isSuperAdmin: true,
    roles: [],
  ),
  Person(
    userId: 'u1',
    displayName: 'Farah Kamal',
    email: 'farah@example.com',
    roles: [_r('p1', 'Alpha', MemberRole.admin)],
    lastActive: DateTime.utc(2026, 12, 15, 8),
  ),
  Person(
    userId: 'u2',
    displayName: 'Aiman Rahim',
    staffId: 'AR01',
    roles: [_r('p1', 'Alpha', MemberRole.user)],
    lastActive: DateTime.utc(2026, 12, 15, 7),
  ),
  Person(
    userId: 'u3',
    displayName: 'Nurul Aisyah',
    email: 'nurul@example.com',
    roles: [_r('p1', 'Alpha', MemberRole.user)],
    invited: true,
  ),
  Person(
    userId: 'u4',
    displayName: 'Daniel Lee',
    email: 'daniel@example.com',
    roles: [
      _r('p2', 'Beta', MemberRole.admin),
      _r('p1', 'Alpha', MemberRole.user),
    ],
  ),
];

/// An in-memory [PeopleApi] that records every write.
class FakePeopleApi implements PeopleApi {
  FakePeopleApi({List<Person>? people}) : people = people ?? fakePeople();

  List<Person> people;

  /// When set, every write fails with it.
  ApiFailure? writeFailure;

  /// What [resetPassword] reports when it works.
  ResetOutcome resetOutcome = ResetOutcome.done;

  final List<NewPerson> creates = [];
  final List<({String userId, String password})> resets = [];
  final List<({String projectId, String userId})> removes = [];
  final List<({String projectId, String userId, MemberRole role})> roleSets =
      [];
  final List<({String projectId, String userId, MemberRole role})> adds = [];

  List<OrgCandidate> candidates = const [
    OrgCandidate(userId: 'u9', displayName: 'Lim Wei', staffId: 'LW02'),
  ];

  @override
  Future<Result<List<Person>, ApiFailure>> list(ProjectScope scope) async {
    final id = scope.projectId;
    return Ok([
      for (final p in people)
        if (id == null || p.roles.any((r) => r.projectId == id)) p,
    ]);
  }

  @override
  Future<Result<({String userId, String code}), ApiFailure>> createCollector(
    NewPerson person,
  ) async {
    creates.add(person);
    if (writeFailure case final f?) return Err(f);
    return const Ok((userId: 'new-1', code: 'NB'));
  }

  @override
  Future<Result<String, ApiFailure>> addExisting(
    String projectId,
    String userId,
    MemberRole role,
  ) async {
    adds.add((projectId: projectId, userId: userId, role: role));
    if (writeFailure case final f?) return Err(f);
    return const Ok('LW');
  }

  @override
  Future<Result<List<OrgCandidate>, ApiFailure>> orgCandidates(
    String projectId,
  ) async => Ok(candidates);

  @override
  Future<Result<void, ApiFailure>> setRole(
    String projectId,
    String userId,
    MemberRole role,
  ) async {
    roleSets.add((projectId: projectId, userId: userId, role: role));
    if (writeFailure case final f?) return Err(f);
    return const Ok(null);
  }

  @override
  Future<Result<void, ApiFailure>> remove(
    String projectId,
    String userId,
  ) async {
    removes.add((projectId: projectId, userId: userId));
    if (writeFailure case final f?) return Err(f);
    people = [
      for (final p in people)
        if (p.userId != userId)
          p
        else
          p.withRoles([
            for (final r in p.roles)
              if (r.projectId != projectId) r,
          ]),
    ];
    return const Ok(null);
  }

  @override
  Future<Result<ResetOutcome, ApiFailure>> resetPassword(
    String userId,
    String tempPassword,
  ) async {
    resets.add((userId: userId, password: tempPassword));
    if (writeFailure case final f?) return Err(f);
    return Ok(resetOutcome);
  }
}
