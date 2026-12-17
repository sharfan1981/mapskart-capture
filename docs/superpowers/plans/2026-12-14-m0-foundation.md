# M0 Foundation (shared core + Supabase server) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** This plan builds two things:
- the shared tree code package used by both the phone app and the
  dashboard
- the Supabase database: schema, access rules, a sync function, photo
  storage and seed data, with tests

Both later plans build on them: phone sign-in and sync (Plan 2), and the
M1 dashboard screens (Plan 3).

**Architecture:**
- **Pub workspace:** a root `pubspec.yaml` lists the app and
  `packages/mapskart_core`, which holds the pure-Dart tree domain moved out
  of `lib/features/trees/domain/` plus `lib/core/result.dart`.
- **Server:** Postgres migrations in `supabase/migrations/`.
  - Sync is a Postgres RPC, `sync_push`, not an Edge Function. That is the
    builder's call, and it needs no Deno toolchain.
  - The phone computes height, DBH, risk and the QC checks with the shared
    core and sends them with the record, so SQL never re-implements the
    maths.
- **Tests:** database tests are a Dart test suite in `supabase/test/`. It
  connects with the `postgres` package to the URL in the environment
  variable `MAPSKART_DB_URL`, and acts as each role by setting
  `request.jwt.claims` inside a transaction that it rolls back.

**Tech Stack:**
- Dart 3.14 / Flutter 3.50, with pub workspaces
- Supabase: Postgres 15+, PostGIS, Storage
- Supabase CLI for `db push`, a single binary download that the user
  approves
- Dart test packages `postgres` ^3 and `test`

**Spec:** `docs/superpowers/specs/2026-12-14-web-dashboard-design.md`

## Global Constraints

- **Tests:** existing app tests must stay green after every task:
  `flutter test` and `flutter test --platform chrome`.
- **Flutter path:** prefix commands with
  `export PATH="$HOME/development/flutter/bin:$PATH"`.
- **Code style:** very_good_analysis lints, in the core package too.
  Riverpod / ARB conventions are unchanged in the app.
- **Hosting:** hosted Supabase, specific region **Singapore
  (ap-southeast-1)**.
- **Secrets:** no secret goes in the repo.
  - `MAPSKART_DB_URL` and the service role key live only in the user's
    shell or `supabase/.env` (git-ignored).
  - The anon key may go in `config/secrets.json`, which is git-ignored, with
    an example in `config/secrets.example.json`.
- **Record ids:** the phone's record `id` is the primary key of `trees`.
  Uploads are idempotent upserts by `id`.
- **Field data:** the server never edits field data. Reviews live in their
  own table.
- **Roles:**
  - `profiles.is_super_admin` covers every organisation.
  - `project_members.role` is `admin` or `user`, one row per (project, user).
- **Tags:** unique per project. The format is
  `{tag_prefix}{collector_code}-{NNNNN}`, e.g. `T-AR-00012`.
- **Storage:** photo path
  `projects/{project_id}/trees/{tree_id}/{kind}.jpg` in the private bucket
  `tree-photos`.
- **Review states:** `new`, `approved`, `sent_back`, `resubmitted`. The
  latest `reviews` row wins; a tree with no review row is `new`.

## Review Focus

1. **User reaching another project's data:** a User of project A queries
   trees, photos, reviews or members of project B and must get zero rows,
   including by guessing ids → Task 4 tests
   `user_cannot_read_other_project_*`.
2. **Admin of A pushing or reviewing in B:** must be rejected →
   Task 4 `admin_cannot_review_other_project`, Task 5
   `push_rejects_non_member_project`.
3. **Same batch pushed twice** (retry after a timeout): one tree row, same
   `synced_at` or later, no duplicate photo rows → Task 5
   `push_is_idempotent`.
4. **Collector edits an approved tree and re-syncs:** the review state
   becomes `resubmitted`, and the approval row stays in history → Task 5
   `repush_after_review_marks_resubmitted`.
5. **Two collectors make the same tag:** codes differ, so tags can't clash.
   If a typed physical tag duplicates one already in the project, the push
   rejects that record with code `duplicate_tag` and accepts the rest →
   Task 5 `push_reports_duplicate_tag_per_record`.

---

### Task 1: Shared core package

**Files:**
- Modify: the root `pubspec.yaml`, which becomes the workspace root and
  stays the app's pubspec
