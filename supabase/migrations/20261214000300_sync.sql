-- Mapskart Capture: sync RPCs for the phone.
--
--   * my_projects()            the caller's memberships (project, role, code)
--   * sync_push(project, items) idempotent upload of tree records
--   * my_reviews_since(since)  latest review state of the caller's own trees
--
-- sync_push is the only path that writes trees, tree_photos and qc_results
-- (clients have no write grants on them), so it is security definer and
-- checks everything itself. The two readers are security invoker: row-level
-- security already gives the caller exactly their own rows.
--
-- sync_push error contract:
--   * whole call: raises errcode 42501, message 'not_member', when the
--     caller is not a member of p_project (Super Admin included); raises
--     errcode 22023, message 'invalid', when p_items is not a JSON array
--     or holds more than 200 items.
--   * per item, in `rejected` with the record id (the raw text when it is
--     not a uuid, null when absent):
--       wrong_project  record.projectId is not p_project
--       not_owner      the id belongs to another collector or project
--       duplicate_tag  another tree of the project has the tag
--       invalid        malformed record, summary, photo or device
--     A rejected item changes nothing; the other items still commit.
--   * an item older than the stored tree (record.updatedAt < updated_at) is
--     listed in `accepted` but writes nothing.

-- ---------------------------------------------------------------------------
-- my_projects
-- ---------------------------------------------------------------------------

create function public.my_projects()
returns table (
  project_id     uuid,
  name           text,
  role           text,
  tag_prefix     text,
  collector_code text,
  settings       jsonb
)
language sql
stable
security invoker
set search_path = ''
as $$
  select p.id, p.name, m.role, p.tag_prefix, m.collector_code, p.settings
    from public.project_members m
    join public.projects p on p.id = m.project_id
   where m.user_id = (select auth.uid())
   order by p.name, p.id;
$$;

revoke execute on function public.my_projects() from public, anon;
grant execute on function public.my_projects() to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- sync_push
-- ---------------------------------------------------------------------------

create function public.sync_push(p_project uuid, p_items jsonb)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid       uuid := (select auth.uid());
  v_accepted  jsonb := '[]'::jsonb;
  v_rejected  jsonb := '[]'::jsonb;
  v_item      jsonb;
  v_rec       jsonb;
  v_sum       jsonb;
  v_gps       jsonb;
  v_species   jsonb;
  v_device    jsonb;
  v_photo     jsonb;
  v_qc        jsonb;
  v_raw_id    text;
  v_id        uuid;
  v_tag       text;
  v_updated   timestamptz;
  v_exists    boolean;
  v_old_project   uuid;
  v_old_collector uuid;
  v_old_updated   timestamptz;
  v_state     text;
  v_lat       double precision;
  v_lng       double precision;
  v_location  extensions.geography;
  v_zone      uuid;
  v_dev_name  text;
  v_dev_ver   text;
  v_code      text;
  v_written   uuid;
  v_constraint text;
