# Dashboard M1 (Plan 3) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Flutter web dashboard, in `dashboard/`, on the live Supabase data,
with five canvas screens:
- 0 Sign in, with 2-step sign-in for Admins
- 1 Overview, with the role-aware sidebar
- 3 Tree records + map + basemaps
- 4 Tree review: approve, send back, Pl@ntNet check again
- 5 Users & access

**Architecture:**
- **Workspace:** `dashboard/` is a third app in the root pub workspace.
  - It shares `packages/mapskart_core` (pure Dart: the tree domain,
    `Result`) with the phone app.
  - It also shares a new Flutter package, `packages/mapskart_ui`, which
    holds the Pulse theme, the Montserrat font and the basemap/tile-source
    code. Both apps look the same and offer the same base maps.
- **Data access:**
  - Each dashboard feature talks to Supabase through its own small
    interface (`AuthApi`, `OverviewApi`, `TreesApi`, `ReviewApi`,
    `PeopleApi`), each with a Supabase implementation and a fake for tests.
  - Only `dashboard/lib/core/supabase/` and the `supabase_*_api.dart` files
    import `supabase_flutter`.
- **Server additions, in one new migration plus one Edge Function:**
  - read views for the tables and the map
  - an overview RPC
  - 2-step (aal2) enforcement on admin writes
  - audit triggers
  - a collector-code generator
  - `admin_users`, which creates accounts and resets passwords with the
    service role

**Tech Stack:** Flutter 3.50 / Dart 3.14 (web), Riverpod 3, go_router,
ARB l10n, very_good_analysis, flutter_map, supabase_flutter 2 (Auth MFA TOTP,
PostgREST, Storage), `qr_flutter` for the 2-step enrolment QR, Postgres SQL
tests (`supabase/test`), Deno Edge Function.

**Spec:** `docs/superpowers/specs/2026-12-14-web-dashboard-design.md`.

**Canvas:** the screens this plan builds are saved in
`docs/design/dashboard-canvas/`: `SignIn`, `Main` (Overview), `Trees`,
`TreeDetail` (review) and `Users` (`.dc.html`), plus `tokens.json`. Read
the screen's file for layout, copy and colours. Each file is HTML with a
small `<script>` holding its sample data. The sample data is not product
data: names like "Farah K." are placeholders.

## Global Constraints

- **Commands:** prefix every one with
  `export PATH="$HOME/development/flutter/bin:$HOME/.local/bin:$PATH"`.
  Work in `~/Developer/mapskart-capture`, never the iCloud Desktop copy.
- **Tests stay green after every task:**
  - the phone app: `flutter test` at the root
  - the dashboard: `cd dashboard && flutter test`
  - `flutter analyze` at the root (it covers the workspace)
  - The 2 known chrome `pumpAndSettle` timeouts in
    `test/widget/capture_flow_test.dart` are pre-existing.
- **SQL tests:** run with `cd supabase/test && dart test .`, with
  `MAPSKART_DB_URL` set. Only the user can run these: they hold the
  connection string. Implementers write them; the controller asks the user
  to run them. Every test rolls back.
- **Live database:** never `supabase db push` and never deploy a function
  without the user's yes. The project is live (named "production").
- **Secrets:**
  - Never read, print or commit `config/secrets.json`, `supabase/.env`, a DB
    URL or the service role key.
  - The dashboard bundle holds only `SUPABASE_URL` and `SUPABASE_ANON_KEY`
    (public by design).
  - No Mapbox or Google key goes into the dashboard bundle (spec
    anti-goal).
- **Style:** very_good_analysis in every package. Riverpod 3 providers,
  go_router, every user-facing string in ARB (`dashboard/lib/l10n/app_en.arb`).
  `Result`/`Failure` from `mapskart_core`, never thrown exceptions across
  layers.
- **Design:** Mapskart Pulse, dark, Montserrat, pulse green `#21D794`,
  status colours as on the canvas:

  | Status | Colour |
  |---|---|
  | approved | `#21D794` |
  | new | `#4C9BFF` |
  | QC flag | `#F5B544` |
  | sent back | `#FF7A6B` |

  Desktop layout at 1280–1600 px wide; it must not break down to 1024 px.
- **Roles:** Super Admin (`profiles.is_super_admin`), Admin and User
  (`project_members.role`). The database enforces access; the UI only hides
  what a role can't do.
- **Field data is read-only** on the dashboard. Reviews and species checks
  are the only writes about a tree.
- **Review writes** send `tree_updated_at`. A `42501 stale_tree_version`
  answer means the tree changed: reload it and tell the reviewer.
- **Staff ID sign-in:** `loginEmailFor()` (moved to `mapskart_core` in Task 1).
  `AR01` signs in as `ar01@staff.mapskart.com.my`.
- **2-step:** Admins and Super Admins must reach `aal2` (TOTP) before any
  dashboard screen. Users (role `user` only) do not.

## Review Focus

1. **An Admin of project A opens a tree of project B by URL**
   (`/trees/<id>`): it must show "not found", never data.
   - SQL test: `tree_rows_hides_other_projects` (Task 2).
   - Widget test: `review_unknown_tree_shows_not_found` (Task 8).
2. **A tree re-synced after the reviewer opened it:** approving must not
   approve the old version. The reviewer must see "This tree changed. It
   was reloaded." with the new values.
   - Widget test: `stale_review_reloads_tree` (Task 8).