- Create:
  - `packages/mapskart_core/pubspec.yaml`
  - `packages/mapskart_core/analysis_options.yaml`
  - `packages/mapskart_core/lib/mapskart_core.dart` (barrel)
- Move with `git mv` to `packages/mapskart_core/lib/src/`:
  - `lib/core/result.dart`
  - `lib/features/trees/domain/{tree_record,tree_values,tree_enums,measurements,qc,tree_status,species_catalog}.dart`
- Move tests: `test/domain/*` → `packages/mapskart_core/test/`
- Modify: every app import of the moved files becomes
  `package:mapskart_core/mapskart_core.dart`. There are 63 files.

**Interfaces:**
- Produces: `package:mapskart_core/mapskart_core.dart`, exporting
  everything the moved files exported, unchanged in name and signature.

- [ ] **Step 1:** Add `workspace: [packages/mapskart_core]` to the root
  `pubspec.yaml`, plus `resolution: workspace` in the package pubspec. The
  package's dependencies are `meta` only, and its dev_dependencies are
  `test` and `very_good_analysis`. Add `mapskart_core:` with
  `path: packages/mapskart_core` to the app's dependencies.
- [ ] **Step 2:** `git mv` the files, write the barrel, and rewrite the
  imports with a script.
- [ ] **Step 3:** Run `flutter pub get && dart analyze && flutter test`.
  Expected: no issues, and all tests pass. The moved domain tests run with
  `cd packages/mapskart_core && dart test`.
- [ ] **Step 4:** Run `flutter test --platform chrome`. Expected: PASS.
- [ ] **Step 5:** Commit: "Move the tree domain into the shared mapskart_core package".

### Task 2: Project and collector on records, plus the sync summary

**Files:**
- Modify: `packages/mapskart_core/lib/src/tree_record.dart`
- Create: `packages/mapskart_core/lib/src/tree_summary.dart`
- Test:
  - `packages/mapskart_core/test/tree_record_json_test.dart`
  - `packages/mapskart_core/test/tree_summary_test.dart`

**Interfaces:**
- Produces:
  - `TreeRecord.projectId` and `TreeRecord.collectorId`: both `String?`,
    JSON keys `projectId` and `collectorId`, in the constructor and in
    `copyWith`. They are set once at creation, so `copyWith` does not
    change them.
  - `class TreeSummary`, with:
    - fields `double? heightM`, `double? dbhCm`, `double? canopyNsM`,
      `double? canopyEwM`, `RiskLevel risk`, `List<QcResultRow> qc`
    - `factory TreeSummary.of(TreeRecord r, {required QcRules rules})`
    - `Map<String, Object?> toJson()`, with keys `heightM`, `dbhCm`,
      `canopyNsM`, `canopyEwM`, `risk` (enum name) and `qc` (a list of
      `{check, severity, detail}`)
  - `class QcResultRow`, with `String check`, `QcSeverity severity` and
    `String detail`. `check` is the QcCheck subtype name in lowerCamel, e.g.
    `photos`, `gps`, `measure.height`.
  - `QcRules` is whatever `qc.dart` already takes for thresholds. If it has
    no type yet, wrap the existing defaults in `const QcRules()`.

- [ ] **Step 1: Write failing tests.**
  - `record_json_round_trips_project_and_collector`: build a record with
    `projectId: 'p1', collectorId: 'u1'`, then expect
    `TreeRecord.fromJson(r.toJson())` to have the same values.
  - `old_json_without_ids_reads_as_null`.
  - `summary_uses_shared_maths`: for the fixture record with girth 223 cm,
    expect `dbhCm` ≈ `223/π` (closeTo 0.01), and `risk` equals
    `riskFor(health, defects)`.
- [ ] **Step 2:** Run `dart test`. Expected: FAIL (no such members).
- [ ] **Step 3:** Implement the fields, then `TreeSummary.of` using the
  existing `heightMeters`, `dbhCmFromGirth` (or the photo DBH when
  `dbhMethod == photo`), `riskFor` and the QC function.
- [ ] **Step 4:** Run `dart test` and `flutter test` at the root. Expected:
  PASS.
- [ ] **Step 5:** Commit: "Stamp project and collector on records; add the sync summary".

### Task 3: Database schema

**Files:**
- Create:
  - `supabase/config.toml` (from `supabase init`)
  - `supabase/migrations/20261214000100_schema.sql`
  - `supabase/.gitignore`, ignoring `.env`
  - `supabase/test/pubspec.yaml`, with deps `postgres` and `test`. Add
    `supabase/test` to the root `workspace:` list.
  - `supabase/test/db.dart`
