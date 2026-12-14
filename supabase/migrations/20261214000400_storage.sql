-- Mapskart Capture: photo storage.
--
-- Photos live in the private bucket `tree-photos` at
--   projects/{project_id}/trees/{tree_id}/{kind}.jpg
-- (the path sync_push checks). The phone uploads photos BEFORE it pushes the
-- record, so a write may name a tree id that is not in `trees` yet.
--
-- Rules, mirroring trees_select:
--   * read:   Super Admin; Admin of the project; the tree's collector while
--             still a member. Before the record is pushed, the uploader
--             (object owner, still able to write there) may read it back.
--   * insert: a member of the project, under a tree id that is not in
--             `trees` yet, or that is theirs and in that project.
--   * update: as insert, and only the object's owner (re-upload / upsert).
--   * delete: Super Admin only.
-- anon gets no policy, so it reaches nothing in the bucket.
--
-- The path logic lives in the security definer helpers below, so the
-- policies stay one-liners. A malformed path is denied (false), never an
-- error.

insert into storage.buckets
  (id, name, public, file_size_limit, allowed_mime_types)
values
  ('tree-photos', 'tree-photos', false, 10485760, array['image/jpeg'])
on conflict (id) do nothing;

-- ---------------------------------------------------------------------------
-- species_list: the spec's "shown on phones" flag, missing from the schema
-- migration and needed by the demo seed. Hidden species stay on the
-- dashboard list but are not offered on phones.
-- ---------------------------------------------------------------------------

alter table public.species_list
  add column shown_on_phones boolean not null default true;

-- ---------------------------------------------------------------------------
-- Path helpers
-- ---------------------------------------------------------------------------

-- s as a uuid, or null when s is not a canonical lower-case uuid (the form
-- sync_push writes into paths). Never raises.
create function public.safe_uuid(s text)
returns uuid
language sql
immutable
set search_path = ''
as $$
  select case
    when s ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      then s::uuid
  end;
$$;

-- The (project_id, tree_id) of a well-formed photo path, or two nulls.
-- Shape: projects/{uuid}/trees/{uuid}/{kind}.jpg, kind as in tree_photos.
-- Never raises: any parse failure is a malformed path.
create function public.tree_photo_ids(
  object_name text,
  out project_id uuid,
  out tree_id uuid
)
language plpgsql
stable
set search_path = ''
as $$
declare
  v_folders text[];
  v_file    text;
  v_project uuid;
  v_tree    uuid;
begin
  if object_name is null then
    return;
  end if;

  begin
    v_folders := storage.foldername(object_name);
    v_file := storage.filename(object_name);
  exception when others then
    return;
  end;

  if coalesce(array_length(v_folders, 1), 0) <> 4
     or v_folders[1] is distinct from 'projects'
     or v_folders[3] is distinct from 'trees'
     or v_file is null
     or v_file not in ('fullTree.jpg', 'trunk.jpg', 'canopy.jpg', 'tag.jpg',
                       'leaf.jpg', 'bark.jpg') then
    return;
  end if;

  v_project := public.safe_uuid(v_folders[2]);
  v_tree := public.safe_uuid(v_folders[4]);
  if v_project is null or v_tree is null then
    return;
  end if;

  project_id := v_project;
  tree_id := v_tree;
end;
$$;

-- True when the caller may read the photo at object_name: Super Admin, Admin
-- of the project, or the tree's collector while still a member. The tree,
-- when it exists, must be in the project the path names.
create function public.can_read_tree_photo(object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select
      not exists (
        select 1 from public.trees t
         where t.id = i.tree_id and t.project_id <> i.project_id
      )
      and (
        public.is_super_admin()
        or public.project_role(i.project_id) = 'admin'
        or (
          public.project_role(i.project_id) is not null
          and exists (
            select 1 from public.trees t
             where t.id = i.tree_id
               and t.project_id = i.project_id
               and t.collector_id = (select auth.uid())
          )
        )
      )
      from public.tree_photo_ids(object_name) i
     where i.project_id is not null
  ), false);
$$;

-- True when the caller may upload the photo at object_name: a member of the
-- project, and the tree id is either not in `trees` yet or is the caller's
-- own tree in that project.
create function public.can_write_tree_photo(object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select
      public.project_role(i.project_id) is not null
      and not exists (
        select 1 from public.trees t
         where t.id = i.tree_id
           and (t.project_id <> i.project_id
                or t.collector_id <> (select auth.uid()))
      )
      from public.tree_photo_ids(object_name) i
     where i.project_id is not null
  ), false);
$$;

revoke execute on function public.safe_uuid(text) from public, anon;
revoke execute on function public.tree_photo_ids(text) from public, anon;
revoke execute on function public.can_read_tree_photo(text)
  from public, anon;
revoke execute on function public.can_write_tree_photo(text)
  from public, anon;
grant execute on function public.safe_uuid(text)
  to authenticated, service_role;
grant execute on function public.tree_photo_ids(text)
  to authenticated, service_role;
grant execute on function public.can_read_tree_photo(text)
  to authenticated, service_role;
grant execute on function public.can_write_tree_photo(text)
  to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- storage.objects policies, for the tree-photos bucket only.
-- ---------------------------------------------------------------------------

create policy tree_photos_read on storage.objects
  for select to authenticated
  using (
    bucket_id = 'tree-photos'
    and (
      public.can_read_tree_photo(name)
      -- The uploader, before the record is pushed (needed for upsert).
      or (owner_id = (select auth.uid())::text
          and public.can_write_tree_photo(name))
    )
  );

create policy tree_photos_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'tree-photos' and public.can_write_tree_photo(name)
  );

create policy tree_photos_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'tree-photos'
    and owner_id = (select auth.uid())::text
    and public.can_write_tree_photo(name)
  )
  with check (
    bucket_id = 'tree-photos' and public.can_write_tree_photo(name)
  );

create policy tree_photos_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'tree-photos' and (select public.is_super_admin()));
