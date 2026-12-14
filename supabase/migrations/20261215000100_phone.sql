-- Mapskart Capture: server additions for phone sign-in (Plan 2).
--
--   * on_auth_password_change   clears profiles.must_change_password when a
--                               user's password changes
--   * my_tag_high_water(project) highest tag number the caller has used in
--                               a project, so a reinstalled or second phone
--                               continues numbering after the server's max

-- ---------------------------------------------------------------------------
-- Password change clears the "must change password" flag
-- ---------------------------------------------------------------------------
-- A collector's first password is set by an Admin, so the profile starts with
-- must_change_password = true. When the user sets their own password, GoTrue
-- updates auth.users.encrypted_password; this trigger then clears the flag.
-- security definer: the user has no write grant on profiles.

create function public.clear_must_change_password()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.profiles
     set must_change_password = false
   where id = new.id
     and must_change_password;
  return new;
end;
$$;

revoke execute on function public.clear_must_change_password()
  from public, anon, authenticated;

create trigger on_auth_password_change
  after update of encrypted_password on auth.users
  for each row
  when (old.encrypted_password is distinct from new.encrypted_password)
  execute function public.clear_must_change_password();

-- ---------------------------------------------------------------------------
-- my_tag_high_water
-- ---------------------------------------------------------------------------
-- Returns the highest NNNNN among the caller's own trees in p_project whose
-- tag is exactly {tag_prefix}{collector_code}-{digits}. Typed tags and other
-- collectors' tags are ignored. Returns 0 when there are none, or when the
-- caller is not a member of the project (no error, nothing leaks).
--
-- security invoker: row-level security already limits trees and memberships
-- to the caller. The prefix is compared with left()/substr(), never used as
-- a pattern. Only the digit part goes through a regex, and it is capped at
-- 9 digits so the integer cast cannot overflow.

create function public.my_tag_high_water(p_project uuid)
returns integer
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(max(
           case when d.digits ~ '^[0-9]{1,9}$' then d.digits::integer end
         ), 0)::integer
  from (
    select substr(t.tag, length(h.head) + 1) as digits
    from public.project_members m
    join public.projects p on p.id = m.project_id
    join public.trees t
      on t.project_id = m.project_id
     and t.collector_id = m.user_id
    cross join lateral (
      select p.tag_prefix || m.collector_code || '-' as head
    ) h
    where m.project_id = p_project
      and m.user_id = (select auth.uid())
      and left(t.tag, length(h.head)) = h.head
  ) d
$$;

revoke execute on function public.my_tag_high_water(uuid) from public, anon;
grant execute on function public.my_tag_high_water(uuid)
  to authenticated, service_role;
