-- Mapskart Capture: access rules (row-level security).
--
-- Follows the spec's "Access rules (row-level security)" section:
--   * Super Admin (profiles.is_super_admin): every row.
--   * Admin of a project: reads all trees, photos, zones and members of that
--     project; writes reviews, members (Users only), zones, the species list
--     and the project settings.
--   * User of a project: reads their own trees and the reviews on them, and
--     the project's zones, species list and settings.
--   * Super Admins create organisations and projects and appoint Admins;
--     Admins add Users only.
--
-- Trees, tree_photos and qc_results are never written by clients: the
-- security definer function sync_push (next migration) is the only path.
-- anon has no policies at all, so every table reads as empty for it.
-- Every policy is `to authenticated`; service_role and the owner bypass RLS.

-- ---------------------------------------------------------------------------
-- Helper functions. security definer so they read profiles/project_members
-- without going through RLS (no policy recursion); stable so the planner
-- may cache them per statement.
-- ---------------------------------------------------------------------------

create function public.is_super_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select p.is_super_admin
       from public.profiles p
      where p.id = (select auth.uid())),
    false
  );
$$;

-- The caller's role in project p: 'admin', 'user' or null.
create function public.project_role(p uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select m.role
    from public.project_members m
   where m.project_id = p
     and m.user_id = (select auth.uid());
$$;

-- True when the caller is a Super Admin or a member of project p.
create function public.can_see_project(p uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_super_admin() or public.project_role(p) is not null;
$$;

-- True when p_user is already a member of another project in the same
-- organisation as p_project. An Admin may add only such people (R8); new
-- accounts are created and added server-side.
-- Answers only for an Admin of p_project or a Super Admin (false for anyone
-- else), so it is not a membership oracle for arbitrary callers.
create function public.shares_organisation(p_project uuid, p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select (public.is_super_admin() or public.project_role(p_project) = 'admin')
     and exists (
    select 1
      from public.project_members m
      join public.projects pm on pm.id = m.project_id
      join public.projects pt on pt.id = p_project
     where m.user_id = p_user
       and m.project_id <> p_project
       and pm.organisation_id = pt.organisation_id
  );
$$;

-- The people an Admin may add to p_project (R8): members of OTHER projects
-- in the same organisation who are not in p_project yet. Only an Admin of
-- p_project or a Super Admin gets rows; anyone else gets zero rows.
create function public.org_candidates(p_project uuid)
returns table (user_id uuid, display_name text, staff_id text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.display_name, p.staff_id
    from public.profiles p
   where (public.is_super_admin() or public.project_role(p_project) = 'admin')
     and exists (
       select 1
         from public.project_members m
         join public.projects pm on pm.id = m.project_id
         join public.projects pt on pt.id = p_project
        where m.user_id = p.id
          and m.project_id <> p_project
          and pm.organisation_id = pt.organisation_id
     )
     and not exists (
       select 1
         from public.project_members x
        where x.project_id = p_project
          and x.user_id = p.id
     )
   order by p.display_name, p.id;
$$;

revoke execute on function public.is_super_admin() from public, anon;
revoke execute on function public.project_role(uuid) from public, anon;
revoke execute on function public.can_see_project(uuid) from public, anon;
grant execute on function public.is_super_admin() to authenticated, service_role;
grant execute on function public.project_role(uuid) to authenticated, service_role;
grant execute on function public.can_see_project(uuid) to authenticated, service_role;
revoke execute on function public.shares_organisation(uuid, uuid) from public, anon;
grant execute on function public.shares_organisation(uuid, uuid)
  to authenticated, service_role;
revoke execute on function public.org_candidates(uuid) from public, anon;
grant execute on function public.org_candidates(uuid)
  to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Table privileges. Start from nothing for the client roles, then grant only
-- what a policy below can allow. RLS then decides which rows.
-- ---------------------------------------------------------------------------

revoke all on
  public.organisations, public.projects, public.profiles,
  public.project_members, public.zones, public.trees, public.tree_photos,
  public.qc_results, public.reviews, public.species_checks,
  public.species_list, public.devices, public.audit_log,
  public.tree_review_state
from anon, authenticated;

-- Reads: anon may query (and gets zero rows, as it has no policy).
grant select on
  public.organisations, public.projects, public.profiles,
  public.project_members, public.zones, public.trees, public.tree_photos,
  public.qc_results, public.reviews, public.species_checks,
  public.species_list, public.devices, public.audit_log,
  public.tree_review_state
to anon, authenticated;

-- Writes, for authenticated only. trees, tree_photos, qc_results,
-- species_checks, devices and audit_log get none: the server writes them.
grant insert, update, delete on
  public.organisations, public.projects, public.profiles,
  public.project_members, public.zones, public.species_list
to authenticated;

-- Reviews are append-only history. Only these columns: `id` and `at` stay
-- server-set, so a client can't date a review to win "latest row wins".
-- tree_updated_at is the tree version the reviewer saw (checked below).
grant insert (tree_id, state, note, reviewer_id, tree_updated_at)
  on public.reviews
  to authenticated;

-- Sequences: nothing by default (Supabase grants all on them), then only
-- the usage that client inserts need (nextval for the bigserial ids).
revoke all on all sequences in schema public from anon, authenticated;

grant usage on sequence
  public.reviews_id_seq, public.species_list_id_seq
to authenticated;

-- ---------------------------------------------------------------------------
-- Enable RLS on every public table.
-- ---------------------------------------------------------------------------

alter table public.organisations   enable row level security;
alter table public.projects        enable row level security;
alter table public.profiles        enable row level security;
alter table public.project_members enable row level security;
alter table public.zones           enable row level security;
alter table public.trees           enable row level security;
alter table public.tree_photos     enable row level security;
alter table public.qc_results      enable row level security;
alter table public.reviews         enable row level security;
alter table public.species_checks  enable row level security;
alter table public.species_list    enable row level security;
alter table public.devices         enable row level security;
alter table public.audit_log       enable row level security;

-- ---------------------------------------------------------------------------
-- organisations: members read the organisation of their projects;
-- only Super Admin writes.
-- ---------------------------------------------------------------------------

create policy organisations_select on public.organisations
  for select to authenticated
  using (
    (select public.is_super_admin())
    or exists (
      select 1
        from public.projects pr
       where pr.organisation_id = organisations.id
         and public.project_role(pr.id) is not null
    )
  );

create policy organisations_insert on public.organisations
  for insert to authenticated
  with check ((select public.is_super_admin()));

create policy organisations_update on public.organisations
  for update to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

create policy organisations_delete on public.organisations
  for delete to authenticated
  using ((select public.is_super_admin()));

-- ---------------------------------------------------------------------------
-- projects: members read; Super Admin creates and deletes; an Admin may
-- update the project's settings only (guarded by the trigger below).
-- ---------------------------------------------------------------------------

create policy projects_select on public.projects
  for select to authenticated
  using (public.can_see_project(id));

create policy projects_insert on public.projects
  for insert to authenticated
  with check ((select public.is_super_admin()));

create policy projects_update on public.projects
  for update to authenticated
  using ((select public.is_super_admin()) or public.project_role(id) = 'admin')
  with check (
    (select public.is_super_admin()) or public.project_role(id) = 'admin'
  );

create policy projects_delete on public.projects
  for delete to authenticated
  using ((select public.is_super_admin()));

-- An Admin may change `settings` only; every other column is Super Admin's.
create function public.projects_guard_update()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user = 'authenticated'
     and not public.is_super_admin()
     -- Fail closed: every column except settings, including future ones.
     and (to_jsonb(new) - 'settings') is distinct from
         (to_jsonb(old) - 'settings')
  then
    raise exception 'only a Super Admin may change this project field'
      using errcode = '42501';
  end if;
  return new;
end;
$$;

revoke execute on function public.projects_guard_update() from public, anon;

create trigger projects_guard_update
  before update on public.projects
  for each row execute function public.projects_guard_update();

-- ---------------------------------------------------------------------------
-- profiles: a user reads their own profile; an Admin reads the profiles of
-- the members of their projects (names on the Users screen). A user may
-- change only their own display_name (trigger below). Super Admin: all.
-- New profiles are made server-side (account creation), or by Super Admin.
-- ---------------------------------------------------------------------------

create policy profiles_select on public.profiles
  for select to authenticated
  using (
    id = (select auth.uid())
    or (select public.is_super_admin())
    or exists (
      select 1
        from public.project_members m
       where m.user_id = profiles.id
         and public.project_role(m.project_id) = 'admin'
    )
  );

create policy profiles_insert on public.profiles
  for insert to authenticated
  with check ((select public.is_super_admin()));

create policy profiles_update on public.profiles
  for update to authenticated
  using (id = (select auth.uid()) or (select public.is_super_admin()))
  with check (id = (select auth.uid()) or (select public.is_super_admin()));

create policy profiles_delete on public.profiles
  for delete to authenticated
  using ((select public.is_super_admin()));

create function public.profiles_guard_update()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user = 'authenticated'
     and not public.is_super_admin()
     -- Fail closed: every column except display_name, including future ones.
     and (to_jsonb(new) - 'display_name') is distinct from
         (to_jsonb(old) - 'display_name')
  then
    raise exception 'only display_name may be changed on your profile'
      using errcode = '42501';
  end if;
  return new;
end;
$$;

revoke execute on function public.profiles_guard_update() from public, anon;

create trigger profiles_guard_update
  before update on public.profiles
  for each row execute function public.profiles_guard_update();

-- ---------------------------------------------------------------------------
-- project_members: a user reads their own membership rows; an Admin reads
-- every row of their project and may add or remove role 'user' rows there
-- only, and only people already in another project of the same
-- organisation (R8). Super Admin appoints Admins and changes any row.
-- ---------------------------------------------------------------------------

create policy project_members_select on public.project_members
  for select to authenticated
  using (
    user_id = (select auth.uid())
    or (select public.is_super_admin())
    or public.project_role(project_id) = 'admin'
  );

create policy project_members_insert on public.project_members
  for insert to authenticated
  with check (
    (select public.is_super_admin())
    or (
      role = 'user'
      and public.project_role(project_id) = 'admin'
      and public.shares_organisation(project_id, user_id)
    )
  );

create policy project_members_update on public.project_members
  for update to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

create policy project_members_delete on public.project_members
  for delete to authenticated
  using (
    (select public.is_super_admin())
    or (role = 'user' and public.project_role(project_id) = 'admin')
  );

-- ---------------------------------------------------------------------------
-- zones and species_list: members read; Admins of the project write.
-- ---------------------------------------------------------------------------

create policy zones_select on public.zones
  for select to authenticated
  using (public.can_see_project(project_id));

create policy zones_insert on public.zones
  for insert to authenticated
  with check (
    (select public.is_super_admin()) or public.project_role(project_id) = 'admin'
  );

create policy zones_update on public.zones
  for update to authenticated
  using (
    (select public.is_super_admin()) or public.project_role(project_id) = 'admin'
  )
  with check (
    (select public.is_super_admin()) or public.project_role(project_id) = 'admin'
  );

create policy zones_delete on public.zones
  for delete to authenticated
  using (
    (select public.is_super_admin()) or public.project_role(project_id) = 'admin'
  );

create policy species_list_select on public.species_list
  for select to authenticated
  using (public.can_see_project(project_id));

create policy species_list_insert on public.species_list
  for insert to authenticated
  with check (
    (select public.is_super_admin()) or public.project_role(project_id) = 'admin'
  );

create policy species_list_update on public.species_list
  for update to authenticated
  using (
    (select public.is_super_admin()) or public.project_role(project_id) = 'admin'
  )
  with check (
    (select public.is_super_admin()) or public.project_role(project_id) = 'admin'
  );

create policy species_list_delete on public.species_list
  for delete to authenticated
  using (
    (select public.is_super_admin()) or public.project_role(project_id) = 'admin'
  );

-- ---------------------------------------------------------------------------
-- trees: Super Admin all; Admin all of their project; a User their own
-- trees in projects they still belong to. No write policies: sync_push only.
-- ---------------------------------------------------------------------------

create policy trees_select on public.trees
  for select to authenticated
  using (
    (select public.is_super_admin())
    or public.project_role(project_id) = 'admin'
    or (
      collector_id = (select auth.uid())
      and public.project_role(project_id) is not null
    )
  );

-- Rows hanging off a tree mirror the tree rule: visible when the tree is.
-- The subquery on trees is itself filtered by trees_select.

create policy tree_photos_select on public.tree_photos
  for select to authenticated
  using (exists (select 1 from public.trees t where t.id = tree_photos.tree_id));

create policy qc_results_select on public.qc_results
  for select to authenticated
  using (exists (select 1 from public.trees t where t.id = qc_results.tree_id));

create policy species_checks_select on public.species_checks
  for select to authenticated
  using (
    exists (select 1 from public.trees t where t.id = species_checks.tree_id)
  );

-- ---------------------------------------------------------------------------
-- reviews: readable with the tree (Users see reviews on their own trees);
-- written only by an Admin of the tree's project (or Super Admin), in their
-- own name, as approved or sent_back, for the tree's current version
-- (tree_updated_at, trigger below). 'resubmitted' is set by sync_push.
-- Append-only: no update or delete.
-- ---------------------------------------------------------------------------

create policy reviews_select on public.reviews
  for select to authenticated
  using (exists (select 1 from public.trees t where t.id = reviews.tree_id));

create policy reviews_insert on public.reviews
  for insert to authenticated
  with check (
    reviewer_id = (select auth.uid())
    and state in ('approved', 'sent_back')
    and (
      (select public.is_super_admin())
      or exists (
        select 1
          from public.trees t
         where t.id = reviews.tree_id
           and public.project_role(t.project_id) = 'admin'
      )
    )
  );

-- The tree's current version, locked `for share` until the caller's
-- transaction ends, for a caller who may review the tree (Super Admin, or
-- Admin of its project); null for anyone else, and then nothing is locked.
-- The lock orders a review against sync_push, which holds the tree row
-- `for update`: a review waits for an in-flight push and then sees its new
-- version; a push waits for the review and then sees it, and marks the
-- tree resubmitted.
create function public.tree_version_for_review(p_tree uuid)
returns timestamptz
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_project uuid;
  v_updated timestamptz;
begin
  select t.project_id into v_project
    from public.trees t
   where t.id = p_tree;
  if v_project is null
     or not (public.is_super_admin()
             or public.project_role(v_project) = 'admin') then
    return null;
  end if;
  select t.updated_at into v_updated
    from public.trees t
   where t.id = p_tree
     for share;
  return v_updated;
end;
$$;

revoke execute on function public.tree_version_for_review(uuid)
  from public, anon;
grant execute on function public.tree_version_for_review(uuid)
  to authenticated, service_role;

-- A client review must name the version of the tree it reviewed, and that
-- must still be the tree's current version (else errcode 42501, message
-- 'stale_tree_version': reload the tree and review again). Not security
-- definer, so current_user is the caller: sync_push (security definer)
-- and the owner are not checked here.
create function public.reviews_guard_insert()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user = 'authenticated'
     and (new.tree_updated_at is null
          or new.tree_updated_at is distinct from
             public.tree_version_for_review(new.tree_id))
  then
    raise exception 'stale_tree_version'
      using errcode = '42501',
            detail = 'tree_updated_at must equal the tree''s updated_at';
  end if;
  return new;
end;
$$;

revoke execute on function public.reviews_guard_insert() from public, anon;

create trigger reviews_guard_insert
  before insert on public.reviews
  for each row execute function public.reviews_guard_insert();

-- ---------------------------------------------------------------------------
-- devices: a user reads their own; an Admin reads those of their project's
-- members; Super Admin all. Written by the server (sync).
-- ---------------------------------------------------------------------------

create policy devices_select on public.devices
  for select to authenticated
  using (
    user_id = (select auth.uid())
    or (select public.is_super_admin())
    or exists (
      select 1
        from public.project_members m
       where m.user_id = devices.user_id
         and public.project_role(m.project_id) = 'admin'
    )
  );

-- ---------------------------------------------------------------------------
-- audit_log: Admins read their project's entries; Super Admin all.
-- Written by the server only.
-- ---------------------------------------------------------------------------

create policy audit_log_select on public.audit_log
  for select to authenticated
  using (
    (select public.is_super_admin())
    or public.project_role(project_id) = 'admin'
  );