3. **An Admin signed in without 2-step** calls the API directly to write a
   review or add a member: the database rejects it.
   - SQL tests: `review_insert_needs_aal2`, `member_insert_needs_aal2`
     (Task 2).
   - Widget test: `admin_without_aal2_sees_mfa_screen` (Task 5).
4. **A big project (10,000+ trees):** the table pages 50 rows a time with
   an exact count. The map draws at most 2,000 pins for the current filter
   and says so when there are more.
   - Tests: `trees_query_pages_by_50`, `map_caps_pins_at_2000` (Task 6).
5. **A collector with no email forgets their password:** an Admin resets it
   from Users & access. The collector must be forced to change it at next
   sign-in.
   - Deno test: `reset_password_sets_must_change_password` (Task 3).
   - Widget test: `reset_password_shows_temp_password_once` (Task 9).

---

### Task 1: Shared UI package and core moves

Move code both apps need into shared packages. No behaviour changes.

**Files:**
- Create: `packages/mapskart_ui/pubspec.yaml`,
  `packages/mapskart_ui/analysis_options.yaml`,
  `packages/mapskart_ui/lib/mapskart_ui.dart`
- Move into `packages/mapskart_ui/lib/src/`:
  - `lib/core/theme/pulse_tokens.dart`
  - `lib/core/theme/app_theme.dart`
  - `lib/features/map/domain/base_map.dart`
  - `lib/features/map/data/tile_source.dart`
  - `lib/features/map/data/map_keys.dart`
  - `assets/fonts/Montserrat.ttf` and `OFL.txt`, into
    `packages/mapskart_ui/fonts/`
- Move into `packages/mapskart_core/lib/src/`:
  - `loginEmailFor` from `lib/core/server/server_config.dart`, into
    `login_email.dart`
  - `SpeciesSuggestion` and `parsePlantNetResults` from
    `lib/features/capture/services/species_identifier.dart`, into
    `plantnet.dart`
- Modify:
  - root `pubspec.yaml`: workspace gains `packages/mapskart_ui`; the app
    depends on it; the `fonts:` block is removed
  - every import of the moved files
  - the tests that cover them, moved into the package's `test/`

**Interfaces:**
- Produces:
  - `package:mapskart_ui/mapskart_ui.dart` exports `PulseColors`,
    `PulseSpace`, `PulseRadius`, `kMinTouchTarget`, `buildAppTheme()`
    (whatever `app_theme.dart` exposes today, same name), `BaseMap`,
    `MapProvider`, `TileSource`, `tileSourceFor`, `MapKeys` and
    `mapKeysProvider`.
  - `package:mapskart_core/mapskart_core.dart` additionally exports
    `loginEmailFor(String) -> String`, `SpeciesSuggestion` and
    `parsePlantNetResults(Map<String, Object?>) -> List<SpeciesSuggestion>`.
- **Font:** the font is declared in the package's pubspec. The theme
  refers to it as `packages/mapskart_ui/Montserrat`, so an app needs no
  `fonts:` block of its own.

- [ ] **Step 1:** Move the files with `git mv`, and fix imports. Run
  `flutter analyze` at the root. Expected: no issues.
- [ ] **Step 2:** Add `packages/mapskart_ui/test/theme_font_test.dart`:
  `theme_uses_package_font`. It asserts that
  `buildAppTheme().textTheme.bodyMedium!.fontFamily` ends with
  `Montserrat` and starts with `packages/mapskart_ui/`.
- [ ] **Step 3:** Run `flutter test` at the root, plus `flutter test` in
  both packages. Expected: everything that passed before passes.
- [ ] **Step 4:** Commit: "Share the Pulse theme, font and basemaps in mapskart_ui".

---

### Task 2: Dashboard migration (views, overview RPC, 2-step, audit, codes)

**Files:**
- Create: `supabase/migrations/20261216000100_dashboard.sql`,
  `supabase/test/dashboard_test.dart`
- Modify:
  - `supabase/test/db.dart`: `asUser` gains a named `aal` parameter,
    default `'aal1'`, written into the claims as `"aal"`
  - the existing tests that insert reviews or change members: they now
    pass `aal: 'aal2'`

**Interfaces (all `security invoker` unless stated; grant to
`authenticated`, revoke from `anon`):**
- **`public.has_aal2() returns boolean`:**
  `coalesce(auth.jwt()->>'aal', 'aal1') = 'aal2'`.
- **Policies dropped and re-created with `and (select public.has_aal2())`
  added to the admin and super-admin branches:**
  - `reviews_insert`
  - `project_members_insert`, `project_members_update`,
    `project_members_delete`
- **New policy `species_checks_insert`:** Super Admin, or Admin of the
  tree's project, with `source = 'dashboard'`, `by = auth.uid()` and aal2.
- **View `public.tree_rows` (`security_invoker = true`):** one row per
  visible tree:
  - from `trees`: `id`, `project_id`, `zone_id`, `tag`, `collector_id`,
    `captured_at`, `updated_at`, `synced_at`, `height_m`, `dbh_cm`,
    `species_scientific`, `species_local`, `health`, `risk`, `device`,
    `app_version`, `gps_accuracy_m`
  - `zone_name`, and `collector_name` (`profiles.display_name`, falling
    back to `staff_id`)
  - `lat` and `lng` (from `location`)
  - `review_state` and `review_note` (from `tree_review_state`)
  - `qc_flags`: the count of `qc_results` with severity `warn` or `fail`
- **View `public.zone_shapes` (`security_invoker = true`):** `id`,
  `project_id`, `name`, `colour`, `geojson`
  (`extensions.st_asgeojson(geom)::jsonb`).