- Test: `supabase/test/schema_test.dart`

**Interfaces:**
- Produces: the tables, with exact names and columns as in the spec's data
  model table, plus:
  - **profiles:**
    - `profiles.id uuid` references `auth.users`
    - `staff_id text unique`
    - `email text`
    - `must_change_password bool default true`
  - **organisations:** each table that carries rows for one organisation
    references `organisations(id)` through `projects.organisation_id`.
  - **project_members:**
    - `(project_id, user_id)` is the primary key
    - `role text check (role in ('admin','user'))`
    - `collector_code text not null`, unique per project, 2–4 uppercase
      letters
  - **trees:**
    - `id uuid` primary key
    - `project_id` not null, `collector_id` not null
    - `tag text not null`, unique `(project_id, tag)`
    - `location geography(Point,4326)`
    - `record jsonb not null`
    - promoted columns as in the spec, plus `summary jsonb`
    - `synced_at timestamptz not null default now()`
  - **reviews:**
    - `id bigserial`
    - `state text check (state in ('new','approved','sent_back','resubmitted'))`
    - `reviewer_id uuid` (null when the state was set by the system)
    - `note text`, `at timestamptz default now()`
  - **view `tree_review_state`:**
    - columns `(tree_id, state, note, at)`
    - the latest row per tree, `coalesce` to `'new'`
  - **`species_checks`, `species_list`, `devices`, `audit_log`:** exactly as
    the spec's table lists them.
  - **zones:** `zones.geom geography(Polygon,4326)` and
    `assigned uuid[] default '{}'`.
- `db.dart`: `Future<T> asUser<T>(String? userId, Future<T> Function(TxSession tx) body)`
  - opens a transaction
  - when `userId` is not null:
    - `set local role authenticated`
    - `set local request.jwt.claims` to `{"sub": userId, "role": "authenticated"}`
  - when `userId` is null: `anon`
  - always rolls back
- `db.dart`: `Future<void> seedFixture(TxSession tx)` inserts, as postgres
  in the same transaction:
  - org `o1`
  - projects `pA` and `pB`
  - users:
    - `super` (`is_super_admin`)
    - `adminA`: admin of pA, code `AD`
    - `userA`: user of pA, code `AR`
    - `userB`: user of pB, code `NB`
  - one zone in pA
  - one tree per user

- [ ] **Step 1: Write failing test `schema_has_tables`.** For each table
  name, expect `to_regclass('public.<name>')` to be non-null. Also
  `tag_unique_per_project`: inserting a second pA tree with the same tag
  throws a `unique_violation`.
- [ ] **Step 2: Run the test.** Ask the user to set `MAPSKART_DB_URL` in
  their shell; never ask for the value in chat. Then run
  `cd supabase/test && dart test schema_test.dart`. Expected: FAIL.
  - If `MAPSKART_DB_URL` is unset, the suite prints
    "set MAPSKART_DB_URL to run database tests" and every test is marked
    skipped, not failed.
- [ ] **Step 3:** Write the migration. Enable `postgis` in schema
  `extensions`.
- [ ] **Step 4:** Apply it. The user runs `supabase link --project-ref <ref>`
  once, then `supabase db push`. Then run the tests. Expected: PASS.
- [ ] **Step 5:** Commit: "Supabase schema for organisations, projects, trees and reviews".

### Task 4: Access rules (RLS)

**Files:**
- Create: `supabase/migrations/20261214000200_rls.sql`
- Test: `supabase/test/rls_test.dart`

**Interfaces:**
- Produces these SQL functions, all `security definer`, `stable`, with
  `search_path = ''`:
  - `public.is_super_admin() returns bool`
  - `public.project_role(p uuid) returns text`: `'admin'`, `'user'` or null
  - `public.can_see_project(p uuid) returns bool`
- RLS is enabled on every public table. The policies follow the spec's
  "Access rules" section exactly.

