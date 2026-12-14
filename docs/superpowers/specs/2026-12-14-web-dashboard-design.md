# Mapskart Capture web dashboard and server — design

Date: 2026-12-14 · Status: approved 2026-12-14

## Intent

Field crews capture trees offline with the Mapskart Capture phone app. Today
every record stays on the phone: sign-in and sync are placeholders
(`StubAuthService`, `UnconfiguredSyncService`). The aim is a real server the
phones sync to, and a web dashboard where Admins review and approve field work.
Records should reach the dashboard without anyone copying files off phones.
The dashboard is multi-user and split by project, with three roles: Super
Admin, Admin and User.

The UI follows the design canvas "Mapskart Capture — Web Dashboard"
(https://claude.ai/artifact/7Nep3v1Ga1E1WKtCuCyiTe), screens 0–8, using the
Mapskart Pulse design system (dark, Montserrat, pulse green #21D794).

## Goals

- **Real accounts:** the same sign-in on the phone and the dashboard.
- **Sync:** the phone uploads saved records and their photos when there is
  signal. Each record lands in the right project, under the collector who
  captured it.
- **Access:** a person sees only the projects they belong to, with one role
  per project. Super Admin sees everything. The database enforces this, not
  just the web page.
- **Review:** an Admin approves a record or sends it back with a note. A
  sent-back record reaches the collector's phone as a task.
- **PlantNet:** the dashboard can run a species check again (leaf + bark). The
  PlantNet key lives on the server only.
- **First milestone (M1):** the dashboard screens listed under "Milestones",
  on real synced data.

## Non-goals (for now)

- Editing field measurements on the dashboard. Corrections go back to the
  collector as a task; the phone stays the source of truth.
- A native desktop app, or offline use of the dashboard.
- Billing and plan limits.
- Real-time collaborative editing.

## Anti-goals

- **Leaks between projects:** one project's data must never show to a
  member of another project, through any query.
- **Exposed secrets:** API keys (PlantNet, Mapbox, Google, Supabase service
  role) must never ship in the web bundle or the phone app.
- **Lost work:** a failed or partial sync must never delete or lose a record
  on the phone. Upload is retried until the server confirms it.
- **Duplicates:** a record synced twice must not create two trees. Uploads
  are keyed by the phone's record id and are idempotent.

## Approaches considered

1. **Supabase (Postgres + PostGIS, Auth, Storage, Edge Functions)** —
   *picked by the user.*
   - Access rules are enforced by Postgres row-level security.
   - PostGIS handles points and zones; Storage holds photos.
   - The client libraries for Dart and JS are mature.
   - Trade-off: hosted service dependency; complex logic lives in SQL/Edge
     Functions.
2. **Firebase** — good offline sync, but a document store is awkward for the
   reports, the map queries and the per-project role rules.
3. **Custom API (e.g. Node/Go + Postgres)** — full control, but much more to
   build and run (auth, storage, hosting) before the first screen.

## Architecture

```
Phone app (Flutter) ──supabase_flutter──┐
                                        ├── Supabase: Auth · Postgres+PostGIS · Storage · Edge Functions
Web dashboard (Flutter web) ─supabase_flutter─┘                                     └── PlantNet API (server-side key)
```

### Data model (Postgres)

| Table | Holds |
|---|---|
| `organisations` | `id`, `name`, `logo_path` |
| `projects` | `id`, `organisation_id`, `name`, `client`, `tag_prefix`, `target_trees`, `status` (active/completed/archived), `settings jsonb` (QC rules, field rules, basemap defaults, PlantNet options) |
| `profiles` | `id` = `auth.users.id`, `display_name`, `staff_id` (unique), `is_super_admin` |
| `project_members` | `project_id`, `user_id`, `role` (`admin` / `user`). One role per project |
| `zones` | `id`, `project_id`, `name`, `colour`, `geom geography(Polygon)`, assigned collectors |
| `trees` | One row per phone record: `id` (the phone's uuid), `project_id`, `zone_id` (computed from location on insert), `collector_id`, `device`, `app_version`, `tag`, `captured_at`, `updated_at`, `synced_at`, `location geography(Point)`, `gps_accuracy_m`, and measurement columns (`height_m`, `girth_cm`, `dbh_cm`, `canopy_ns_m`, `canopy_ew_m`, `health`, `risk`, `defects text[]`, `lean_deg`, `lean_toward`, species columns), plus `record jsonb` with the full phone `TreeRecord` JSON so nothing is lost |
| `tree_photos` | `tree_id`, `kind` (fullTree/trunk/canopy/tag/leaf/bark), `storage_path`, `width`, `height` |
| `qc_results` | `tree_id`, the checks run on the phone and their outcome |
| `reviews` | `tree_id`, `state` (new / approved / sent_back / resubmitted), `reviewer_id`, `note`, `at`. The latest row is the current state |
| `species_checks` | `tree_id`, `source` (phone / dashboard), organs, top matches (jsonb), `at`, `by` |
| `species_list` | Per project: scientific name, local name, shown on phones |
| `devices` | `user_id`, device name, app version, `last_sync_at`, pending count |
| `audit_log` | Who did what, when (review, role change, settings change) |

Promoted columns are filled from the phone JSON by the sync function, so
tables, filters and reports query plain columns.

### Access rules (row-level security)

- **Super Admin** (`profiles.is_super_admin`): every row.
- **Admin of a project:** read all trees, photos, zones and members of that
  project. Write reviews, members (invite and remove Users), zones, the
  species list and project settings.
- **User of a project:**
  - Trees: read their own; insert and update through sync only.
  - Reviews: read those on their own trees.
  - Project: read its zones, species list and settings.
- **Photo storage:** paths are `projects/{project_id}/trees/{tree_id}/{kind}.jpg`,
  with storage policies that mirror the tree rules.
- **Organisation settings and map/PlantNet keys:** Super Admin only.
  - Keys are stored in Supabase secrets / Vault, never in a table readable by
    clients.

### Sync (phone ⇄ server)

**Push:**
- The phone calls an Edge Function (or RPC) `sync_push` with a batch of
  records (the existing `TreeRecord.toJson()`) and the active `project_id`.
- The server upserts by `id`, fills the promoted columns, computes the zone,
  and returns the ids it accepted. This matches the existing
  `SyncService.push` contract.
- Photos upload straight to Storage before the record is pushed.
- A record is marked synced only after both succeed.

**Pull:**
- After a push, the phone fetches:
  - reviews on its own trees since its last sync, so sent-back records show
    as tasks
  - project settings, the species list and zones
- A sent-back record that the collector edits and saves is pushed again. It
  moves to `resubmitted`, back in the review queue.

**Conflicts:** the phone always wins for field data. The server never edits
field data, so there is nothing to merge.

### Phone app changes

- `AuthService`:
  - Supabase email + password sign-in. The staff ID is accepted by looking up
    `profiles.staff_id` → email through an RPC.
  - The `Session` gets the user's projects and roles. If the user is in
    several projects, they pick the active project.
- `SyncService`: the Supabase implementation described above.
  - A task list for sent-back records.
  - `UnconfiguredSyncService` stays for builds without a server configured.
- PlantNet on the phone calls an Edge Function proxy
  (`plantnet_identify`), so the key leaves the app build. The existing
  `PlantNetIdentifier` contract is kept.
- Supabase URL and anon key come from `config/secrets.json` (anon key is
  public by design; RLS protects data).

### Web dashboard

- **Screens:** follow the canvas. Sign-in includes 2-step sign-in (TOTP,
  through Supabase MFA) for Admins and Super Admins.
- **Navigation:** sidebar plus a project switcher. The sidebar items depend
  on the user's role in the current project, as on the canvas Overview.
- **Built with:** Flutter web, with the same conventions as the phone app
  (Riverpod 3, go_router, ARB strings, very_good_analysis).
  - The tree domain code (`TreeRecord`, values, measurements, QC, risk,
    species catalog) moves into a shared Dart package, `packages/mapskart_core`.
    Both the phone app and the dashboard depend on it, so the rules can't
    drift apart.
  - Record tables use selectable text and pagination, so text can be copied
    and large projects stay fast.
- **Map:** flutter_map (already used by the phone app), with the basemap list
  from the canvas: OSM, Mapbox
  Streets/Satellite, Google Roadmap/Satellite, project imagery, plain grid.
  - Trees show as canopy icons in the status colours.
  - Zones are polygons.
  - Google/Mapbox tiles use the organisation's keys through a server-side
    tile proxy or short-lived tokens.
- **Exports:** CSV, GeoJSON, Shapefile (zipped) and PDF reports are generated
  by an Edge Function, run over approved records only.

## Milestones

**M0 — Foundation**
- Supabase project, schema, RLS policies with tests, storage buckets.
- Seed data for a demo organisation and project.

**M1 — Real data in the dashboard**
- Phone sign-in and sync, against Supabase.
- Dashboard screens:
  - 0 Sign in
  - 1 Overview with the role-aware sidebar
  - 3 Tree records + map + basemaps
  - 4 Tree review: approve, send back, PlantNet check again
  - 5 Users & access: invite, roles

**M2**
- Dashboard screens 2 Projects, 6 Sync & devices, 7 Reports & export, and
  8 Settings (all tabs, including PlantNet and Basemaps).
- Phone: tasks for sent-back records; settings, species list and zones
  pulled from the server.

**M3**
- Project drone imagery (GeoTIFF/COG upload → tiles).
- Audit log screen, webhooks / API keys.

## Decided

- **Backend:** Supabase (the user's choice).
- **Dashboard toolkit:** Flutter web, sharing the tree domain code with the
  phone app (the user's choice, 2026-12-14). React was considered:
  - It loads faster and has more ready-made table and chart parts.
  - But it would rewrite the tree rules in TypeScript, and this Mac has no
    Node.js.
- **Source of truth:** the phone for field data; review decisions live on
  the server.
- **First milestone:** real synced data, not sample data (the user's choice).
- **Hosting:** hosted Supabase, specific region **Singapore
  (ap-southeast-1)**, not the general "APAC" option, which may place it
  elsewhere.
  - Supabase has no Malaysia region. Keeping data in Malaysia is a preference,
    not a requirement (the user, 2026-12-14).
  - If it becomes a requirement later, self-hosted Supabase on AWS Malaysia
    (ap-southeast-5) runs the same code; the move is a database and storage
    migration.

## Builder's calls (check these)

- **Project and collector on each record:**
  - The phone stamps `projectId` and `collectorId` on a record when it is
    created, so a project switch or a shared phone can't misfile queued
    records.
  - `sync_push` rejects records for projects the user isn't a member of.
  - Records made before this change take the project picked at first
    sign-in. Only test data exists today.
- **Tag numbers:** at sign-in the server gives each person a short code per
  project (e.g. `AR`).
  - The phone numbers tags `{prefix}{code}-{00001}` offline, so two
    collectors never clash.
  - Tags are unique per project in the database.
  - A tag typed from a physical metal or QR tag overrides the generated one.
- **Editing after review:**
  - Any re-push of an already reviewed record moves it to `resubmitted`,
    back in the queue.
  - The phone warns before editing an approved record.
- **Organisations:** there can be many. Super Admin is Mapskart staff across
  all organisations, as on the canvas.
  - An organisation's Admins and Users reach it only through their project
    memberships.
  - Keys are stored per organisation.
- **Accounts:**
  - Collectors may have no email. An Admin creates them with a staff ID and
    a temporary password, which must be changed at first sign-in. Email is
    optional; an email invite is used when there is one.
  - Super Admins create organisations and projects, and appoint Admins.
    Admins add Users only.
  - In M1 the first organisation, project and Super Admin come from a seed
    script.
- **Send back in M1:** the phone pulls reviews in M1, and sent-back records
  show as a simple "To fix" list on the phone. The fuller task screen
  stays in M2.

## Left to the builder

- Folder layout:
  - the dashboard lives in this repo at `dashboard/`
  - the shared code at `packages/mapskart_core/`
  - the Supabase migrations in `supabase/`
- **Supabase project:** the user creates it. Until then, M0 migrations and
  RLS tests are written and checked against the hosted project once it
  exists. Docker isn't installed, so there is no local Supabase.
- Exact column types, indexes, and the RLS test approach (pgTAP or SQL
  tests via the Supabase CLI).
- Component library details, within the Mapskart Pulse tokens.
- Whether `sync_push` is a Postgres RPC or an Edge Function.
