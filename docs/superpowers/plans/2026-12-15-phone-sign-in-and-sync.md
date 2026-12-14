# Plan 2: Phone Sign-in and Sync Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The phone app gets three things:
- it signs in with real Supabase accounts
- it uploads saved trees and their photos to the M0 server
- it shows records an Admin sent back as a "To fix" list

Species ID on the phone also goes through a server proxy, so the PlantNet
key leaves the app build.

**Architecture:**
- **One boundary:** all server calls go through a single interface,
  `ServerApi` (`lib/core/server/`).
  - `SupabaseServerApi` is the only file that imports `supabase_flutter`.
  - Every feature is unit-tested against `FakeServerApi`.
  - Builds without `SUPABASE_URL` / `SUPABASE_ANON_KEY` keep today's stub
    sign-in and `UnconfiguredSyncService`.
- **Server-side additions** are small:
  - one migration: password-change trigger and tag high-water RPC
  - one Edge Function: `plantnet_identify`

**Tech Stack:**
- Flutter 3.50 / Dart 3.14 and Riverpod 3
- new packages: `supabase_flutter`, `uuid`, `connectivity_plus`
- Supabase: Postgres, Storage, and an Edge Function (Deno/TypeScript)

**Spec:** `docs/superpowers/specs/2026-12-14-web-dashboard-design.md`. This
plan covers the "Phone app changes" and "Sync" sections, and the phone part
of M1.

**Server interfaces already built in M0:** `supabase/migrations/2026121400*`
(see the header comment of `..._300_sync.sql`).
- `my_projects()` returns `project_id, name, role, tag_prefix,
  collector_code, settings`.
- `sync_push(p_project uuid, p_items jsonb)` returns
  `{accepted:[id], rejected:[{id, code}]}`.
  - Each item is `{record, summary, photos:[{kind, path, width, height}],
    device:{name, appVersion}}`.
  - It raises 42501 `not_member`, or 22023 `invalid` when there are more
    than 200 items.
- `my_reviews_since(p_since timestamptz)` returns `tree_id, state, note, at`.
- Photo storage: bucket `tree-photos`, path
  `projects/{project_id}/trees/{tree_id}/{kind}.jpg`, with lower-case uuids
  only.

## Global Constraints

- **Tests:**
  - Existing app tests stay green after every task: `flutter test`, and
    `flutter test --platform chrome`. Two `capture_flow_test.dart` chrome
    tests already fail with pumpAndSettle timeouts on main; they are not
    this plan's to fix, and the rule is "no new chrome failures".
  - `dart test` in `packages/mapskart_core` stays green.
  - `cd supabase/test && dart test .` stays green (or skips without
    `MAPSKART_DB_URL`).
- **Flutter path:** prefix commands with
  `export PATH="$HOME/development/flutter/bin:$PATH"`.
- **Conventions:**
  - Keep the app's existing patterns: very_good_analysis, Riverpod
    providers, `Result`/`Failure` from `mapskart_core`, and every
    user-visible string in `lib/l10n/app_en.arb` (run `flutter gen-l10n`).
  - Dumb widgets.
- **Secrets:**
  - `SUPABASE_URL` and `SUPABASE_ANON_KEY` come from `config/secrets.json`
    via `--dart-define-from-file`. The anon key is public by design.
  - `PLANTNET_API_KEY` moves to a Supabase secret, set by the user with
    `supabase secrets set`.
  - Never commit `config/secrets.json`, `supabase/.env`, the service role
    key or a DB URL.
- **Project URL:** `https://sgysiyimpbdtegykrhhc.supabase.co`. The user gave
  it; it is safe for `config/secrets.example.json`.
- **Record ids:** new records get a lower-case uuid v4 id
  (`const Uuid().v4()`). Photo storage paths use the same lower-case id.
- **Stamping:** every new record carries `projectId` and `collectorId` from
  the active session.
- **Tags:** `{tag_prefix}{collector_code}-{NNNNN}`, 5 digits zero-padded,
  e.g. `T-AR-00012`. The next number is
  `max(local high-water, server high-water) + 1`.
- **Sync payload:**
  - `record` is `TreeRecord.toJson()`, with `createdAt` and `updatedAt`
    replaced by `toUtc().toIso8601String()` (they end in `Z`).
  - `summary` is `TreeSummary.of(r, requiredGpsMeters: settings.requiredGpsAccuracyMeters).toJson()`.
  - `photos` lists the record's uploaded photos.
  - `device` is `{name: <install id>, appVersion: <APP_VERSION or omitted>}`.
- **Batch size:** at most 200 items per `sync_push` call.
- **Synced means confirmed:** a record is marked synced only after all its
  photos are uploaded and `sync_push` lists its id in `accepted`. Never
  delete or alter field data (measurements, photos, species, condition)
  because of a server answer. The one exception is a generated tag rejected
  as `duplicate_tag`, which gets the next number (Task 5).
- **Reviews pull:** call `my_reviews_since(watermark − 5 minutes)`, merge by
  `tree_id` keeping the newest `at`, then store the new watermark as the
  newest `at` seen.