- [ ] **Step 1: Write failing tests.** Each test runs inside
  `asUser(...)` after `seedFixture`.
  - `user_cannot_read_other_project_trees`: as `userA`, select trees where
    `project_id = pB` → 0 rows.
  - `user_sees_only_own_trees`: as `userA` → only `userA`'s trees.
  - `user_cannot_read_other_project_members`, `_reviews`, `_zones` → 0 rows.
  - `admin_reads_all_trees_in_own_project`: as `adminA` → `userA`'s tree
    visible; `userB`'s not.
  - `admin_cannot_review_other_project`: as `adminA`, inserting a review on
    `userB`'s tree throws `42501` (insufficient_privilege, or an RLS check
    failure).
  - `user_cannot_insert_review`: as `userA`, inserting a review throws.
  - `admin_can_add_user_member_not_admin`: as `adminA`, inserting a
    `project_members` row with role `user` works; with role `admin`, it
    throws.
  - `super_admin_sees_everything`: as `super`, every tree is visible.
  - `anon_sees_nothing`: as `null`, every table returns 0 rows.
  - `user_cannot_write_trees_directly`: as `userA`, inserting or updating
    `trees` throws. Writes go through `sync_push` only.
- [ ] **Step 2:** Run the tests. Expected: FAIL. Before this migration the
  tables allow nothing for `authenticated`, so the visibility tests fail.
- [ ] **Step 3:** Write the policies.
- [ ] **Step 4:** Push the migration and run the tests. Expected: PASS.
- [ ] **Step 5:** Commit: "Row-level security for projects, trees, reviews and members".

### Task 5: Sync RPCs

**Files:**
- Create: `supabase/migrations/20261214000300_sync.sql`
- Test: `supabase/test/sync_test.dart`

**Interfaces:**
- Produces:
  - **`public.my_projects()`**
    - returns `table(project_id uuid, name text, role text, tag_prefix text, collector_code text, settings jsonb)`
    - lists the caller's memberships
  - **`public.sync_push(p_project uuid, p_items jsonb)`**
    - returns
      `jsonb {accepted: [uuid], rejected: [{id: uuid, code: text}]}`
    - `p_items` is an array of `{record: <TreeRecord JSON>, summary: <TreeSummary JSON>, photos: [{kind, path, width, height}]}`
    - `security definer`
    - **Checks:**
      - the caller is a member of `p_project`; if not, it raises
        `not_member`
      - each `record.projectId = p_project`; if not, that item is rejected
        with code `wrong_project`
    - **Upsert:**
      - upserts `trees` by `id`, with `collector_id = auth.uid()`
      - fills the promoted columns from `summary` and `record`
      - `zone_id` is the first zone where `ST_Covers(geom, location)`
      - upserts `tree_photos` by `(tree_id, kind)`
    - **Duplicate tags:** a tag clash with another tree in the project
      rejects that item with `duplicate_tag`.
    - **Re-push after review:** if the tree's current review state is
      `approved` or `sent_back`, it inserts a `reviews` row
      `(state 'resubmitted', reviewer_id null)`.
    - **Device:** updates `devices.last_sync_at` for `(auth.uid(), record device)`
      when the record carries a device; otherwise it skips.
  - **`public.my_reviews_since(p_since timestamptz)`**
    - returns `table(tree_id uuid, state text, note text, at timestamptz)`
    - the latest state per tree for the caller's own trees, changed after
      `p_since`
    - used by the phone in Plan 2 for the "To fix" list

- [ ] **Step 1: Write failing tests**, using a `pushAs(userId, project, items)`
  helper.
  - `push_inserts_tree_with_zone`: push one item located inside the pA
    zone. Expect it in `accepted`, the row to exist with
    `collector_id = userA`, and `zone_id = the zone`.
  - `push_is_idempotent`: push the same item twice. Expect one tree row
    and one row per photo kind.
  - `push_rejects_non_member_project`: `userA` pushes to pB, which throws
    `not_member`.
  - `push_rejects_item_for_other_project`: `record.projectId = pB` in a pA
    push lands in `rejected` with `wrong_project`.
  - `push_reports_duplicate_tag_per_record`: two items, the second reusing
    an existing pA tag. Expect the first accepted and the second rejected
    with `duplicate_tag`.
  - `repush_after_review_marks_resubmitted`: approve as `adminA`, then
    re-push. Expect `tree_review_state.state = 'resubmitted'`, and the
    approved row still in `reviews`.
  - `my_projects_lists_role_and_code`: as `userA`, expect
    `[(pA, 'user', 'T-', 'AR', …)]`.
  - `my_reviews_since_returns_sent_back`: `adminA` sends back `userA`'s
    tree with the note "Re-measure girth". As `userA`, `my_reviews_since`
    with yesterday's date returns it with that note.
