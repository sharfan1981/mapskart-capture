-- Mapskart Capture: server additions for the web dashboard (Plan 3).
--
--   * has_aal2()                  true when the caller's JWT is at aal2
--                                 (2-step done)
--   * 2-step on Admin writes      reviews_insert and project_members_insert/
--                                 update/delete re-created with has_aal2()
--                                 on their Admin and Super Admin branches
--   * species_checks_insert       Admins (aal2) add 'dashboard' species
--                                 checks
--   * tree_rows, zone_shapes      read views for the table and the map
--   * dashboard_overview(project) the Overview screen's numbers
--   * next_collector_code(...)    a free collector code for a new member
--                                 (service role only)
--   * project_members_guard_code  a new member's code may not appear in
--                                 another collector's tags
--   * audit triggers              reviews, member changes and settings
--                                 changes each write one audit_log row
--
-- The phone path is unchanged: sync_push (security definer, bypasses RLS),
-- my_projects and my_reviews_since never need aal2. Only the Admin and
-- Super Admin write branches do.

-- ---------------------------------------------------------------------------
-- has_aal2
-- ---------------------------------------------------------------------------
-- Supabase Auth puts the authenticator assurance level in the JWT's `aal`
-- claim: aal1 after a password, aal2 after the TOTP step. A JWT without the
-- claim counts as aal1.

create function public.has_aal2()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce((select auth.jwt()) ->> 'aal', 'aal1') = 'aal2';
$$;

revoke execute on function public.has_aal2() from public, anon;
grant execute on function public.has_aal2() to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 2-step on Admin writes. Same rules as in the RLS migration, with
-- has_aal2() added to the Admin and Super Admin branches.
-- ---------------------------------------------------------------------------

drop policy reviews_insert on public.reviews;

create policy reviews_insert on public.reviews
  for insert to authenticated
  with check (
    reviewer_id = (select auth.uid())
    and state in ('approved', 'sent_back')
    and (
      ((select public.is_super_admin()) and (select public.has_aal2()))
      or (
        exists (
          select 1
            from public.trees t
           where t.id = reviews.tree_id
             and public.project_role(t.project_id) = 'admin'
        )
        and (select public.has_aal2())
      )
    )
  );

drop policy project_members_insert on public.project_members;

create policy project_members_insert on public.project_members
  for insert to authenticated
  with check (
    ((select public.is_super_admin()) and (select public.has_aal2()))
    or (
      role = 'user'
      and public.project_role(project_id) = 'admin'
      and public.shares_organisation(project_id, user_id)
      and (select public.has_aal2())
    )
  );

drop policy project_members_update on public.project_members;

create policy project_members_update on public.project_members
  for update to authenticated
  using ((select public.is_super_admin()) and (select public.has_aal2()))
  with check ((select public.is_super_admin()) and (select public.has_aal2()));

drop policy project_members_delete on public.project_members;

create policy project_members_delete on public.project_members
  for delete to authenticated
  using (
    ((select public.is_super_admin()) and (select public.has_aal2()))
    or (
      role = 'user'
      and public.project_role(project_id) = 'admin'
      and (select public.has_aal2())
    )
  );

-- ---------------------------------------------------------------------------
-- species_checks: an Admin of the tree's project (or Super Admin), at aal2,
-- may record a dashboard Pl@ntNet check in their own name. Phone checks
-- arrive through the server only. `id` and `at` stay server-set.
-- ---------------------------------------------------------------------------

grant insert (tree_id, source, organs, matches, by)
  on public.species_checks
  to authenticated;

grant usage on sequence public.species_checks_id_seq to authenticated;

create policy species_checks_insert on public.species_checks
  for insert to authenticated
  with check (
    species_checks.source = 'dashboard'
    and species_checks.by = (select auth.uid())
    and (
      ((select public.is_super_admin()) and (select public.has_aal2()))
      or (
        exists (
          select 1
            from public.trees t
           where t.id = species_checks.tree_id
             and public.project_role(t.project_id) = 'admin'
        )
        and (select public.has_aal2())
      )
    )
  );

-- ---------------------------------------------------------------------------
-- Read views. security_invoker so the caller's row-level security applies:
-- a caller gets exactly the trees (and zones) they may see.
-- ---------------------------------------------------------------------------

