-- Mapskart Capture: core schema (organisations, projects, members, zones,
-- trees and their photos, QC results, reviews, species, devices, audit).
--
-- Row-level security is added in a later migration; the storage bucket and
-- the sync_push function also live in later migrations.
--
-- The server never edits field data: trees are written by sync only, and
-- reviews are kept in their own append-only table.

create extension if not exists postgis with schema extensions;

-- ---------------------------------------------------------------------------
-- Organisations and projects
-- ---------------------------------------------------------------------------

create table public.organisations (
  id         uuid        not null default gen_random_uuid(),
  name       text        not null,
  logo_path  text,
  created_at timestamptz not null default now(),
  constraint organisations_pkey primary key (id)
);

create table public.projects (
  id              uuid        not null default gen_random_uuid(),
  organisation_id uuid        not null,
  name            text        not null,
  client          text,
  tag_prefix      text        not null default 'T-',
  target_trees    integer,
  status          text        not null default 'active',
  settings        jsonb       not null default '{}'::jsonb,
  created_at      timestamptz not null default now(),
  constraint projects_pkey primary key (id),
  constraint projects_organisation_id_fkey foreign key (organisation_id)
    references public.organisations (id) on delete restrict,
  constraint projects_status_check
    check (status in ('active', 'completed', 'archived')),
  constraint projects_target_trees_check
    check (target_trees is null or target_trees >= 0)
);

create index projects_organisation_id_idx
  on public.projects (organisation_id);

-- ---------------------------------------------------------------------------
-- People
-- ---------------------------------------------------------------------------

create table public.profiles (
  id                   uuid        not null,
  display_name         text,
  staff_id             text,
  email                text,
  is_super_admin       boolean     not null default false,
  must_change_password boolean     not null default true,
  created_at           timestamptz not null default now(),
  constraint profiles_pkey primary key (id),
  constraint profiles_id_fkey foreign key (id)
    references auth.users (id) on delete cascade,
  constraint profiles_staff_id_key unique (staff_id)
);

create table public.project_members (
  project_id     uuid        not null,
  user_id        uuid        not null,
  role           text        not null,
  collector_code text        not null,
  created_at     timestamptz not null default now(),
  constraint project_members_pkey primary key (project_id, user_id),
  constraint project_members_project_id_fkey foreign key (project_id)
    references public.projects (id) on delete cascade,
  constraint project_members_user_id_fkey foreign key (user_id)
    references public.profiles (id) on delete cascade,
  constraint project_members_role_check check (role in ('admin', 'user')),
  constraint project_members_collector_code_check
    check (collector_code ~ '^[A-Z]{2,4}$'),
  constraint project_members_collector_code_key
    unique (project_id, collector_code)
);

create index project_members_user_id_idx
  on public.project_members (user_id);

-- ---------------------------------------------------------------------------
-- Zones
-- ---------------------------------------------------------------------------

create table public.zones (
  id         uuid        not null default gen_random_uuid(),
  project_id uuid        not null,
  name       text        not null,
  colour     text,
  geom       extensions.geography(Polygon, 4326),
  -- Collectors (profiles.id) assigned to the zone.
  assigned   uuid[]      not null default '{}',
  created_at timestamptz not null default now(),
  constraint zones_pkey primary key (id),
  constraint zones_project_id_fkey foreign key (project_id)
    references public.projects (id) on delete cascade
);

create index zones_project_id_idx on public.zones (project_id);
create index zones_geom_idx on public.zones using gist (geom);

-- ---------------------------------------------------------------------------
-- Trees: one row per phone record. `id` is the phone's record id, so an
-- upload is an idempotent upsert by id. Promoted columns are filled from
-- `record` (the full phone TreeRecord JSON) and `summary` (the phone's
-- TreeSummary) by the sync function.
-- ---------------------------------------------------------------------------

create table public.trees (
  id                 uuid        not null,
  project_id         uuid        not null,
  zone_id            uuid,
  collector_id       uuid        not null,
  device             text,
  app_version        text,
  tag                text        not null,
  captured_at        timestamptz,
  updated_at         timestamptz,
  synced_at          timestamptz not null default now(),
  location           extensions.geography(Point, 4326),
  gps_accuracy_m     double precision,
  height_m           double precision,
  girth_cm           double precision,
  dbh_cm             double precision,
  canopy_ns_m        double precision,
  canopy_ew_m        double precision,
  health             text,
  risk               text,
  defects            text[]      not null default '{}',
  lean_deg           double precision,
  lean_toward        text,
  species_scientific text,
  species_local      text,
  species_confirmed  boolean,
  species_source     text,
  record             jsonb       not null,
  summary            jsonb,
  constraint trees_pkey primary key (id),
  constraint trees_project_id_fkey foreign key (project_id)
    references public.projects (id) on delete cascade,
  constraint trees_zone_id_fkey foreign key (zone_id)
    references public.zones (id) on delete set null,
  constraint trees_collector_id_fkey foreign key (collector_id)
    references public.profiles (id) on delete restrict,
  constraint trees_project_tag_key unique (project_id, tag)
);

create index trees_collector_id_idx on public.trees (collector_id);
create index trees_zone_id_idx on public.trees (zone_id);
create index trees_location_idx on public.trees using gist (location);

