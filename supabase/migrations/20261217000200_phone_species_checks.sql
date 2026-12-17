-- Mapskart Capture: the phone's Pl@ntNet check becomes a species check.
--
--   * species_checks_phone_once  unique (tree_id, at) for source 'phone'
--   * trees_record_phone_check   copies record.plantNetCheck into
--                                species_checks
--
-- The phone keeps its last Pl@ntNet check on the tree record as
-- `plantNetCheck: {organs: [...], matches: [{sci, local, score}], at}`, and
-- sync_push stores the whole record in trees.record. This trigger copies
-- that check into species_checks (source 'phone', by = the tree's
-- collector), so the dashboard shows it beside its own checks without
-- sync_push changing.
--
-- One row per check: a check is identified by its tree and its `at`. A
-- re-push of the same record (a retry, or an edit that kept the check) adds
-- nothing; a new identification on the phone has a new `at` and adds a row.
--
-- A plantNetCheck that is present but malformed raises 'invalid'. Inside
-- sync_push that rejects the item (code 'invalid') and nothing of it is
-- written. A bad `at` value fails its cast (data_exception), which sync_push
-- also reports as 'invalid'.

create unique index species_checks_phone_once
  on public.species_checks (tree_id, at)
  where source = 'phone';

-- security definer: clients have no write grant on species_checks.
create function public.trees_record_phone_check()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_check jsonb := new.record -> 'plantNetCheck';
begin
  if v_check is null or v_check = 'null'::jsonb then
    return null;
  end if;

  -- Like sync_push's timestamps, `at` must carry its offset (trailing Z or
  -- +-hh[:]mm), so the session TimeZone cannot misread it.
  if jsonb_typeof(v_check) <> 'object'
     or jsonb_typeof(v_check -> 'organs') is distinct from 'array'
     or jsonb_typeof(v_check -> 'matches') is distinct from 'array'
     or jsonb_typeof(v_check -> 'at') is distinct from 'string'
     or (v_check ->> 'at') !~ '(Z|[+-][0-9]{2}:?[0-9]{2})$'
  then
    raise exception 'invalid';
  end if;

  insert into public.species_checks (tree_id, source, organs, matches, at, by)
  values (
    new.id,
    'phone',
    array(select jsonb_array_elements_text(v_check -> 'organs')),
    v_check -> 'matches',
    (v_check ->> 'at')::timestamptz,
    new.collector_id
  )
  on conflict (tree_id, at) where source = 'phone' do nothing;

  return null;
end;
$$;

revoke execute on function public.trees_record_phone_check()
  from public, anon, authenticated;

create trigger trees_record_phone_check
  after insert or update of record on public.trees
  for each row execute function public.trees_record_phone_check();