-- One row per visible tree, with what the Tree records table and the map
-- show. collector_name is null when the caller can't read the collector's
-- profile (e.g. a collector who has left every project of the caller's).
create view public.tree_rows
with (security_invoker = true) as
select
  t.id,
  t.project_id,
  t.zone_id,
  t.tag,
  t.collector_id,
  t.captured_at,
  t.updated_at,
  t.synced_at,
  t.height_m,
  t.dbh_cm,
  t.species_scientific,
  t.species_local,
  t.health,
  t.risk,
  t.device,
  t.app_version,
  t.gps_accuracy_m,
  z.name                                              as zone_name,
  coalesce(p.display_name, p.staff_id)                as collector_name,
  extensions.st_y(t.location::extensions.geometry)    as lat,
  extensions.st_x(t.location::extensions.geometry)    as lng,
  s.state                                             as review_state,
  s.note                                              as review_note,
  (
    select count(*)
      from public.qc_results q
     where q.tree_id = t.id
       and q.severity in ('warn', 'fail')
  )::integer                                          as qc_flags
from public.trees t
join public.tree_review_state s on s.tree_id = t.id
left join public.zones z on z.id = t.zone_id
left join public.profiles p on p.id = t.collector_id;

-- Zone outlines for the map, as GeoJSON geometry objects.
create view public.zone_shapes
with (security_invoker = true) as
select
  z.id,
  z.project_id,
  z.name,
  z.colour,
  extensions.st_asgeojson(z.geom)::jsonb as geojson
from public.zones z;

revoke all on public.tree_rows, public.zone_shapes from anon, authenticated;
grant select on public.tree_rows, public.zone_shapes
  to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- dashboard_overview
-- ---------------------------------------------------------------------------
-- The Overview screen in one call. Scoped by row-level security (security
-- invoker, reads tree_rows): a User gets their own trees, an Admin their
-- projects, a Super Admin everything. p_project narrows that to one
-- project; null means every project the caller can see.
--
--   captured, captured_week   trees; captured in the last 7 days
--   approved, sent_back       by current review state
--   waiting                   new + resubmitted
--   qc_flagged                waiting trees with a warn/fail QC result
--   pending_on_phones         sum of devices.pending_count (visible devices;
--                             with p_project, its members' devices)
--   per_day                   14 x {day: 'YYYY-MM-DD', n}, oldest first,
--                             by captured_at in Asia/Kuala_Lumpur,
--                             zero-filled
--   by_collector              [{user_id, name, trees, fixes, last_sync}]
--   by_project                [{project_id, name, organisation, zones,
--                               trees, fixes, last_sync}]
-- `fixes` counts trees currently sent back; `last_sync` is the latest
-- trees.synced_at.

create function public.dashboard_overview(p_project uuid)
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  with
  scoped as (
    select r.project_id, r.collector_id, r.collector_name, r.captured_at,
           r.synced_at, r.review_state, r.qc_flags
      from public.tree_rows r
     where p_project is null or r.project_id = p_project
  ),
  today as (
    select (now() at time zone 'Asia/Kuala_Lumpur')::date as d
  ),
  days as (
    select td.d - 13 + g.i as day
      from today td
     cross join generate_series(0, 13) as g(i)
  ),
  day_counts as (
    select (s.captured_at at time zone 'Asia/Kuala_Lumpur')::date as day,
           count(*) as n
      from scoped s
     where s.captured_at is not null
     group by 1
  ),
  collectors as (
    select s.collector_id,
           max(s.collector_name) as name,
           count(*) as trees,
           count(*) filter (where s.review_state = 'sent_back') as fixes,
           max(s.synced_at) as last_sync
      from scoped s
     group by s.collector_id
  ),
  project_trees as (
    select s.project_id,
           count(*) as trees,
           count(*) filter (where s.review_state = 'sent_back') as fixes,
           max(s.synced_at) as last_sync
      from scoped s
     group by s.project_id
  )
  select jsonb_build_object(
    'captured', (select count(*) from scoped),
    'captured_week', (
      select count(*) from scoped s
       where s.captured_at >= now() - interval '7 days'
    ),
    'approved', (
      select count(*) from scoped s where s.review_state = 'approved'
    ),
    'waiting', (
      select count(*) from scoped s
       where s.review_state in ('new', 'resubmitted')
    ),
    'qc_flagged', (
      select count(*) from scoped s
       where s.review_state in ('new', 'resubmitted')
         and s.qc_flags > 0
    ),
    'sent_back', (
      select count(*) from scoped s where s.review_state = 'sent_back'
    ),
    'pending_on_phones', (
      select coalesce(sum(d.pending_count), 0)
        from public.devices d
       where p_project is null
          or exists (
            select 1
              from public.project_members m
             where m.user_id = d.user_id
               and m.project_id = p_project
          )
    ),
    'per_day', (
      select jsonb_agg(
               jsonb_build_object(
                 'day', to_char(dy.day, 'YYYY-MM-DD'),
                 'n', coalesce(dc.n, 0)
               )
               order by dy.day
             )
        from days dy
        left join day_counts dc on dc.day = dy.day
    ),
    'by_collector', (
      select coalesce(
               jsonb_agg(
                 jsonb_build_object(
                   'user_id', c.collector_id,
                   'name', c.name,
                   'trees', c.trees,
                   'fixes', c.fixes,
                   'last_sync', c.last_sync
                 )
                 order by c.trees desc, c.name, c.collector_id
               ),
               '[]'::jsonb
             )
        from collectors c
    ),
    'by_project', (
      select coalesce(
               jsonb_agg(
                 jsonb_build_object(
                   'project_id', p.id,
                   'name', p.name,
                   'organisation', o.name,
                   'zones', (
                     select count(*) from public.zones z
                      where z.project_id = p.id
                   ),
                   'trees', coalesce(pt.trees, 0),
                   'fixes', coalesce(pt.fixes, 0),
                   'last_sync', pt.last_sync
                 )
                 order by p.name, p.id
               ),
               '[]'::jsonb
             )
        from public.projects p
        left join public.organisations o on o.id = p.organisation_id
        left join project_trees pt on pt.project_id = p.id
       where p_project is null or p.id = p_project
    )
  );
$$;

revoke execute on function public.dashboard_overview(uuid) from public, anon;
grant execute on function public.dashboard_overview(uuid)
  to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Collector codes
-- ---------------------------------------------------------------------------
-- A collector's code is part of their tags ({tag_prefix}{code}-{NNNNN}), so
-- a code must stay unique in a project even after its member has left:
-- tags already on trees keep it in use.

-- A free collector code for a new member of p_project named p_name, for the
-- admin_users Edge Function (service role only). Tries, in order:
--   1. the name's initials (A-Z, upper case): 2, then 3, then 4 letters,
--      continuing with the name's letters (a one-word name uses its own
--      letters; a name with fewer than 2 letters is padded with X);
--   2. the 2-letter base with one, then two letters A-Z appended;
--   3. every 2-, 3- and 4-letter code, in alphabetical order.
-- A code is in use when a member of the project has it, or when a tag of
-- the project starts with {tag_prefix}{code}-. Raises errcode P0002
-- 'project_not_found' for an unknown project and P0001
-- 'no_collector_code' when every code is in use.
create function public.next_collector_code(p_project uuid, p_name text)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  c_alpha    constant text := 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  v_prefix   text;
  v_used     text[];
  v_initials text;
  v_letters  text;
  v_source   text;
  v_base     text;
  v_code     text;
  v_n        integer;
  v_i        integer;
  v_j        integer;
  v_k        integer;
begin
  select p.tag_prefix into v_prefix
    from public.projects p
   where p.id = p_project;
  if not found then
    raise exception 'project_not_found' using errcode = 'P0002';
  end if;

  -- Codes in use: members' codes, and the code part of every tag that
  -- starts with the prefix ({prefix}{code}-...: the text up to the first
  -- '-' after the prefix). Compared with left(), never as a pattern.
  v_used := array(
    select m.collector_code
      from public.project_members m
     where m.project_id = p_project
    union
    select split_part(substr(t.tag, length(v_prefix) + 1), '-', 1)
      from public.trees t
     where t.project_id = p_project
       and left(t.tag, length(v_prefix)) = v_prefix
       and strpos(substr(t.tag, length(v_prefix) + 1), '-') > 0
  );

  v_initials := coalesce((
    select string_agg(left(w.word, 1), '' order by w.n)
      from regexp_split_to_table(upper(coalesce(p_name, '')), '[^A-Z]+')
           with ordinality as w(word, n)
     where w.word <> ''
  ), '');
  v_letters := regexp_replace(upper(coalesce(p_name, '')), '[^A-Z]', '', 'g');
  v_source := case when length(v_initials) >= 2
                   then v_initials || v_letters
                   else v_letters end || 'XX';
  v_base := left(v_source, 2);

  -- 1. Initials, then more of the name.
  for v_n in 2..4 loop
    v_code := left(v_source, v_n);
    if not (v_code = any(v_used)) then
      return v_code;
    end if;
  end loop;

  -- 2. The base with letters appended.
  for v_i in 1..26 loop
    v_code := v_base || substr(c_alpha, v_i, 1);
    if not (v_code = any(v_used)) then
      return v_code;
    end if;
  end loop;
  for v_i in 1..26 loop
    for v_j in 1..26 loop
      v_code := v_base || substr(c_alpha, v_i, 1) || substr(c_alpha, v_j, 1);
      if not (v_code = any(v_used)) then
        return v_code;
      end if;
    end loop;
  end loop;

  -- 3. Every other combination.
  for v_n in 2..4 loop
    for v_i in 0..(26 ^ v_n)::integer - 1 loop
      v_code := '';
      v_k := v_i;
      for v_j in 1..v_n loop
        v_code := substr(c_alpha, v_k % 26 + 1, 1) || v_code;
        v_k := v_k / 26;
      end loop;
      if not (v_code = any(v_used)) then
        return v_code;
      end if;
    end loop;
  end loop;

  raise exception 'no_collector_code' using errcode = 'P0001';
end;
$$;

revoke execute on function public.next_collector_code(uuid, text)
  from public, anon, authenticated;
grant execute on function public.next_collector_code(uuid, text)
  to service_role;

-- A new member's code may not appear in a tag of the project made by a
-- different collector (errcode 23505, message 'collector_code_in_use'). A
-- returning collector may get their old code back. Not security definer:
-- an Admin, a Super Admin, the service role and the owner all see every
-- tree of the project, and anyone else is refused by RLS anyway, without
-- learning which codes the project's tags use.
create function public.project_members_guard_code()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if exists (
    select 1
      from public.trees t
      join public.projects p on p.id = t.project_id
     where t.project_id = new.project_id
       and t.collector_id <> new.user_id
       and left(t.tag, length(p.tag_prefix || new.collector_code || '-'))
           = p.tag_prefix || new.collector_code || '-'
  ) then
    raise exception 'collector_code_in_use'
      using errcode = '23505',
            detail = 'another collector''s tags in this project use the code';
  end if;
  return new;
end;
$$;

revoke execute on function public.project_members_guard_code()
  from public, anon;

create trigger project_members_guard_code
  before insert on public.project_members
  for each row execute function public.project_members_guard_code();

-- ---------------------------------------------------------------------------
-- Audit triggers. Each change writes one audit_log row: actor_id is
-- auth.uid() (null for the service role and the owner), plus action,
-- project_id, target_id and details. security definer: clients have no
-- write grant on audit_log.
-- ---------------------------------------------------------------------------

-- reviews insert -> 'review' {state, note}; target is the tree. This also
-- records the 'resubmitted' rows sync_push writes (actor: the collector).
create function public.audit_review()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.audit_log (actor_id, action, project_id, target_id, details)
  select (select auth.uid()), 'review', t.project_id, new.tree_id::text,
         jsonb_build_object('state', new.state, 'note', new.note)
    from public.trees t
   where t.id = new.tree_id;
  return null;
end;
$$;

-- project_members insert -> 'member_add' {role, code};
-- update of role -> 'member_role' {from, to};
-- delete -> 'member_remove' {role}. Target is the member's user id.
create function public.audit_project_member()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_project uuid;
begin
  if tg_op = 'INSERT' then
    insert into public.audit_log
      (actor_id, action, project_id, target_id, details)
    values ((select auth.uid()), 'member_add', new.project_id,
            new.user_id::text,
            jsonb_build_object('role', new.role, 'code', new.collector_code));
  elsif tg_op = 'UPDATE' then
    insert into public.audit_log
      (actor_id, action, project_id, target_id, details)
    values ((select auth.uid()), 'member_role', new.project_id,
            new.user_id::text,
            jsonb_build_object('from', old.role, 'to', new.role));
  else
    -- When the whole project is being deleted (cascade), it is gone
    -- already: keep the row, without the project.
    select p.id into v_project
      from public.projects p
     where p.id = old.project_id;
    insert into public.audit_log
      (actor_id, action, project_id, target_id, details)
    values ((select auth.uid()), 'member_remove', v_project,
            old.user_id::text,
            jsonb_build_object('role', old.role));
  end if;
  return null;
end;
$$;

-- projects update of settings -> 'settings' {}; target is the project.
create function public.audit_project_settings()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.audit_log (actor_id, action, project_id, target_id, details)
  values ((select auth.uid()), 'settings', new.id, new.id::text, '{}'::jsonb);
  return null;
end;
$$;

revoke execute on function public.audit_review()
  from public, anon, authenticated;
revoke execute on function public.audit_project_member()
  from public, anon, authenticated;
revoke execute on function public.audit_project_settings()
  from public, anon, authenticated;

create trigger audit_review
  after insert on public.reviews
  for each row execute function public.audit_review();

create trigger audit_member_add
  after insert on public.project_members
  for each row execute function public.audit_project_member();

create trigger audit_member_role
  after update of role on public.project_members
  for each row
  when (old.role is distinct from new.role)
  execute function public.audit_project_member();

create trigger audit_member_remove
  after delete on public.project_members
  for each row execute function public.audit_project_member();

create trigger audit_project_settings
  after update of settings on public.projects
  for each row
  when (old.settings is distinct from new.settings)
  execute function public.audit_project_settings();