create table public.tree_photos (
  tree_id      uuid        not null,
  kind         text        not null,
  storage_path text        not null,
  width        integer,
  height       integer,
  created_at   timestamptz not null default now(),
  constraint tree_photos_pkey primary key (tree_id, kind),
  constraint tree_photos_tree_id_fkey foreign key (tree_id)
    references public.trees (id) on delete cascade,
  constraint tree_photos_kind_check
    check (kind in ('fullTree', 'trunk', 'canopy', 'tag', 'leaf', 'bark'))
);

-- The QC checks the phone ran (TreeSummary.qc), one row per check.
create table public.qc_results (
  id       bigserial   not null,
  tree_id  uuid        not null,
  check_name text      not null,
  severity text        not null,
  detail   text,
  at       timestamptz not null default now(),
  constraint qc_results_pkey primary key (id),
  constraint qc_results_tree_id_fkey foreign key (tree_id)
    references public.trees (id) on delete cascade,
  -- QcSeverity in mapskart_core.
  constraint qc_results_severity_check
    check (severity in ('pass', 'warn', 'fail'))
);

create index qc_results_tree_id_idx on public.qc_results (tree_id);

-- ---------------------------------------------------------------------------
-- Reviews: append-only history; the latest row per tree is its state.
-- ---------------------------------------------------------------------------

create table public.reviews (
  id          bigserial   not null,
  tree_id     uuid        not null,
  state       text        not null,
  -- Null when the state was set by the system (e.g. resubmitted on sync).
  reviewer_id uuid,
  note        text,
  -- The trees.updated_at the reviewer saw. A client review must name the
  -- tree's current version (trigger in the RLS migration), so an approval
  -- can't land on a version nobody reviewed.
  tree_updated_at timestamptz,
  -- clock_timestamp(), not now(): now() is the transaction start, which
  -- could order a review before a push that committed after it.
  at          timestamptz not null default clock_timestamp(),
  constraint reviews_pkey primary key (id),
  constraint reviews_tree_id_fkey foreign key (tree_id)
    references public.trees (id) on delete cascade,
  constraint reviews_reviewer_id_fkey foreign key (reviewer_id)
    references public.profiles (id) on delete set null,
  constraint reviews_state_check
    check (state in ('new', 'approved', 'sent_back', 'resubmitted'))
);

create index reviews_tree_id_at_idx
  on public.reviews (tree_id, at desc, id desc);

-- Current review state of every tree; a tree with no review row is 'new'.
-- security_invoker so the callers' row-level security applies.
create view public.tree_review_state
with (security_invoker = true) as
select
  t.id                         as tree_id,
  coalesce(r.state, 'new')     as state,
  r.note,
  r.at
from public.trees t
left join lateral (
  select rv.state, rv.note, rv.at
  from public.reviews rv
  where rv.tree_id = t.id
  order by rv.at desc, rv.id desc
  limit 1
) r on true;

-- ---------------------------------------------------------------------------
-- Species
-- ---------------------------------------------------------------------------

create table public.species_checks (
  id      bigserial   not null,
  tree_id uuid        not null,
  source  text        not null,
  organs  text[]      not null default '{}',
  matches jsonb       not null default '[]'::jsonb,
  at      timestamptz not null default now(),
  by      uuid,
  constraint species_checks_pkey primary key (id),
  constraint species_checks_tree_id_fkey foreign key (tree_id)
    references public.trees (id) on delete cascade,
  constraint species_checks_by_fkey foreign key (by)
    references public.profiles (id) on delete set null,
  constraint species_checks_source_check
    check (source in ('phone', 'dashboard'))
);

create index species_checks_tree_id_idx on public.species_checks (tree_id);

create table public.species_list (
  id              bigserial   not null,
  project_id      uuid        not null,
  scientific_name text        not null,
  local_name      text,
  -- Hidden species stay on the dashboard list but are not offered on phones.
  shown_on_phones boolean     not null default true,
  created_at      timestamptz not null default now(),
  constraint species_list_pkey primary key (id),
  constraint species_list_project_id_fkey foreign key (project_id)
    references public.projects (id) on delete cascade,
  constraint species_list_project_name_key
    unique (project_id, scientific_name)
);

-- ---------------------------------------------------------------------------
-- Devices and audit
-- ---------------------------------------------------------------------------

create table public.devices (
  user_id       uuid        not null,
  device_name   text        not null,
  app_version   text,
  last_sync_at  timestamptz,
  pending_count integer     not null default 0,
  constraint devices_pkey primary key (user_id, device_name),
  constraint devices_user_id_fkey foreign key (user_id)
    references public.profiles (id) on delete cascade,
  constraint devices_pending_count_check check (pending_count >= 0)
);

-- Who did what, when (review, role change, settings change).
create table public.audit_log (
  id         bigserial   not null,
  actor_id   uuid,
  action     text        not null,
  project_id uuid,
  target_id  text,
  details    jsonb       not null default '{}'::jsonb,
  at         timestamptz not null default now(),
  constraint audit_log_pkey primary key (id),
  constraint audit_log_actor_id_fkey foreign key (actor_id)
    references public.profiles (id) on delete set null,
  constraint audit_log_project_id_fkey foreign key (project_id)
    references public.projects (id) on delete set null
);

create index audit_log_project_id_at_idx
  on public.audit_log (project_id, at desc);