- **Staff ID sign-in (builder's call, see Decisions):** input without `@`
  signs in as `{staffId lower-cased, trimmed}@staff.mapskart.com.my`. Input
  with `@` is used as the email.

## Decisions made in this plan (check these)

- **Staff ID → login email is a fixed rule, not a server lookup.**
  - The spec says the staff ID is "looked up through an RPC". But an RPC
    that returns emails to signed-out callers lets anyone list staff
    emails.
  - An Edge Function that signs in on the phone's behalf would share one IP
    for everyone's sign-ins, so Supabase's per-IP sign-in limit could block
    a whole crew at once.
  - So staff-ID accounts use the login email
    `{staffid}@staff.mapskart.com.my`. The real email, if any, is stored on the
    profile for invites.
  - Plan 3's "create collector" function must create accounts this way.
  - Cost if wrong: one helper (`loginEmailFor`) and the create function
    change.
- **Creating collector accounts** (the service-role Edge Function) moves to
  Plan 3. Only the dashboard uses it. For testing Plan 2, accounts are made
  in the Supabase dashboard plus the seed SQL.
- **Settings, species list and zones from the server** stay in M2, per the
  spec's milestones. Plan 2 pulls only projects and reviews.
- **"Photos on Wi-Fi only":** when it is on and the phone is not on Wi-Fi,
  sync waits. Nothing is sent, the status says so, and records stay queued.
  Records are not sent without their photos.

## Review Focus

1. **Sync fails partway:**
   - A photo upload fails, the push times out, or the app is killed between
     upload and push.
   - Expected: nothing is marked synced, nothing is lost, and the next sync
     finishes the job without re-uploading photos already confirmed.
   - Covered by Task 5: `photo_failure_keeps_record_pending`,
     `push_failure_keeps_record_pending`, `uploaded_photos_not_resent`.
2. **Server rejects one record** (`duplicate_tag`, `invalid`, `not_owner`,
   `wrong_project`).
   - Expected: the other records in the batch still sync. The rejected one
     stays queued with its reason shown, and it is not retried until it is
     edited.
   - Covered by Task 5: `rejected_item_keeps_others_synced`,
     `rejected_item_not_retried_until_edited`.
3. **Records made before sign-in existed** (no project, an old-style id like
   `1734…-12345`, an old tag `T-00012`).
   - Expected: at first sign-in they are adopted into the chosen project with
     a uuid id and a new-style tag, and their photos still open.
   - Covered by Task 4: `legacy_records_adopted_at_first_sign_in`,
     `legacy_photo_keys_still_load`.
4. **Reinstalled phone or second phone, same collector:** local records are
   empty, so numbering would restart and every push would be rejected as
   `duplicate_tag`.
   - Expected: the next tag continues after the server's highest.
   - Covered by Task 1 `tag_high_water_is_max_of_own_tags` and Task 4
     `next_tag_uses_server_high_water`.
5. **Offline or expired session at app start:**
   - Expected: a collector who chose "keep me signed in" opens the app with
     no signal and keeps capturing. Sync reports "offline" or "sign in
     again" and never signs them out by itself.
   - Covered by Task 3: `offline_start_keeps_session`, and Task 5:
     `expired_session_reports_sign_in_again`.

---

### Task 1: Server: password-change flag and tag high-water

**Files:**
- Create: `supabase/migrations/20261215000100_phone.sql`
- Create: `supabase/test/phone_test.dart`
- Modify: `supabase/README.md` (list the new migration in the push order)

**Interfaces:**
- Consumes: M0 tables `profiles.must_change_password`, `projects.tag_prefix`,
  `project_members.collector_code`, `trees.tag/collector_id/project_id`;
  test helpers in `supabase/test/db.dart` (`asUser`, the fixtures used by
  `sync_test.dart`).
- Produces:
  - `public.my_tag_high_water(p_project uuid) returns integer`, granted to
    authenticated.
  - Trigger `on_auth_password_change` on `auth.users`, which sets
    `profiles.must_change_password = false` when `encrypted_password`
    changes.

- [ ] **Step 1: Write the failing tests** in `supabase/test/phone_test.dart`,
  skipping like the other suites when `MAPSKART_DB_URL` is unset:
  - `password_change_clears_must_change_password`:
    - Set up a profile with `must_change_password = true`.
    - As the table owner, run
      `update auth.users set encrypted_password = extensions.crypt('n3w-pass', extensions.gen_salt('bf')) where id = <user>`.
    - Expect the profile's `must_change_password` to be false.
  - `other_auth_updates_keep_must_change_password`: update
    `raw_user_meta_data` only; the flag stays true.
  - `tag_high_water_is_max_of_own_tags`: userA (code `AR`, prefix `T-`) owns
    trees tagged `T-AR-00003` and `T-AR-00012`. As userA,
    `select public.my_tag_high_water(projectA)` returns 12.
  - `tag_high_water_ignores_other_collectors_and_typed_tags`:
    - Add `T-BK-00090` by userB and a typed `OAK-7` by userA.
    - userA still gets 12.
  - `tag_high_water_zero_without_trees`: a member with no trees gets 0.
  - `tag_high_water_zero_for_non_member`: userA asks for projectB and gets 0
    (no error, no leak).
- [ ] **Step 2: Run them and see them fail (or skip without a DB)**

  Run: `cd supabase/test && dart test phone_test.dart`

  Expected: FAIL with "function public.my_tag_high_water does not exist"
  (with a DB), or all tests skipped (without).
- [ ] **Step 3: Write the migration.** Follow the M0 conventions:
  - `security definer` only for the trigger function, with
    `set search_path = ''` and schema-qualified names.
  - `my_tag_high_water` is `security invoker` and `stable`: row-level
    security already limits it to the caller's own rows.
  - It counts only tags that start with exactly
    `tag_prefix || collector_code || '-'` followed by digits only. Compare
    with `left()` / `substr()`, not a regex built from the prefix, so a
    prefix like `T.` can't act as a pattern.
  - Revoke execute from public and anon.
- [ ] **Step 4: Run the tests.**
  - `cd supabase/test && dart analyze && dart test .`: all pass with a DB,
    or all skip without one.
- [ ] **Step 5: Commit**

  ```bash
  git add supabase/migrations/20261215000100_phone.sql supabase/test/phone_test.dart supabase/README.md
  git commit -m "Server: clear must-change-password on password change; tag high-water RPC"
  ```

### Task 2: Server connection boundary in the app

**Files:**
- Modify: `pubspec.yaml`: add `supabase_flutter`, `uuid`, `connectivity_plus`
  with `flutter pub add`, and keep the versions pub picks.
- Create: `lib/core/server/server_config.dart`
- Create: `lib/core/server/server_api.dart` (interface and value types)
- Create: `lib/core/server/supabase_server_api.dart`
- Create: `lib/core/server/unconfigured_server_api.dart`
- Modify: `lib/main.dart`: initialise Supabase only when configured.
- Modify: `config/secrets.example.json`: add `SUPABASE_URL` (the project
  URL above), `SUPABASE_ANON_KEY` ("from Project Settings → API"),
  and `APP_VERSION`; remove `PLANTNET_API_KEY` in Task 7, not now.
- Create: `test/helpers/fake_server_api.dart`
- Test: `test/core/server_config_test.dart`

**Interfaces:**
- Produces (every later task uses these exact names):

```dart
class ServerConfig {
  const ServerConfig({required this.url, required this.anonKey});
  factory ServerConfig.fromEnvironment(); // SUPABASE_URL, SUPABASE_ANON_KEY
  final String url;
  final String anonKey;
  bool get isConfigured; // both non-empty
}
final serverConfigProvider = Provider<ServerConfig>(...);

/// Staff ID → login email (see Global Constraints).
String loginEmailFor(String staffIdOrEmail);

class ServerFailure extends Failure {
  const ServerFailure(super.code, {super.cause});
}
// codes: 'offline', 'invalid_credentials', 'session_expired', 'not_member',
//        'invalid', 'not_configured', 'server'

class Membership {            // one row of my_projects()
  const Membership({required this.projectId, required this.projectName,
    required this.role, required this.tagPrefix, required this.collectorCode});
  final String projectId, projectName, role, tagPrefix, collectorCode;
  // role is 'admin' or 'user'
}
class Profile {
  const Profile({required this.userId, required this.displayName,
    this.staffId, required this.mustChangePassword});
  ...
}
class PushOutcome {
  const PushOutcome({required this.accepted, required this.rejected});
  final Set<String> accepted;
  final Map<String, String> rejected;   // record id → code
}
class ReviewUpdate {
  const ReviewUpdate({required this.treeId, required this.state,
    this.note, required this.at});
  final String treeId; final String state; final String? note;
  final DateTime at;
}

abstract interface class ServerApi {
  String? get currentUserId;            // null when no session
  Future<Result<String, ServerFailure>> signIn(String email, String password);
  Future<Result<void, ServerFailure>> changePassword(String newPassword);
  Future<void> signOut();
  Future<Result<Profile, ServerFailure>> myProfile();
  Future<Result<List<Membership>, ServerFailure>> myProjects();
  Future<Result<int, ServerFailure>> myTagHighWater(String projectId);
  Future<Result<void, ServerFailure>> uploadPhoto(String path, Uint8List jpeg);
  Future<Result<PushOutcome, ServerFailure>> syncPush(
      String projectId, List<Map<String, Object?>> items);
  Future<Result<List<ReviewUpdate>, ServerFailure>> myReviewsSince(DateTime? since);
  Future<Result<Map<String, Object?>, ServerFailure>> plantnetIdentify(
      List<({Uint8List jpeg, String organ})> images);
}
final serverApiProvider = Provider<ServerApi>(...); // Supabase when configured,
                                                    // else UnconfiguredServerApi
```

- `SupabaseServerApi` maps errors as follows:
  - `AuthException` with status 400 → `invalid_credentials`.
  - A refresh failure or a 401 → `session_expired`.
  - `SocketException` / `ClientException` / a timeout → `offline`.
  - `PostgrestException` code `42501` → `not_member`; code `22023` →
    `invalid`.
  - Anything else → `server` with `cause`.
  - `uploadPhoto` uses bucket `tree-photos`, `upsert: true` and
    `contentType: 'image/jpeg'`.
- `UnconfiguredServerApi` returns `Err(ServerFailure('not_configured'))`
  from every call, and `currentUserId` is null.
- `FakeServerApi` (test helper) holds the following, so later tasks never
  need a new fake:
  - public mutable fields for canned answers
  - a `calls` list of `(method, args)`
  - `failNext(String method, ServerFailure f)`

- [ ] **Step 1: Write the failing tests** in `test/core/server_config_test.dart`:
  - `unconfigured_when_url_or_key_empty`:
    - `ServerConfig(url: '', anonKey: 'k').isConfigured` is false.
    - The same with an empty key.
  - `configured_with_both`: `isConfigured` is true.
  - `login_email_for_staff_id`:
    - `loginEmailFor(' AR123 ')` → `ar123@staff.mapskart.com.my`.
    - `loginEmailFor('Siti@Mapskart.com')` → `siti@mapskart.com`.
- [ ] **Step 2: Run them and see them fail:** `flutter test test/core/server_config_test.dart`
- [ ] **Step 3: Implement the files above.** `SupabaseServerApi` takes
  `SupabaseClient` in its constructor; no `Supabase.instance` inside methods.
- [ ] **Step 4: Run the checks.**
  - `flutter analyze` is clean.
  - `flutter test` all passes.
  - `flutter build web --dart-define-from-file=config/secrets.example.json`
    succeeds. This shows the Supabase package compiles for web.
- [ ] **Step 5: Commit**

  ```bash
  git add pubspec.yaml pubspec.lock lib/core/server lib/main.dart config/secrets.example.json test/helpers/fake_server_api.dart test/core/server_config_test.dart
  git commit -m "Add the server boundary: ServerApi, Supabase adapter, config"
  ```

### Task 3: Sign-in, project choice and first password change

**Files:**
- Modify: `lib/features/auth/data/auth_service.dart`: reshape `Session`;
  add `ServerAuthService`; keep `StubAuthService` for unconfigured builds.
- Create: `lib/features/auth/presentation/choose_project_screen.dart`
- Create: `lib/features/auth/presentation/change_password_screen.dart`
- Modify: `lib/core/routes.dart`, `lib/core/router.dart`: add
  `Routes.chooseProject` and `Routes.changePassword`, and the redirects
  below.
- Modify: `lib/features/auth/presentation/sign_in_screen.dart`: messages
  per failure code.
- Modify: everything that reads `Session.role` / `projectName`
  (`settings_widgets.dart`, `project_card.dart`, `map_screen.dart`) to use
  the getters below.
- Modify: `lib/l10n/app_en.arb`
- Test: `test/features/auth/session_test.dart`,
  `test/widget/sign_in_flow_test.dart`

**Interfaces:**
- Consumes: `ServerApi`, `Membership`, `Profile`, `loginEmailFor` (Task 2).
- Produces:

```dart
class Session {
  const Session({required this.userId, required this.displayName,
    this.staffId, required this.memberships, this.activeProjectId,
    this.mustChangePassword = false});
  final String userId;
  final String displayName;
  final String? staffId;
  final List<Membership> memberships;
  final String? activeProjectId;
  final bool mustChangePassword;
  Membership? get active;        // membership for activeProjectId
  String get projectName;        // active?.projectName ?? ''
  String get role;               // active?.role ?? ''
  String get initials;           // unchanged rule
  Session copyWith({String? activeProjectId, bool? mustChangePassword,
    List<Membership>? memberships});
  Map<String, Object?> toJson(); factory Session.fromJson(Map<String, Object?>);
}
// SessionNotifier gains:
Future<Result<Session, AuthFailure>> signIn(String staffIdOrEmail,
    String password, {required bool keepSignedIn});         // existing name
Future<void> chooseProject(String projectId);
Future<Result<void, AuthFailure>> changePassword(String newPassword);
Future<void> refreshMemberships();   // best effort; keeps old list on failure
```

- **Sign-in rule:**
  - `ServerAuthService.signIn` calls `api.signIn(loginEmailFor(input),
    password)`, then `myProfile()` and `myProjects()`.
  - When there are no memberships, it signs out and returns
    `AuthFailure('no_projects')`.
  - With exactly one membership it is chosen automatically; with several,
    `activeProjectId` stays null.
- **Session storage:** it is saved to prefs under `session.v2`. The stored
  v1 session is ignored, and the user signs in again once. With
  `keepSignedIn == false` the session is kept in memory only, and
  `api.signOut()` runs on the next cold start.
- **Router redirect order:**
  1. Signed out → `Routes.signIn`.
  2. `mustChangePassword` → `Routes.changePassword`.
  3. `activeProjectId == null` → `Routes.chooseProject`.
  4. Then the existing rules.
- **Change password:** the new password must be at least 8 characters, and
  the two fields must match. On success `mustChangePassword` becomes false.
  The server flag is cleared by the Task 1 trigger.
- **Chosen project:** the project chooser lists `memberships` by name. The
  Settings profile card gets a "Switch project" action that opens the same
  screen.
- **Role labels** come from l10n: `admin` → "Admin", `user` → "Data
  collector". This replaces the hard-coded "Landscape data collector".
- **Sign-in messages:** each of `invalid_credentials`, `offline`,
  `no_projects` and `missing_credentials` gets its own l10n string.
- **Offline start:** a stored session is restored at start with no network
  call, so offline start works. `refreshMemberships()` runs after start
  without blocking.

- [ ] **Step 1: Write the failing tests:**
  - `session_test.dart`:
    - `session_round_trips_json`.
    - `single_membership_is_chosen_automatically`, using `FakeServerApi`
      with 1 membership.
    - `several_memberships_need_a_choice`.
    - `no_memberships_fails_and_signs_out`: expects `api.calls` to contain
      `signOut`.
    - `invalid_credentials_maps_to_auth_failure`.
    - `offline_start_keeps_session`: build the notifier from prefs holding a
      v2 session while `FakeServerApi` fails every call with `offline`;
      `state` is the stored session.
    - `legacy_v1_session_is_ignored`.
  - `sign_in_flow_test.dart` (widget, `FakeServerApi` with 2 memberships):
    - `sign_in_then_choose_project_reaches_home`: type staff ID and
      password, tap Sign in, see the chooser, tap the second project, land
      on Home showing that project's name.
    - `must_change_password_blocks_home_until_changed`: the profile has
      `mustChangePassword: true`. A password with fewer than 8 characters
      shows an error; a valid one reaches Home.
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.** Keep `authServiceProvider` returning
  `StubAuthService` when `!serverConfigProvider.isConfigured`. The stub
  produces one membership: `POC Nilai`, role `user`, prefix `T-`, code
  `XX`, and project id `00000000-0000-4000-8000-000000000001`.
- [ ] **Step 4: Run the checks:** `flutter analyze`, `flutter test`, and
  `flutter test --platform chrome`, with no new failures.
- [ ] **Step 5: Commit**

  ```bash
  git add lib test lib/l10n
  git commit -m "Real sign-in: memberships, project choice, first password change"
  ```

### Task 4: Record identity: uuid ids, stamping, tags, adopting old records

**Files:**
- Modify: `lib/features/trees/data/tree_repository.dart`
- Create: `lib/features/trees/data/tag_counter.dart`
- Create: `lib/features/trees/data/legacy_adoption.dart`
- Modify: `lib/features/capture/presentation/capture_notifier.dart`: pass the
  session into `newDraft`.
- Modify: `lib/features/auth/data/auth_service.dart`: after a project is
  chosen, run adoption and refresh the high-water mark.
- Test: `test/data/tree_repository_test.dart` (extend),
  `test/data/tag_counter_test.dart`, `test/data/legacy_adoption_test.dart`

**Interfaces:**
- Consumes: `Session.active` (Task 3), `ServerApi.myTagHighWater` (Task 2).
- Produces:

```dart
// TreeRepository
TreeRecord newDraft({required HeightMethod heightMethod,
  required Membership project, required String collectorId});
Future<Result<void, PersistFailure>> replaceAll(List<TreeRecord> records);

class TagCounter {                     // prefs key 'tag.high.<projectId>'
  TagCounter(SharedPreferences prefs);
  int highWater(String projectId);
  Future<void> raiseTo(String projectId, int n);   // never lowers
  static String format(Membership m, int n);       // 'T-AR-00012'
  static int? numberOf(Membership m, String tag);  // null if not this series
}
final tagCounterProvider = Provider<TagCounter>(...);

/// Records with projectId == null get the active project and the user, an
/// uuid id when the old id is not a uuid, and a new-style tag when the old
/// tag matches ^T-\d+$. Photo keys in record.photos are kept as they are.
List<TreeRecord> adoptLegacy(List<TreeRecord> records,
  {required Membership project, required String collectorId,
   required int Function() nextNumber, required String Function() newId});
```

- **Next number:** `newDraft` takes the next number from
  `max(TagCounter.highWater, the highest local tag in this project's
  series) + 1`. It raises the counter when the draft is first saved, not
  when it is created, so an abandoned draft doesn't burn a number.
- **High-water refresh:** after a project is chosen, and before each sync,
  call `raiseTo(project, await api.myTagHighWater(project))`. On failure,
  keep the local value.
- **Typed tags:** a typed or edited tag stays as it is; it is not
  renumbered.

- [ ] **Step 1: Write the failing tests:**
  - `new_draft_has_uuid_and_stamps`: the id matches
    `^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$`;
    `projectId` and `collectorId` are set; the tag is `T-AR-00001` on an
    empty store.
  - `next_tag_uses_server_high_water`: `highWater` is 41 → the tag is
    `T-AR-00042`.
  - `next_tag_ignores_other_projects_and_typed_tags`.
  - `abandoned_draft_does_not_burn_a_number`.
  - `tag_counter_never_lowers`.
  - `number_of_parses_only_own_series`:
    - `numberOf(m, 'T-AR-00012')` is 12.
    - `'T-BK-00012'` gives null.
    - `'T-AR-12x'` gives null.
  - `legacy_records_adopted_at_first_sign_in`:
    - Input: two records with no project, ids `1734000000000-42` and
      `1734000000001-7`, tags `T-00001` and `T-00002`.
    - Output: uuid ids, the chosen project and collector, tags
      `T-AR-00001` and `T-AR-00002` (via `nextNumber`).
    - `photos` maps are unchanged.
    - Records that already have a `projectId` are untouched.
  - `legacy_photo_keys_still_load`: after adoption, the `photoBytesProvider`
    lookup for each `record.photos` value returns the original bytes,
    using an in-memory `PhotoStorage`.
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
  - Adoption runs once per sign-in, inside `chooseProject`, through
    `TreeRepository.replaceAll`.
  - It raises the counter to the highest number it used.
- [ ] **Step 4: Run the checks:** `flutter analyze`, `flutter test`, chrome,
  with no new failures.
- [ ] **Step 5: Commit**

  ```bash
  git add lib test
  git commit -m "Records get uuid ids, project and collector, and per-collector tags"
  ```

### Task 5: Upload: photos, then records

**Files:**
- Modify: `lib/features/sync/sync_service.dart`: add `ServerSyncService`,
  keep `UnconfiguredSyncService`, and add a `SyncStatus` provider.
- Create: `lib/features/sync/sync_payload.dart`
- Create: `lib/features/sync/sync_ledger.dart`
- Create: `lib/features/sync/install_id.dart`
- Create: `lib/features/sync/auto_sync.dart`
- Modify: `lib/features/settings/presentation/settings_screen.dart` and
  `lib/features/home/widgets/home_header.dart`: show the states below.
- Modify: `lib/l10n/app_en.arb`
- Test: `test/sync/sync_payload_test.dart`, `test/sync/sync_service_test.dart`,
  `test/sync/sync_ledger_test.dart`

**Interfaces:**
- Consumes: `ServerApi.uploadPhoto/syncPush` (Task 2), `Session.active`
  (Task 3), `TreeSummary.of` (core), `TagCounter` (Task 4),
  `photoStorageProvider`, `settingsProvider` (`autoSync`,
  `photosOnWifiOnly`, `requiredGpsAccuracyMeters`).
- Produces:

```dart
Map<String, Object?> syncItem(TreeRecord r, {required double requiredGpsMeters,
  required List<Map<String, Object?>> photos, required String installId,
  String? appVersion});
String photoPath(String projectId, String treeId, PhotoKind kind);
  // 'projects/$projectId/trees/$treeId/${kind.name}.jpg', lower-case

class SyncLedger {   // prefs key 'sync.ledger.v1', JSON
  SyncLedger(SharedPreferences prefs);
  bool photoUploaded(String treeId, PhotoKind kind, String photoKey);
  Future<void> markPhotoUploaded(String treeId, PhotoKind kind, String photoKey);
  String? rejection(String treeId);            // code, or null
  DateTime? rejectedAt(String treeId);         // record.updatedAt when rejected
  Future<void> markRejected(String treeId, String code, DateTime updatedAt);
  Future<void> clear(String treeId);           // after accepted
}

/// What the header and Settings show.
sealed class SyncState { }   // Idle, Running, WaitingForWifi, Offline,
                             // SignInAgain, NeedsAttention(int count), Done(int)
final syncStatusProvider = NotifierProvider<SyncStatusNotifier, SyncState>(...);
```

- **What a sync does**, for the records in the active project that are
  saved and not synced:
  1. Skip records that were rejected and haven't been edited since
     (`rejectedAt == record.updatedAt`).
  2. If `photosOnWifiOnly` is on and the phone is not on Wi-Fi
     (`connectivity_plus`), stop with `WaitingForWifi`.
  3. For each record, upload each `record.photos` entry not yet in the
     ledger.
     - Read the bytes from `PhotoStorage.load(key)`. If they are missing,
       skip that photo and leave it out of `photos`.
     - On failure, leave the record unsynced and continue with the next
       record.
  4. Send the records whose photos are all uploaded in chunks of 200. Each
     item is `syncItem(...)`, whose `photos` list holds
     `{kind, path, width: null, height: null}`.
  5. Accepted ids: `markSynced` plus `ledger.clear`. Rejected ids:
     `ledger.markRejected(id, code, record.updatedAt)`.
  6. A rejection with `duplicate_tag` on a tag in the collector's own
     generated series (`TagCounter.numberOf` is not null) is handled
     differently: the record is saved again with the next number. That
     changes `updatedAt`, so the next sync retries it. A typed tag waits
     for an edit, like the other codes. (The phone has no tag field today,
     so typed tags only come from later work.)
- **Failure codes:**
  - `not_member` on a whole call stops the sync with `NeedsAttention`.
  - `session_expired` → `SignInAgain`.
  - `offline` → `Offline`.
- **Triggers:**
  - The "Sync now" button.
  - When `autoSync` is on: after a record is saved, when the app resumes,
    and when connectivity changes to online.
  - Only one sync runs at a time; a trigger during a run is dropped.
- **Unconfigured builds:** they keep `UnconfiguredSyncService` and the
  existing "not configured" message.

- [ ] **Step 1: Write the failing tests:**
  - `sync_payload_test.dart`:
    - `timestamps_are_utc_with_z`: a record with local times → both end in
      `Z` and parse to the same instant.
    - `summary_and_device_are_included`: `device.name` is the install id;
      `appVersion` is omitted when null.
    - `photo_path_is_lower_case`: an id with upper-case letters gives a path
      in lower case.
  - `sync_service_test.dart` (`FakeServerApi`, in-memory `PhotoStorage`,
    `SharedPreferences.setMockInitialValues`):
    - `uploads_photos_then_pushes_and_marks_synced`: the `calls` order is
      the 2 `uploadPhoto` calls, then 1 `syncPush`; the record becomes
      synced.
    - `photo_failure_keeps_record_pending`: `failNext('uploadPhoto',
      offline)` → no `syncPush` for that record; still unsynced.
    - `push_failure_keeps_record_pending`.
    - `uploaded_photos_not_resent`: the second sync after a push failure
      makes 0 `uploadPhoto` calls.
    - `rejected_item_keeps_others_synced`: 3 records, 1 rejected as
      `duplicate_tag` → 2 synced, 1 with ledger rejection `duplicate_tag`.
    - `rejected_item_not_retried_until_edited`: for an `invalid` rejection,
      the next sync makes no push for it; after `put` (a new updatedAt) it
      is pushed again.
    - `duplicate_generated_tag_is_renumbered`: `T-AR-00005` is rejected
      as `duplicate_tag` while the high-water mark is 9. The record now has
      `T-AR-00010` and is unsynced, and the next sync pushes it.
    - `batches_of_200`: 450 records → 3 `syncPush` calls of 200, 200 and 50.
    - `waits_for_wifi_when_photos_wifi_only`: a fake connectivity on mobile
      → `WaitingForWifi`, and no calls.
    - `expired_session_reports_sign_in_again`.
    - `only_active_project_records_are_sent`.
    - `concurrent_trigger_is_dropped`.
  - `sync_ledger_test.dart`: the ledger round-trips through prefs, and
    `clear` removes both photos and the rejection.
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
  - Wrap `connectivity_plus` in a small `Connectivity`-like provider so
    tests can fake it.
  - The install id is a uuid v4 stored once under prefs `install.id`.
  - `APP_VERSION` comes from `String.fromEnvironment`.
- [ ] **Step 4: Run the checks:** `flutter analyze`, `flutter test`, chrome,
  with no new failures.
- [ ] **Step 5: Commit**

  ```bash
  git add lib test
  git commit -m "Sync: upload photos and records to Supabase, with retries and rejections"
  ```

### Task 6: Reviews pull and the "To fix" list

**Files:**
- Create: `lib/features/reviews/review_store.dart`
- Create: `lib/features/reviews/to_fix_section.dart` (Home widget)
- Modify: `lib/features/sync/sync_service.dart`: pull reviews after each
  push (also when there was nothing to push).
- Modify: `lib/features/home/home_screen.dart`: show `ToFixSection` above
  the list when it is not empty. Before opening a record whose review state
  is `approved`, show a confirm dialog.
- Modify: `lib/features/home/widgets/tree_list_tile.dart`: add a state chip
  (Approved / Sent back / Resubmitted).
- Modify: `lib/l10n/app_en.arb`
- Test: `test/reviews/review_store_test.dart`, `test/widget/to_fix_test.dart`

**Interfaces:**
- Consumes: `ServerApi.myReviewsSince` (Task 2), the sync run (Task 5).
- Produces:

```dart
class ReviewStore {            // prefs keys 'reviews.v1', 'reviews.watermark'
  ReviewStore(SharedPreferences prefs);
  ReviewUpdate? latest(String treeId);
  DateTime? get watermark;
  Future<void> merge(List<ReviewUpdate> updates); // newest `at` per tree wins;
                                                  // watermark = max at seen
}
final reviewStoreProvider = Provider<ReviewStore>(...);
final reviewsProvider = StreamProvider<Map<String, ReviewUpdate>>(...);
final toFixProvider = Provider<List<TreeRecord>>(...);
  // records whose latest state is 'sent_back' and whose updatedAt is
  // not after that review's `at` (not yet edited since it was sent back)
```

- **Pull:** call
  `myReviewsSince(watermark == null ? null : watermark - 5 minutes)`. A
  failed pull is silent; the next sync tries again.
- **"To fix" list:** each item shows the tag, the note and when it was sent
  back. Tapping opens the record for editing, the same way the list does
  today. When the edited record is saved and synced, the server marks it
  `resubmitted`, and the next pull removes it from the list.
- **Approved warning:** the dialog text says the record is approved, and
  that saving changes sends it back to review. "Edit anyway" opens it;
  "Cancel" does nothing.

- [ ] **Step 1: Write the failing tests:**
  - `review_store_test.dart`:
    - `merge_keeps_newest_per_tree`.
    - `watermark_is_max_at`.
    - `pull_overlaps_watermark_by_5_minutes`: `FakeServerApi` records the
      `since` arg; it equals the stored watermark minus 5 minutes.
    - `first_pull_asks_for_everything`: `since` is null.
    - `duplicate_rows_from_overlap_are_harmless`.
  - `to_fix_test.dart` (widget):
    - `sent_back_record_shows_with_note`.
    - `edited_after_send_back_leaves_list`.
    - `approved_record_asks_before_editing`: Cancel stays on Home; "Edit
      anyway" opens the review screen.
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the checks:** `flutter analyze`, `flutter test`, chrome,
  with no new failures.
- [ ] **Step 5: Commit**

  ```bash
  git add lib test
  git commit -m "Pull reviews; To fix list; confirm before editing approved records"
  ```

### Task 7: PlantNet through the server

**Files:**
- Create: `supabase/functions/plantnet_identify/index.ts` (HTTP wiring only)
- Create: `supabase/functions/plantnet_identify/handler.ts` (pure logic,
  with injected `fetch` and key)
- Create: `supabase/functions/plantnet_identify/handler_test.ts`
- Modify: `supabase/README.md`: deploy steps and the secret.
- Modify: `lib/features/capture/services/species_identifier.dart`: add
  `ServerPlantNetIdentifier`. The provider picks it when the server is
  configured, and keeps `PlantNetIdentifier` for unconfigured builds.
- Modify: `config/secrets.example.json`: drop `PLANTNET_API_KEY` and add a
  note that it is now a Supabase secret.
- Test: `test/services/server_plantnet_identifier_test.dart`

**Interfaces:**
- Consumes: `ServerApi.plantnetIdentify` (Task 2); the existing PlantNet
  response parsing in `PlantNetIdentifier` (move it to a shared top-level
  function `parsePlantNetResults(Map<String, Object?>)`, which both
  identifiers use).
- Produces:
  - **Edge Function `plantnet_identify`:**
    - It needs a signed-in user (`verify_jwt` on, the default).
    - Body: `{images: [{data: <base64 jpeg>, organ: 'leaf'|'bark'|'flower'|'fruit'|'auto'}], project?: string}`.
    - It holds 1–5 images, each decoded image at most 5 MB.
    - It forwards to `https://my-api.plantnet.org/v2/identify/{project ?? 'k-malesia'}`
      with `api-key` from `Deno.env.get('PLANTNET_API_KEY')`, plus
      `lang=en` and `nb-results=3`.
    - It returns PlantNet's JSON with its status code.
    - Errors: 400 `{error:'invalid'}` for a bad body; 503
      `{error:'not_configured'}` when there is no key; 502
      `{error:'upstream'}` on a network failure.
    - The key never appears in a response or a log line.
  - `ServerApi.plantnetIdentify` base64-encodes and calls
    `functions.invoke('plantnet_identify', body: ...)`.

- [ ] **Step 1: Write the failing tests:**
  - `handler_test.ts` (Deno, fake `fetch`):
    - `forwards_images_and_key`.
    - `default_project_is_k_malesia`.
    - `rejects_empty_or_six_images`.
    - `rejects_oversize_image`.
    - `missing_key_is_503`.
    - `key_not_in_error_body`.
    - `upstream_failure_is_502`.
  - `server_plantnet_identifier_test.dart`:
    - `parses_suggestions_from_proxy` uses a canned PlantNet JSON from the
      existing `plantnet_identifier_test.dart`.
    - `offline_maps_to_identify_failure`.
    - `not_configured_maps_to_not_configured`.
- [ ] **Step 2: Run them and see them fail.**
  - Dart: `flutter test test/services/`.
  - Deno: `deno test supabase/functions/plantnet_identify/`. **Deno is not
    installed:** the controller asks the user before downloading it. If the
    user declines, the Deno tests are written but marked "not run" in the
    report.
- [ ] **Step 3: Implement.** Keep `PlantNetIdentifier` working for
  unconfigured builds, so existing tests stay green.
- [ ] **Step 4: Run the checks:** `flutter analyze`, `flutter test`, chrome,
  with no new failures, plus the Deno tests if Deno is present.
- [ ] **Step 5: Commit**

  ```bash
  git add supabase/functions supabase/README.md lib test config/secrets.example.json
  git commit -m "PlantNet species ID goes through a server function; key leaves the app"
  ```

## After the plan: checks against the real project

These steps need the user's Supabase project, so they are not tasks:
- **User:**
  1. Approves the Supabase CLI download, runs `supabase link`, and sets
     `MAPSKART_DB_URL` (the direct 5432 connection) in their own shell.
  2. Runs `cd supabase/test && dart test .`. Every M0 and Plan 2 database
     test must pass before `supabase db push`.
  3. Runs `supabase secrets set PLANTNET_API_KEY=...` and
     `supabase functions deploy plantnet_identify`.
- **The user and Claude together**, with seed data (one Admin, one
  collector with staff ID `AR123` → `ar123@staff.mapskart.com.my`):
  1. Sign in on a phone (or in Chrome) and capture 2 trees offline.
  2. Sync, then check the trees, photos and QC rows in the Supabase table
     editor.
  3. Send one back from SQL (`insert into reviews ...`), sync again, and
     see it in "To fix".
  4. Fix it, sync, and see the state `resubmitted`.

## Carried forward from Plan 2

**Decisions made during the build:**
- **Tests follow the new behaviour.** Old tests expecting tags like
  `T-00001` and the old sign-in data were updated to match the new
  behaviour.
- **Deno tests not run.** The Edge Function's Deno tests are written but
  have not run, because Deno is not installed. The first `deno test` or
  deploy checks them.
- **SQL not run.** The SQL was reviewed by reading; no database was
  available. It runs for the first time with `supabase/test` against the
  real project.
- **Photo paths.** Only the ids in a photo path are lower-cased. The kind
  keeps its name, e.g. `fullTree.jpg`.
- **Rejection reasons are shown on Home now,** instead of waiting for a
  later plan.
- **The public web deploy no longer includes the PlantNet key,** so it has
  no species ID until it is set up with a server.
- **The PlantNet key must be rotated.** The old one was in the public web
  build.

**To fix before the first field release:**
- On the first `supabase db push`:
  - Check that the `auth.users` password trigger works on hosted Supabase.
  - Check how `verify_jwt` behaves with the project's key type.
- On the first deploy, check the Edge Function's `Uint8Array<ArrayBuffer>`
  type. It needs Deno 2.2 or later.
- A tree open in capture when a cold-start refresh removes its project
  sends the collector to the project chooser, and the unsaved step is lost.

**Plan 3:**
- An Admin password reset must set `must_change_password` back to true.

**Deferred minors:**
- **Sign-in:**
  - Server 5xx shows as offline.
  - A 401 at sign-in reads as "session expired".
  - A weak-password 422 and a Storage expired-JWT 400/403 map to `server`.
    Check both live.
  - The change-password offline message reuses the sign-in text.
  - An unknown role is shown raw.
  - The cold-start ephemeral `signOut` is not awaited.
- **Tags and adoption:**
  - Tag numbering is per project, not per user. On a shared phone, B's
    series can jump; tags stay unique.
  - Tags longer than 9 digits are ignored.
  - `_set` calls are not serialized.
  - There is no adoption retry at cold start.
  - A late adoption can duplicate a record that is open in capture.
  - `startNew` does nothing, silently, when no project is set.
  - `_unsavedNumbers` leaks.
- **Sync:**
  - The "Sync now" snackbar can show the follow-up pass's count, or 0
    after a stop caused by a user change.
  - A user change in the middle of a push marks a `duplicate_tag` record as
    rejected instead of skipping it.
  - Activation causes one redundant follow-up run.
  - `SyncLedger` grows without limit and needs pruning.
  - `SyncLedger._changes` is never closed.
  - `syncLedgerRevisionProvider` has a gap between yielding and
    subscribing.
  - A photo whose bytes are missing is dropped.
  - Tree views recompute on every photo upload.
  - A rejected row keeps the "ready" border.
- **Reviews:**
  - When two reviews have the same `at`, the first one is kept.
  - Dates are shown month first.
  - Clock skew can mislabel "edited".
- **PlantNet:**
  - A 404 for an unknown PlantNet `project` reads as "no match".
  - A URL-encoded key is not redacted.
  - The gate test mirrors the constant through a helper.
- **Tests:**
  - Missing tests:
    - a prefix containing pattern characters
    - a 400 with no code
    - the `maybeSingle` null path
    - timeouts and idempotent writes
    - the ledger after rejected → accepted
    - a chunk-2 failure
  - `FakeServerApi` has a single `failNext` slot.
  - `sign_in_then_choose_project_reaches_home` failed once in 8 full-suite
    runs. It passes on its own.
- **Comment:** `phone.sql` should name `profiles_guard_update`.
