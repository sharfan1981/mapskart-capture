-- Mapskart Capture: demo seed.
--
-- Run once with the service role, after the migrations: in the Supabase SQL
-- editor, or with `supabase db execute`. Safe to run again: every row has a
-- fixed id (or natural key) and `on conflict do nothing`.
--
-- No people are created here. Accounts are made through the app / the Edge
-- Function later. No trigger makes a profile on sign-up, so to make your
-- first Super Admin:
--   1. Supabase Dashboard > Authentication > Add user: enter your email
--      address and a password.
--   2. In the SQL editor, run (replace <their email> with that address):
--        insert into public.profiles
--          (id, display_name, email, is_super_admin, must_change_password)
--        select id, split_part(email, '@', 1), email, true, false
--          from auth.users
--         where email = '<their email>'
--        on conflict (id) do update set is_super_admin = true;
--      (Only id is required in profiles; staff_id is optional and unique,
--      so it is left empty.)
--   3. Sign in to the dashboard; you can now add Admins and Users to the
--      project below.

-- ---------------------------------------------------------------------------
-- Organisation and project
-- ---------------------------------------------------------------------------

insert into public.organisations (id, name)
values ('d0000000-0000-4000-8000-000000000001', 'Mapskart Demo')
on conflict do nothing;

insert into public.projects (id, organisation_id, name, client, tag_prefix)
values ('d0000000-0000-4000-8000-000000000002',
        'd0000000-0000-4000-8000-000000000001',
        'POC Nilai', 'Mapskart Demo', 'T-')
on conflict do nothing;

-- ---------------------------------------------------------------------------
-- Zones A-C: rectangles near 2.8234 N, 101.7985 E, each 0.002 x 0.002
-- degrees (about 222 m x 221 m, ~4.9 ha). WKT vertex order is lng lat.
--   A: west of 101.7985, B: east of it, C: north of both.
-- ---------------------------------------------------------------------------

insert into public.zones (id, project_id, name, colour, geom)
values
  ('d0000000-0000-4000-8000-0000000000a1',
   'd0000000-0000-4000-8000-000000000002', 'Zone A', '#2E7D32',
   extensions.st_geogfromtext('SRID=4326;POLYGON((101.7965 2.8224, '
     '101.7985 2.8224, 101.7985 2.8244, 101.7965 2.8244, 101.7965 2.8224))')),
  ('d0000000-0000-4000-8000-0000000000a2',
   'd0000000-0000-4000-8000-000000000002', 'Zone B', '#1565C0',
   extensions.st_geogfromtext('SRID=4326;POLYGON((101.7985 2.8224, '
     '101.8005 2.8224, 101.8005 2.8244, 101.7985 2.8244, 101.7985 2.8224))')),
  ('d0000000-0000-4000-8000-0000000000a3',
   'd0000000-0000-4000-8000-000000000002', 'Zone C', '#EF6C00',
   extensions.st_geogfromtext('SRID=4326;POLYGON((101.7975 2.8244, '
     '101.7995 2.8244, 101.7995 2.8264, 101.7975 2.8264, 101.7975 2.8244))'))
on conflict do nothing;

-- ---------------------------------------------------------------------------
-- Species list: the five on the Settings canvas. The first four are shown
-- on phones; Ketapang is kept on the list but hidden.
-- ---------------------------------------------------------------------------

insert into public.species_list
  (project_id, scientific_name, local_name, shown_on_phones)
values
  ('d0000000-0000-4000-8000-000000000002', 'Samanea saman',
   'Pukul lima', true),
  ('d0000000-0000-4000-8000-000000000002', 'Pterocarpus indicus',
   'Angsana', true),
  ('d0000000-0000-4000-8000-000000000002', 'Khaya senegalensis',
   'Khaya', true),
  ('d0000000-0000-4000-8000-000000000002', 'Mesua ferrea',
   'Penaga lilin', true),
  ('d0000000-0000-4000-8000-000000000002', 'Terminalia catappa',
   'Ketapang', false)
on conflict do nothing;