- **`public.dashboard_overview(p_project uuid) returns jsonb`:** scoped by
  RLS. A null `p_project` means every project the caller can see. The keys
  are:
  - Counts: `captured`, `captured_week`, `approved`, `waiting` (new +
    resubmitted), `qc_flagged` (waiting with `qc_flags > 0`), `sent_back`.
  - `pending_on_phones`: the sum of `devices.pending_count` over visible
    devices.
  - `per_day`: 14 entries `{day: 'YYYY-MM-DD', n}`, oldest first, days in
    `Asia/Kuala_Lumpur`, zero-filled.
  - `by_collector`: `[{user_id, name, trees, fixes, last_sync}]`.
  - `by_project`: `[{project_id, name, organisation, zones, trees, fixes,
    last_sync}]`.
- **`public.next_collector_code(p_project uuid, p_name text) returns text`:**
  - `security definer`, granted to `service_role` only.
  - Takes the initials of `p_name` (A–Z, upper case, 2 letters; padded from
    the name's letters if it is short).
  - If that code is taken in `project_members` or already appears in a
    project tag (`tag like prefix || code || '-%'`), it appends letters,
    up to 4, then tries other combinations.
  - It never returns a code in use.
- **Trigger `project_members_guard_code`:** before insert, raise
  `23505 collector_code_in_use` if the code appears in a tag of that
  project made by a different collector.
- **Audit triggers:** each writes one `audit_log` row with `actor_id
  auth.uid()`, `action`, `project_id`, `target_id` and `details`. The
  trigger functions are `security definer`.

  | Change | `action` | `details` |
  |---|---|---|
  | `reviews` insert | `review` | `{state, note}` |
  | `project_members` insert | `member_add` | `{role, code}` |
  | `project_members` update | `member_role` | `{from, to}` |
  | `project_members` delete | `member_remove` | `{role}` |
  | `projects` update of `settings` | `settings` | `{}` |

- [ ] **Step 1:** Write `dashboard_test.dart` with these tests (they use
  the `seedFixture` users):
  - `review_insert_needs_aal2`: `adminA` at aal1 inserts an approval on
    pA's tree → 42501. At aal2 → ok.
  - `member_insert_needs_aal2`: the same check for `adminA` adding a
    `user` to pA.
  - `tree_rows_hides_other_projects`: `adminA` selects `tree_rows` where
    `id` = pB's tree → 0 rows. `userA` sees only their own tree.
  - `tree_rows_status_and_flags`: a tree with one `warn` qc_result and no
    review → `review_state = 'new'`, `qc_flags = 1`.
  - `overview_counts_by_state`: after one approval and one send-back in
    pA, `dashboard_overview(pA)` as `adminA` has `approved = 1` and
    `sent_back = 1`, and `per_day` has 14 entries.
  - `overview_null_scope_is_rls_scoped`: `userA` with null scope counts
    only `userA`'s trees.
  - `species_check_insert_admin_only`: `adminA` at aal2 inserts
    `source 'dashboard'` → ok; `userA` → 42501; `source 'phone'` → 42501.
  - `next_collector_code_skips_used`: pA already has `AR`; for name
    `Aiman Rahman` the function returns a code that is not `AR`, matches
    `^[A-Z]{2,4}$`, and is not used in tags.
  - `member_code_in_tags_rejected`: inserting a member whose code already
    appears in a pA tag of another collector → 23505.
  - `audit_rows_written`: after a review insert and a member add, there
    are 2 `audit_log` rows with actions `review` and `member_add`.
- [ ] **Step 2:** Write the migration. Run `dart analyze` in
  `supabase/test`. Expected: no issues.
- [ ] **Step 3:** The controller asks the user to run
  `cd supabase/test && dart test .` against the live project, after a
  `supabase db push --remote --dry-run` shows only this migration. Push
  with the user's yes. Expected: all tests pass, including the 65 existing
  ones.
- [ ] **Step 4:** Commit: "Dashboard migration: read views, overview, 2-step, audit, collector codes".

---

### Task 3: `admin_users` Edge Function

**Files:**
- Create: `supabase/functions/admin_users/{index,handler,handler_test}.ts`
- Modify: `supabase/README.md` (deploy steps)

**Interfaces:**
- **Request:** `POST {action, ...}` with the caller's user JWT.
- **The caller must be a real user at aal2** (same `/auth/v1/user` check
  as `plantnet_identify`, plus the `aal` claim in the verified token).
  Otherwise the answer is 401 `{error:'unauthorized'}` or 403
  `{error:'needs_aal2'}`.
- **Who may do what** is checked with the service-role client, which reads
  `profiles.is_super_admin` and `project_members`.
  - Super Admin: anything.
  - Admin of the project: only `role:'user'` people, in their own project.
  - Anyone else: 403 `{error:'forbidden'}`.
- **Actions:**
  - **`create_collector` `{project_id, display_name, role, staff_id?,
    email?, temp_password?}`:**
    - With `staff_id` and `temp_password` (at least 8 characters):
      `auth.admin.createUser` with the email `loginEmailFor(staff_id)`
      (same rule as Dart: lower-case, `@staff.mapskart.com.my`) and
      `email_confirm: true`. Then a profile is inserted with
      `must_change_password = true`.
    - With `email` and no password: `auth.admin.inviteUserByEmail(email,
      {redirectTo: <request header origin> + '/#/set-password'})`. The
      profile gets `must_change_password = false`.
    - Then a `project_members` row is added with
      `next_collector_code(project_id, display_name)`.
    - Answers 200 `{user_id, collector_code}`.
    - Errors:
      - 409 `{error:'staff_id_taken'}` or `{error:'email_taken'}`
      - 400 `{error:'invalid'}`
  - **`add_member` `{project_id, user_id, role}`:** for an existing person
    in the same organisation. Same role rules; the code comes from
    `next_collector_code`.
  - **`reset_password` `{user_id, temp_password}`:**
    1. `auth.admin.updateUserById(password)`. That fires
       `on_auth_password_change`, which clears the flag.
    2. Only then set `profiles.must_change_password = true`.
    - Allowed for a Super Admin, or an Admin of a project where the target
      is a `user` member.
- The handler gets the service-role client and `fetch` injected, so tests
  run without a network.

- [ ] **Step 1:** Write `handler_test.ts` (Deno):
  - `rejects_anon_token`
  - `rejects_aal1_caller` → 403 `needs_aal2`
  - `admin_cannot_create_admin` → 403
  - `create_collector_staff_id_sets_must_change`: the profile insert has
    `must_change_password: true`, and the email is
    `ar01@staff.mapskart.com.my` for `AR01`
  - `create_collector_email_invites`: `inviteUserByEmail` is called, and
    `createUser` is not
  - `reset_password_sets_must_change_password`: `updateUserById` is
    called before the profile update, and the update sets the flag to true
  - `admin_cannot_reset_other_project_user` → 403
  - `duplicate_staff_id_is_409`
- [ ] **Step 2:** Write the handler and `index.ts` (with CORS, as in
  `plantnet_identify/index.ts`). Deno is not installed: the tests are
  written but not run, as with Plan 2. Note that in the task report.
- [ ] **Step 3:** Commit: "admin_users Edge Function: create collectors, invite, reset passwords".
- Deploying (`supabase functions deploy admin_users --remote --use-api`)
  waits for the user's yes, in Task 10.

---

### Task 4: Dashboard app scaffold

**Files:**
- Create:
  - `dashboard/pubspec.yaml`: name `mapskart_dashboard`, web only.
    Dependencies: `mapskart_core`, `mapskart_ui`, `flutter_riverpod`,
    `go_router`, `supabase_flutter`, `flutter_map`, `latlong2`, `intl`,
    `qr_flutter`.
  - `dashboard/analysis_options.yaml`, `dashboard/l10n.yaml`
  - `dashboard/web/` (index.html with the title "Mapskart Capture
    dashboard", favicon copied from `web/`)
  - `dashboard/lib/main.dart`, `lib/app.dart`, `lib/core/router.dart`
  - `lib/core/supabase/dashboard_config.dart` and
    `lib/core/supabase/supabase_client_provider.dart`
  - `lib/core/api_failure.dart`, `lib/l10n/app_en.arb`
  - `dashboard/test/helpers/pump_app.dart`
- Modify: root `pubspec.yaml`, whose workspace gains `dashboard`

**Interfaces:**
- **`DashboardConfig`:** `{url, anonKey}`, from
  `String.fromEnvironment('SUPABASE_URL' / 'SUPABASE_ANON_KEY')`, plus
  `isConfigured`. Build with
  `flutter build web --dart-define-from-file=../config/secrets.json`.
- **`supabaseClientProvider`:** a `Provider<SupabaseClient>`.
- **`ApiFailure extends Failure`:** codes are `offline`, `unauthorized`,
  `forbidden`, `not_found`, `needs_aal2`, `stale_tree_version`,
  `invalid`, `server`, plus `ApiFailure.fromError(Object)`, which maps
  `AuthException`, `PostgrestException` (42501 with the message
  `stale_tree_version` → `stale_tree_version`; other 42501 → `forbidden`;
  PGRST116 → `not_found`), `FunctionException` and network errors.
- **`pumpApp(tester, {overrides})`:** wraps a widget in the
  `ProviderScope`, the theme and the localizations.
- **Unconfigured build:** shows a single "This build has no server
  configured" page.

- [ ] **Step 1:** Write the tests:
  - `api_failure_maps_stale_version`
  - `api_failure_maps_rls_denial_to_forbidden`
  - `unconfigured_build_shows_notice` (a widget test)
- [ ] **Step 2:** Write the scaffold. Run `cd dashboard && flutter test`
  and `flutter build web` (no defines). Expected: pass, and the build
  succeeds.
- [ ] **Step 3:** Commit: "Dashboard scaffold".

---

### Task 5: Sign in, password change, reset and 2-step (screen 0)

**Files:**
- Create in `dashboard/lib/features/auth/`:
  - `auth_api.dart`, `supabase_auth_api.dart`, `auth_controller.dart`
  - `sign_in_screen.dart`, `mfa_screen.dart`, `mfa_enrol_screen.dart`
  - `change_password_screen.dart`, `reset_request_screen.dart`,
    `set_password_screen.dart`
- Tests: `dashboard/test/features/auth/` and
  `dashboard/test/helpers/fake_auth_api.dart`

**Interfaces:**
- **`AuthApi`:**
  - `signIn(String login, String password) -> Result<void, ApiFailure>`;
    `login` goes through `loginEmailFor`.
  - `signOut()`
  - `me() -> Result<Me, ApiFailure>`. `Me` is `{userId, displayName,
    isSuperAdmin, mustChangePassword, memberships: List<Membership(projectId,
    projectName, role)>}`, from `profiles` and `my_projects()`.
  - `changePassword(String)`
  - `sendReset(String email)`, with `redirectTo` = the current origin +
    `/#/set-password`
  - `aal() -> ({String current, String next})`
  - `enrolTotp() -> Result<({String factorId, String uri, String secret}),
    ApiFailure>`
  - `verifyTotp(String factorId, String code)`
  - `totpFactorId() -> String?`
  - `authChanges` stream
- **`authControllerProvider`:** an `AsyncNotifier<AuthStage>`. The stages
  are `signedOut`, `mustChangePassword`, `needsMfaEnrol`, `needsMfa`,
  `noAccess` and `ready(Me)`.
  - `needsMfa*` applies when the person is a Super Admin or has any
    `admin` membership and `aal.current != 'aal2'`.
  - `noAccess`: no memberships and not a Super Admin.
- **Router redirects:** every route except `/sign-in`, `/reset` and
  `/set-password` redirects by stage.
- **Layout:** as `SignIn.dc.html`: the brand panel on the left, the card on
  the right, and the "Check your phone" 2-step card.
  - The enrol screen (not on the canvas) uses the same card: a QR from
    `uri` (`qr_flutter`), the secret as selectable text, and a 6-digit
    field.
- **Left out on purpose (rulings):**
  - the Google Workspace / Microsoft buttons
  - "Keep me signed in"
  - "Don't ask again for 30 days" (Supabase has no remembered-device
    factor)
- **Field label:** "Email or staff ID", because collectors may have no
  email.

- [ ] **Step 1:** Write the widget tests with `FakeAuthApi`:
  - `sign_in_with_staff_id_uses_login_email`: the fake receives
    `ar01@staff.mapskart.com.my`.
  - `wrong_password_shows_error`
  - `must_change_password_goes_to_change_screen`
  - `admin_without_aal2_sees_mfa_screen`
  - `admin_without_factor_sees_enrol_screen`
  - `user_role_skips_mfa`
  - `no_memberships_shows_no_access`
  - `wrong_code_keeps_mfa_screen_with_error`
  - `reset_request_sends_email`
- [ ] **Step 2:** Implement it. Run `cd dashboard && flutter test`.
  Expected: pass.
- [ ] **Step 3:** Commit: "Dashboard sign-in with 2-step for Admins".

---

### Task 6: App shell, project scope and Tree records + map (screen 3)

**Files:**
- Create:
  - `dashboard/lib/features/shell/`: `app_shell.dart` (sidebar, top bar),
    `scope_controller.dart`, `nav_items.dart`
  - `dashboard/lib/features/trees/`: `trees_api.dart`,
    `supabase_trees_api.dart`, `tree_status.dart`, `trees_screen.dart`,
    `trees_table.dart`, `tree_map.dart`, `basemap_menu.dart`
- Tests: `dashboard/test/features/shell/`, `dashboard/test/features/trees/`,
  `test/helpers/fake_trees_api.dart`

**Interfaces:**
- **`scopeProvider`:** the current scope, `ProjectScope.all` (Super Admin
  only) or `ProjectScope.project(id)`.
  - Default: the first membership, or `all` for a Super Admin.
  - Kept in the URL as the query `?p=<id>`.
  - For a Super Admin the picker lists every project (`projects` table;
    RLS shows all). For everyone else it lists their memberships.
- **`navItemsFor(Role role) -> List<NavItem>`.** Only M1 screens are
  shown; the canvas's later items are hidden until their milestone.

  | Role | Nav items |
  |---|---|
  | Super Admin | Overview, Map & tree records, Review queue (badge = waiting), Users & access |
  | Admin | Overview, Map & tree records, Review queue (badge = waiting), Users & access |
  | User | Overview, Map & tree records, My fixes (= records filtered to sent back) |

  - `Role` is the role in the current scope; `all` counts as Super Admin.
  - Review queue opens the records filtered to waiting (new, resubmitted
    and QC flag), oldest synced first. My fixes opens them filtered to
    sent back.
- **`displayStatus(String reviewState, int qcFlags) -> TreeStatus`:**
  - `approved` → approved
  - `sent_back` → sentBack
  - `new` / `resubmitted` with `qcFlags > 0` → qcFlag
  - else → isNew
  - `TreeStatus` carries its label (ARB) and colour (Global Constraints).
- **`TreesApi`:**
  - `page(TreeQuery q) -> Result<TreePage(rows, total), ApiFailure>`
    - `TreeQuery` is `{scope, status?, zoneId?, collectorId?, since?, page,
      pageSize = 50}`.
    - It reads `tree_rows`, ordered `synced_at desc, id`, with an exact
      count.
    - Status filters map to `review_state` / `qc_flags`, matching
      `displayStatus`.
  - `mapPoints(TreeQuery q) -> Result<List<TreePoint>, ApiFailure>`:
    `id, tag, lat, lng, status`, the first 2,001 in 1,000-row ranges; the UI shows 2,000 and a
    "Showing 2,000 of N on the map" note.
  - `zones(projectId) -> List<ZoneShape>`, from `zone_shapes`
  - `collectors(projectId)`
  - `statusCounts(scope) -> Map<TreeStatus, int>`, for the chips
- **Layout:** as `Trees.dc.html`: filter chips with counts, zone /
  collector / period dropdowns, a selectable-text table, a pager, and the
  map on the right.
  - **Map:** flutter_map with `tileSourceFor()` from `mapskart_ui` and
    `MapKeys()` built with no keys, so the basemap menu offers
    OpenStreetMap and Plain grid. Mapbox, Google and drone imagery are
    listed greyed out, with "Needs the organisation key, coming in a later
    update" (ruling: no keys in the web bundle).
  - The map shows zone outlines and optional tag labels, and pins in the
    status colours.
  - Clicking a pin or a row selects it. "Open" goes to `/trees/<id>`.
  - The Export buttons are left out (M2).

- [ ] **Step 1:** Write the tests:
  - `display_status_rules` (every combination)
  - `nav_items_by_role`
  - `super_admin_scope_includes_all_projects`
  - `trees_query_pages_by_50`: the fake records `pageSize 50` and
    `page 2` after "Next"
  - `status_chip_filters_rows`
  - `map_caps_pins_at_2000`: the fake returns 2,001 points; 2,000 markers
    and the note are shown
  - `basemap_menu_disables_keyed_maps`
  - `row_open_navigates_to_review`
- [ ] **Step 2:** Implement it. Run `cd dashboard && flutter test`.
  Expected: pass.
- [ ] **Step 3:** Commit: "Dashboard shell and tree records with map".

---

### Task 7: Overview (screen 1)

**Files:**
- Create: `dashboard/lib/features/overview/` (`overview_api.dart`,
  `supabase_overview_api.dart`, `overview_screen.dart`, `kpi_row.dart`,
  `day_chart.dart`, `attention_list.dart`)
- Tests: `dashboard/test/features/overview/`, plus a fake

**Interfaces:**
- **`OverviewApi.load(ProjectScope) -> Result<Overview, ApiFailure>`:**
  - Calls `dashboard_overview` (null id for `all`).
  - The attention list is the 4 newest rows of `tree_rows` that are
    waiting with `qc_flags > 0`, then waiting, for Admin and Super Admin;
    or `sent_back` and own trees for a User.
- **Content per role, as in `Main.dc.html` (`views` in its script):**
  - **Title, subtitle and CTA:**
    - Super Admin, all projects: "All projects", CTA → Review queue
      ("New project" is M2).
    - Admin: the project name.
    - User: "My work · <project>", CTA "Open my fixes".
  - **KPIs:**
    - Admin and Super Admin: Trees captured; Approved (with % of
      captured); Waiting for review (with "N flagged by QC");
      Records not synced (`pending_on_phones`).
    - User: Trees I captured, Approved, Sent back to fix, Waiting on my
      phone.
  - **Chart:** 14 days, today's bar pulse green, the rest field green.
  - **Map preview:** the Task 6 `TreeMap` in compact mode, grid basemap.
    "Open map" → records.
  - **Table:**
    - `by_project` for `all` scope ("Projects")
    - `by_collector` for an Admin ("Collectors this week")
    - left out for a User (ruling: `my zones` needs zone assignment data
      that M1 doesn't edit)
- The canvas "View as" role toggle is a design-only control and is not
  built.

- [ ] **Step 1:** Write the tests:
  - `admin_kpis_show_counts_and_percent`: approved 792 of 846 shows
    "93.6% of captured"
  - `user_sees_my_work_kpis`
  - `all_scope_shows_projects_table`
  - `chart_has_14_bars_today_highlighted`
  - `empty_project_shows_zero_state`
- [ ] **Step 2:** Implement it. Run `cd dashboard && flutter test`.
  Expected: pass.
- [ ] **Step 3:** Commit: "Dashboard overview".

---

### Task 8: Tree review with Pl@ntNet check again (screen 4)

**Files:**
- Create: `dashboard/lib/features/review/` (`review_api.dart`,
  `supabase_review_api.dart`, `review_screen.dart`, `photo_strip.dart`,
  `species_panel.dart`, `decision_panel.dart`, `history_list.dart`)
- Tests: `dashboard/test/features/review/`, plus a fake

**Interfaces:**
- **`ReviewApi`:**
  - `load(String treeId) -> Result<TreeReview, ApiFailure>`:
    - the `tree_rows` row, plus `trees.record` and `updated_at`
    - `tree_photos` (kind, path)
    - `qc_results`
    - `reviews` (all, oldest first)
    - `species_checks` (newest first)
    - `not_found` when RLS hides the tree
  - `photoUrl(String path) -> Result<Uri, ApiFailure>`: a signed URL from
    `tree-photos`, valid 1 hour
  - `photoBytes(String path)`
  - `decide(String treeId, ReviewDecision d, {String? note, required
    DateTime treeUpdatedAt})`: inserts into `reviews` with state
    `approved` or `sent_back`, `reviewer_id` = me, and `tree_updated_at`
  - `recheckSpecies(String treeId) -> Result<SpeciesCheck, ApiFailure>`:
    1. Downloads the `leaf` and `bark` photos (whichever exist; at least
       one, else `invalid`).
    2. Calls `plantnet_identify` with `{images:[{data, organ}]}`.
    3. Parses the answer with `parsePlantNetResults`.
    4. Inserts `species_checks {source:'dashboard', organs, matches(top 3),
       by}`.
  - `queue(ProjectScope) -> List<String>`: ids of waiting trees, oldest
    synced first, for "N of M in queue" and Next.
- **Layout:** as `TreeDetail.dc.html`:
  - a header with the tag, species and capture line, a status chip, and
    "N of M in queue"
  - photos
  - species check: the phone's matches, then "Check again with leaf +
    bark"
  - measurements, QC checks, and condition & location
  - the decision panel: Approve, and "Send back to <first name>" with a
    note field
  - record history (captured, synced, QC, reviews, species checks)
- **Rules:**
  - Send back needs a non-empty note.
  - Approve and send back are shown only to an Admin or Super Admin of the
    tree's project. A User viewing their own tree sees the history and the
    latest note.
  - Picking a different Pl@ntNet match appends "Species: please check
    against <sci> (<local>)." to the note and selects Send back, as on the
    canvas.
  - After a decision, the panel shows the done text and offers "Next in
    queue".
  - `stale_tree_version`: reload, then show "This tree changed. It was
    reloaded."
  - Pl@ntNet failures:

    | Code | Message |
    |---|---|
    | `not_configured` | "Species check isn't set up on the server" |
    | `bad_key` / `server` | a retry message |
    | empty results | "No match" |

- [ ] **Step 1:** Write the tests:
  - `approve_sends_tree_updated_at`
  - `send_back_requires_note`
  - `stale_review_reloads_tree`
  - `review_unknown_tree_shows_not_found`
  - `recheck_uses_leaf_and_bark`: the fake sees both organs
  - `recheck_without_leaf_or_bark_disabled`
  - `picking_other_match_appends_species_to_note`
  - `user_cannot_see_decision_panel`
  - `queue_position_and_next`
- [ ] **Step 2:** Implement it. Run `cd dashboard && flutter test`.
  Expected: pass.
- [ ] **Step 3:** Commit: "Dashboard tree review with Pl@ntNet check again".

---

### Task 9: Users & access (screen 5)

**Files:**
- Create: `dashboard/lib/features/people/` (`people_api.dart`,
  `supabase_people_api.dart`, `people_screen.dart`, `invite_dialog.dart`,
  `person_dialog.dart`, `role_matrix.dart`, `temp_password.dart`)
- Tests: `dashboard/test/features/people/`, plus a fake

**Interfaces:**
- **`PeopleApi`:**
  - `list(ProjectScope) -> List<Person>`:
    - `Person` is `{userId, displayName, email?, staffId?,
      roles: List<(projectId, projectName, role)>, isSuperAdmin,
      lastActive?, invited}`, from `profiles` and `project_members`
      joined with `projects`, as RLS allows.
    - `lastActive` is the max `devices.last_sync_at`.
    - `invited`: true when the person has an email, no device has ever
      synced, and `must_change_password = false`. That is an approximation
      of "not signed in yet": `auth.users` isn't readable by clients.
      Shown as "Invited".
  - `createCollector(NewPerson) -> Result<({String userId, String code}),
    ApiFailure>`, via `admin_users`
  - `addExisting(projectId, userId, role)`, via `admin_users add_member`
  - `orgCandidates(projectId)`: the `org_candidates` RPC
  - `setRole(projectId, userId, role)`: a direct update; RLS allows
    Super Admins only
  - `remove(projectId, userId)`: a direct delete
  - `resetPassword(userId, tempPassword)`, via `admin_users`
- **`generateTempPassword() -> String`:** 12 characters from an
  unambiguous alphabet (no `0O1lI`), from `Random.secure()`. It is shown
  once in a dialog with a copy button and never stored.
- **Layout:** as `Users.dc.html`: role filter chips with counts, the
  people table (role chips per project, last active, status, Edit), and
  the static "What each role can do" matrix (copy from the canvas).
- **Invite dialog:** name, then one of two choices:
  - "Staff ID + temporary password" (the default; for collectors with no
    email)
  - "Email invite"

  then the project and the role. Admin is offered only to a Super Admin.
- **Rules:**
  - An Admin sees and manages people in their own projects only.
  - An Admin can't edit Admins or Super Admins: the Edit button is hidden.
  - Remove asks first.

- [ ] **Step 1:** Write the tests:
  - `admin_cannot_offer_admin_role`
  - `staff_id_invite_shows_temp_password_once`
  - `email_invite_calls_create_without_password`
  - `reset_password_shows_temp_password_once`
  - `remove_member_confirms_first`
  - `temp_password_alphabet_and_length`
  - `filter_chips_count_roles`
  - `forbidden_shows_message`
- [ ] **Step 2:** Implement it. Run `cd dashboard && flutter test`.
  Expected: pass.
- [ ] **Step 3:** Commit: "Dashboard users and access".

---

### Task 10: Deploy, docs and the live check

**Files:**
- Modify:
  - `.github/workflows/deploy-web.yml`: also build the dashboard with
    `--base-href /<repo>/dashboard/` and the repo secrets `SUPABASE_URL`
    and `SUPABASE_ANON_KEY`, then copy it into `build/web/dashboard/`
    before upload. Analyze and test both apps.
  - `README.md`: dashboard section
  - `supabase/README.md`: `admin_users` deploy, and the first Super Admin
    (from `seed/demo.sql`)
  - `docs/superpowers/plans/2026-12-15-dashboard-m1.md`: a "Carried
    forward" section

**Steps:**
- [ ] **Step 1:** Write the README "Dashboard" section:
  - running locally: `cd dashboard && flutter run -d chrome
    --dart-define-from-file=../config/secrets.json`
  - the GitHub Pages URL
  - the user's one-time setup, done in the Supabase dashboard:
    - Authentication → URL Configuration: add the Pages URL
      (`https://<user>.github.io/<repo>/dashboard/`) and
      `http://localhost:*` to Redirect URLs
    - Authentication → Multi-Factor: TOTP enabled
    - the GitHub repo secrets `SUPABASE_URL` and `SUPABASE_ANON_KEY` (the
      publishable key)
- [ ] **Step 2:** Run the workflow's steps locally: format, analyze, both
  test suites, both web builds. Expected: everything is clean.
- [ ] **Step 3:** With the user's yes:
  `supabase functions deploy admin_users --remote --use-api`, then the
  same unauthenticated curl checks as `plantnet_identify` (expect 401).
- [ ] **Step 4:** The live check, with the user, using real accounts:
  1. Bootstrap the Super Admin.
  2. Sign in with 2-step.
  3. Create a collector by staff ID.
  4. Sign in on the phone and sync a tree.
  5. The tree shows on the dashboard.
  6. Send it back; it appears in the phone's To fix list.
  7. Fix it on the phone and resync; it shows as resubmitted.
  8. Approve it.
  9. Run the Pl@ntNet check again.
  10. Reset the collector's password; the phone forces a change.
- [ ] **Step 5:** Commit: "Deploy the dashboard; setup docs".

---

## Rulings made in this plan (for the user to check)

1. **Base maps in M1:** OpenStreetMap and Plain grid only. Mapbox, Google
   and drone imagery are listed but greyed out until the server-side key
   proxy (M2). This follows the spec's "no keys in the web bundle"
   anti-goal. The phone's public web build still takes keys at build time;
   that is unchanged.
2. **2-step enforcement:** the database requires `aal2` for admin writes
   (reviews, members, species checks) and the `admin_users` function.
   Reads are not gated in the database. The dashboard stops Admins at the
   2-step screen, and the phone (no 2-step) keeps working for Admins who
   also collect.
3. **Not built from the canvas:**
   - Google/Microsoft sign-in, "Keep me signed in", "Don't ask again for
     30 days"
   - the "View as" toggle
   - Export buttons
   - sidebar items for M2/M3 screens
   - the User's "My zones" table
4. **Users on the dashboard** see only their own trees (the current access
   rules). The canvas's "own + project map" would need a rule change.
5. **Hosting:** the dashboard is served from the same GitHub Pages site,
   at `/<repo>/dashboard/`.
6. **Pl@ntNet daily quota** ("1 of 500 daily IDs") is not shown in M1.

## Carried forward

Items found while building M1 that were left for later.

### Check on the live project

- Invitation link to the dashboard address (implicit flow) creates a session and lands on "Choose a new password".
- Password-reset link to `<dashboard>/#/set-password` works (PKCE, same browser). Both `https://<user>.github.io/<repo>/dashboard/` and `.../dashboard/#/set-password` (or `.../dashboard/**`) are in the Supabase redirect allow-list; check both links.
- An Admin can change their password at 2-step (aal2) level.
- An Admin email reset through the dashboard: the reset link signs in at
  aal1, the set-password screen asks for the 6-digit code, then saves.
- An Admin with 2-step whom a Super Admin reset, and who must change the
  password on the phone: the phone session is aal1, so GoTrue refuses the
  change there by the same rule (`insufficient_aal`). Workaround: sign in on
  the dashboard (which does 2-step first) and change it there; the phone
  then signs in with the new password.
- Map pins: a project with more than 2,000 located trees draws 2,000 pins
  and shows the "Showing 2,000 of N" note (three 1,000-row range reads under
  the hosted Max rows cap).
- Signed photo URLs load in the browser (Storage CORS).
- The `organs` text-array insert and the name embeds work against the real schema.
- The collector dropdown shows the right people under row-level security.
- The Deno tests for `admin_users` and the SQL tests have been run against a real database.

### Later hardening

- `admin_users` writes audit rows with no actor (service role); pass the actor through.
- Audit only records member role changes, not collector-code updates.
- The collector-code guard covers inserts only; a Super Admin can still update a code.
- `next_collector_code` has no lock; the function retries on a duplicate.
- Admin-side settings, zone and species writes do not require 2-step yet (planned for M2 settings).
- `tree_rows` calls `project_role()` per row; watch the cost at 10,000+ trees.
- The review queue loads every waiting id (about 10 requests at 10,000 trees); add a `review_queue_position` RPC.
- Overview counts: five exact counts on each scope change, "still on phones" over-counts for people in several projects, and the "now" time is static.
- Signed photo URLs are not refreshed after an hour.
- A tree with a null `updated_at` shows a generic load failure.
- The Pl@ntNet check runs before the row-level-security-checked insert.
- Sign-out has no timeout on a dead network; `SupabaseAuthApi` itself has only fake-based tests; there are no anon tests for the read views.
- `api_failure.dart` imports `supabase_flutter` and `dart:io` outside `core/supabase`.
- A few small tidy-ups: `createClient` runs at load in `admin_users`, `no_collector_code` answers 500, the invite duplicate error is mislabelled, `photoBytes` is unused.

### Product decisions

- Super Admins cannot re-add someone who has no memberships or is in another organisation.
- The Collectors table is all-time; the canvas said "this week".
- An expired reset link lands on sign-in without a message.
- The "wrong code" message also covers rate limiting.
- The brand panel is simplified (no map art, no Privacy or Help footer).
- Tree list: the cap note counts trees without GPS, chip counts ignore the zone, collector and period filters, a bad `?p=` for a Super Admin shows a blank picker, paging past the end errors, and selection is not cleared on scope change.
- A User with "All projects" sees an arbitrary project name; a null collector name shows blank; one KPI note lacks a "+"; the attention list sorts by sync time.
- The add-people list shows Admins from other projects (adding them is refused), role chips count roles outside the scope, and the staff-ID copy says "letters/digits".