begin
  if v_uid is null or not exists (
    select 1
      from public.project_members m
     where m.project_id = p_project
       and m.user_id = v_uid
  ) then
    raise exception 'not_member' using errcode = '42501';
  end if;

  if p_items is null or jsonb_typeof(p_items) <> 'array' then
    raise exception 'invalid' using errcode = '22023',
      detail = 'p_items must be a JSON array';
  end if;

  if jsonb_array_length(p_items) > 200 then
    raise exception 'invalid' using errcode = '22023',
      detail = 'p_items may hold at most 200 items';
  end if;

  for v_item in select e.value from jsonb_array_elements(p_items) e loop
    v_code := null;
    v_written := null;
    v_raw_id := case when jsonb_typeof(v_item) = 'object'
                     then v_item -> 'record' ->> 'id' end;

    -- One sub-transaction per item: a rejection rolls back that item only.
    begin
      v_rec := v_item -> 'record';
      if jsonb_typeof(v_rec) is distinct from 'object' then
        raise exception 'invalid';
      end if;
      v_sum := v_item -> 'summary';
      if v_sum = 'null'::jsonb then
        v_sum := null;
      end if;
      if v_sum is not null and jsonb_typeof(v_sum) <> 'object' then
        raise exception 'invalid';
      end if;

      v_id := v_raw_id::uuid;  -- bad uuid: data_exception -> invalid
      if v_id is null then
        raise exception 'invalid';
      end if;

      if lower(v_rec ->> 'projectId') is distinct from p_project::text then
        raise exception 'wrong_project';
      end if;

      -- Timestamps must carry their offset (trailing Z or +-hh[:]mm);
      -- without one the session TimeZone would silently misread them (R9).
      -- createdAt is optional, but when present it must have one too.
      if (v_rec ->> 'updatedAt') !~ '(Z|[+-][0-9]{2}:?[0-9]{2})$'
         or (v_rec ? 'createdAt' and v_rec -> 'createdAt' <> 'null'::jsonb
             and (v_rec ->> 'createdAt') !~ '(Z|[+-][0-9]{2}:?[0-9]{2})$')
      then
        raise exception 'invalid';
      end if;

      v_tag := nullif(btrim(v_rec ->> 'tag'), '');
      v_updated := (v_rec ->> 'updatedAt')::timestamptz;
      if v_tag is null or v_updated is null then
        raise exception 'invalid';
      end if;

      -- Ownership: an existing id must be the caller's tree in this project.
      -- `for update` serialises concurrent pushes of the same id.
      v_old_project := null;
      v_old_collector := null;
      v_old_updated := null;
      select t.project_id, t.collector_id, t.updated_at
        into v_old_project, v_old_collector, v_old_updated
        from public.trees t
       where t.id = v_id
         for update;
      v_exists := found;
      if v_exists and (v_old_collector <> v_uid
                       or v_old_project <> p_project) then
        raise exception 'not_owner';
      end if;

      -- An older version than the stored one: accept (so the phone stops
      -- retrying) but write nothing (R10). An equal updatedAt is a retry
      -- and goes through as before.
      if v_exists and v_old_updated is not null
         and v_old_updated > v_updated then
        raise exception 'stale';
      end if;

      if exists (
        select 1
          from public.trees t
         where t.project_id = p_project
           and t.tag = v_tag
           and t.id <> v_id
      ) then
        raise exception 'duplicate_tag';
      end if;

      -- Location from record.gps {lat, lng, acc, src}.
      v_gps := v_rec -> 'gps';
      v_location := null;
      v_zone := null;
      if jsonb_typeof(v_gps) = 'object' then
        v_lat := (v_gps ->> 'lat')::double precision;
        v_lng := (v_gps ->> 'lng')::double precision;
        if v_lat is null or v_lng is null
           or v_lat not between -90 and 90
           or v_lng not between -180 and 180 then
          raise exception 'invalid';
        end if;
        v_location := extensions.st_setsrid(
          extensions.st_makepoint(v_lng, v_lat), 4326
        )::extensions.geography;

        -- Only this project's zones; first by creation.
        select z.id
          into v_zone
          from public.zones z
         where z.project_id = p_project
           and z.geom is not null
           and extensions.st_covers(z.geom, v_location)
         order by z.created_at, z.id
         limit 1;
      elsif v_gps is not null and v_gps <> 'null'::jsonb then
        raise exception 'invalid';
      end if;

      -- Optional top-level device {name, appVersion}.
      v_device := v_item -> 'device';
      v_dev_name := null;
      v_dev_ver := null;
      if jsonb_typeof(v_device) = 'object' then
        v_dev_name := nullif(btrim(v_device ->> 'name'), '');
        v_dev_ver := v_device ->> 'appVersion';
        if v_dev_name is null then
          raise exception 'invalid';
        end if;
      elsif v_device is not null and v_device <> 'null'::jsonb then
        raise exception 'invalid';
      end if;

      v_species := case when jsonb_typeof(v_rec -> 'species') = 'object'
                        then v_rec -> 'species' end;

      -- Review state before this push (latest row wins; none = new).
      v_state := null;
      if v_exists then
        select s.state into v_state
          from public.tree_review_state s
         where s.tree_id = v_id;
      end if;

      insert into public.trees as t (
        id, project_id, zone_id, collector_id, device, app_version, tag,
        captured_at, updated_at, synced_at, location, gps_accuracy_m,
        height_m, girth_cm, dbh_cm, canopy_ns_m, canopy_ew_m, health, risk,
        defects, lean_deg, lean_toward, species_scientific, species_local,
        species_confirmed, species_source, record, summary
      ) values (
        v_id, p_project, v_zone, v_uid, v_dev_name, v_dev_ver, v_tag,
        (v_rec ->> 'createdAt')::timestamptz,
        v_updated,
        now(),
        v_location,
        (v_gps ->> 'acc')::double precision,
        (v_sum ->> 'heightM')::double precision,
        (v_rec ->> 'girthCm')::double precision,
        (v_sum ->> 'dbhCm')::double precision,
        (v_sum ->> 'canopyNsM')::double precision,
        (v_sum ->> 'canopyEwM')::double precision,
        v_rec ->> 'health',
        v_sum ->> 'risk',
        coalesce(
          array(select jsonb_array_elements_text(
            case when v_rec -> 'defects' is null
                   or v_rec -> 'defects' = 'null'::jsonb
                 then '[]'::jsonb
                 else v_rec -> 'defects' end)),
          '{}'
        ),
        (v_rec ->> 'leanDeg')::double precision,
        v_rec ->> 'leanToward',
        v_species ->> 'sci',
        v_species ->> 'local',
        (v_species ->> 'confirmed')::boolean,
        v_species ->> 'src',
        -- record.collectorId always agrees with collector_id.
        jsonb_set(v_rec, '{collectorId}', to_jsonb(v_uid::text)),
        v_sum
      )
      on conflict (id) do update set
        zone_id            = excluded.zone_id,
        device             = coalesce(excluded.device, t.device),
        app_version        = coalesce(excluded.app_version, t.app_version),
        tag                = excluded.tag,
        captured_at        = excluded.captured_at,
        updated_at         = excluded.updated_at,
        synced_at          = excluded.synced_at,
        location           = excluded.location,
        gps_accuracy_m     = excluded.gps_accuracy_m,
        height_m           = excluded.height_m,
        girth_cm           = excluded.girth_cm,
        dbh_cm             = excluded.dbh_cm,
        canopy_ns_m        = excluded.canopy_ns_m,
        canopy_ew_m        = excluded.canopy_ew_m,
        health             = excluded.health,
        risk               = excluded.risk,
        defects            = excluded.defects,
        lean_deg           = excluded.lean_deg,
        lean_toward        = excluded.lean_toward,
        species_scientific = excluded.species_scientific,
        species_local      = excluded.species_local,
        species_confirmed  = excluded.species_confirmed,
        species_source     = excluded.species_source,
        record             = excluded.record,
        summary            = excluded.summary
      -- Belt and braces for a row inserted after the ownership check.
      where t.collector_id = v_uid and t.project_id = p_project
      returning t.id into v_written;

      if v_written is null then
        raise exception 'not_owner';
      end if;

      -- Photos: upsert by (tree_id, kind); the path must be this tree's own.
      if v_item -> 'photos' is not null
         and v_item -> 'photos' <> 'null'::jsonb then
        if jsonb_typeof(v_item -> 'photos') <> 'array' then
          raise exception 'invalid';
        end if;
        for v_photo in
          select e.value from jsonb_array_elements(v_item -> 'photos') e
        loop
          if jsonb_typeof(v_photo) is distinct from 'object'
             or v_photo ->> 'path' is distinct from
                format('projects/%s/trees/%s/%s.jpg',
                       p_project, v_id, v_photo ->> 'kind')
          then
            raise exception 'invalid';
          end if;
          insert into public.tree_photos as ph
            (tree_id, kind, storage_path, width, height)
          values (
            v_id,
            v_photo ->> 'kind',
            v_photo ->> 'path',
            (v_photo ->> 'width')::integer,
            (v_photo ->> 'height')::integer
          )
          on conflict (tree_id, kind) do update set
            storage_path = excluded.storage_path,
            width        = excluded.width,
            height       = excluded.height;
        end loop;
      end if;

      -- QC: replace with the phone's latest checks, so a re-push never
      -- duplicates them.
      delete from public.qc_results q where q.tree_id = v_id;
      if v_sum is not null and v_sum -> 'qc' is not null
         and v_sum -> 'qc' <> 'null'::jsonb then
        for v_qc in select e.value from jsonb_array_elements(v_sum -> 'qc') e
        loop
          if nullif(v_qc ->> 'check', '') is null
             or nullif(v_qc ->> 'severity', '') is null then
            raise exception 'invalid';
          end if;
          insert into public.qc_results (tree_id, check_name, severity, detail)
          values (v_id, v_qc ->> 'check', v_qc ->> 'severity',
                  v_qc ->> 'detail');
        end loop;
      end if;

      -- An edit after review goes back to the Admin. An identical retry
      -- (same updatedAt) adds nothing.
      if v_state in ('approved', 'sent_back')
         and (v_old_updated is null or v_updated > v_old_updated) then
        insert into public.reviews
          (tree_id, state, reviewer_id, tree_updated_at)
        values (v_id, 'resubmitted', null, v_updated);
      end if;

      if v_dev_name is not null then
        insert into public.devices as d
          (user_id, device_name, app_version, last_sync_at)
        values (v_uid, v_dev_name, v_dev_ver, now())
        on conflict (user_id, device_name) do update set
          app_version  = coalesce(excluded.app_version, d.app_version),
          last_sync_at = excluded.last_sync_at;
      end if;

    exception
      when raise_exception then
        -- Our own codes (plain `raise exception '<code>'`, SQLSTATE P0001).
        v_code := sqlerrm;
      when unique_violation then
        get stacked diagnostics v_constraint = constraint_name;
        v_code := case when v_constraint = 'trees_project_tag_key'
                       then 'duplicate_tag' else 'invalid' end;
      when data_exception or integrity_constraint_violation then
        -- Bad casts, out-of-range numbers, unknown photo kinds, ...
        v_code := 'invalid';
    end;

    -- 'stale' was rolled back with nothing written, and counts as accepted.
    if v_code is null or v_code = 'stale' then
      v_accepted := v_accepted || to_jsonb(v_id);
    else
      v_rejected := v_rejected || jsonb_build_object(
        'id', to_jsonb(v_raw_id),
        'code', v_code
      );
    end if;
  end loop;

  return jsonb_build_object('accepted', v_accepted, 'rejected', v_rejected);
end;
$$;

revoke execute on function public.sync_push(uuid, jsonb) from public, anon;
grant execute on function public.sync_push(uuid, jsonb)
  to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- my_reviews_since: for the phone's "To fix" list. The latest review state
-- of each of the caller's own trees whose latest review is newer than
-- p_since (all of them when p_since is null). Trees without a review are
-- 'new' and not listed.
-- ---------------------------------------------------------------------------

create function public.my_reviews_since(p_since timestamptz)
returns table (tree_id uuid, state text, note text, at timestamptz)
language sql
stable
security invoker
set search_path = ''
as $$
  select s.tree_id, s.state, s.note, s.at
    from public.tree_review_state s
    join public.trees t on t.id = s.tree_id
   where t.collector_id = (select auth.uid())
     and s.at is not null
     and (p_since is null or s.at > p_since)
   order by s.at, s.tree_id;
$$;

revoke execute on function public.my_reviews_since(timestamptz)
  from public, anon;
grant execute on function public.my_reviews_since(timestamptz)
  to authenticated, service_role;