- [ ] **Step 2:** Run the tests. Expected: FAIL (function missing).
- [ ] **Step 3:** Write the functions.
- [ ] **Step 4:** Push the migration and run the tests. Expected: PASS.
- [ ] **Step 5:** Commit: "sync_push, my_projects and my_reviews_since RPCs".

### Task 6: Photo storage and seed data

**Files:**
- Create:
  - `supabase/migrations/20261214000400_storage.sql`
  - `supabase/seed/demo.sql`
- Test: `supabase/test/storage_test.dart`

**Interfaces:**
- Produces:
  - the private bucket `tree-photos`
  - `storage.objects` policies: read when `can_see_project` for the
    project id parsed from the path, and the tree is visible to the
    caller; insert only under the caller's own project and their own
    tree id, or a tree id not yet in `trees` (photos upload before the
    record)
  - `demo.sql`, run by the user with the service role:
    - org "Mapskart Demo"
    - project "POC Nilai", prefix `T-`
    - zones A–C, as polygons near 2.8234, 101.7985
    - 5 species list rows: the 5 on the Settings canvas

- [ ] **Step 1: Write failing tests**, querying `storage.objects` policies
  through `asUser` with inserted metadata rows.
  - `user_can_insert_photo_under_own_project`
  - `user_cannot_insert_photo_under_other_project`
  - `user_cannot_read_other_project_photo`
- [ ] **Step 2:** Run the tests. Expected: FAIL.
- [ ] **Step 3:** Write the migration and the seed.
- [ ] **Step 4:** Push the migration and run the tests. Expected: PASS.
  Then the user runs the seed in the Supabase SQL editor, or with
  `supabase db execute`.
- [ ] **Step 5:** Commit: "Photo storage rules and demo seed".

---

## Later plans (written after this one lands)

- **Plan 2 — Phone sign-in and sync (M1):**
  - `SupabaseAuthService`: staff-ID lookup and a first-sign-in password
    change
  - active project picker
  - tag codes
  - `SupabaseSyncService`: photo upload, then `sync_push`
  - the "To fix" list from `my_reviews_since`
  - the PlantNet Edge Function proxy
- **Plan 3 — Dashboard M1:**
  - the `dashboard/` Flutter web app, sharing `mapskart_core`
  - screens:
    - 0 Sign in with 2-step
    - 1 Overview, with its role-aware sidebar
    - 3 Tree records + map + basemaps
    - 4 Review with the PlantNet check again
    - 5 Users & access

## Carried into Plans 2 and 3 (from M0 execution, 2026-12-15)

**Before the first `db push`:**
- Run `cd supabase/test && dart test .` against a dev project. Set
  `MAPSKART_DB_URL` to the direct 5432 connection.
- The SQL has never been executed, so fix any first-run errors there.
- If `sync_test` fails on `@u::timestamptz`, switch it to the `@u:timestamptz`
  form.

**Plan 2 (phone):**
- **Timestamps:** send them in UTC (`toUtc()`). The server rejects timestamps
  without an offset.
- **Records:**
  - Stamp `projectId` on records made before this change. A record with a
    null projectId is rejected as `wrong_project`.
  - Send an install id as `device.name`.
- **Reviews sync:** overlap the `my_reviews_since` watermark by 5 minutes.
- **Server-side functions** for:
  - the first-sign-in password change (`must_change_password`)
  - creating collectors (Edge Function, service role)
  - staff-ID lookup
  - the PlantNet proxy
- **Batch size:** keep pushes to 200 items or fewer.

**Plan 3 (dashboard):**
- **Reviews:**
  - Send `tree_updated_at` with each one. A stale version is rejected with
    42501 `stale_tree_version`.
  - Insert them one by one, or ordered by `tree_id`, to avoid deadlocks.
- **Members:** use `org_candidates(project)` to list addable members.
- **Collector codes:** refuse to reuse one that already appears in tags.
- **Audit:** add `audit_log` triggers for reviews, members and settings.
- **Admins:** enforce 2-step sign-in (`aal2`).

**Deferred hardening:**
- Extra RLS and storage negative tests, and a two-connection concurrency test.
- Make `trees.updated_at` NOT NULL.
- Scope devices to a project.
- Reject non-string `defects` entries.
- Add a comment about photo-path squatting.

**Pre-existing:** two chrome tests in `test/widget/capture_flow_test.dart` time
out in `pumpAndSettle`. They also fail before this work.
