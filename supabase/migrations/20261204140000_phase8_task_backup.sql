-- Owner-only task recovery in the original household and database.
-- The key never leaves the database. It authenticates files, not encrypts them.
create table public.task_backup_signing_key (
  singleton boolean primary key default true check (singleton),
  secret bytea not null check (octet_length(secret) = 32)
);
alter table public.task_backup_signing_key enable row level security;
revoke all on public.task_backup_signing_key from public, anon, authenticated, service_role;
insert into public.task_backup_signing_key(secret) values(extensions.gen_random_bytes(32));

alter table public.household_task_changes drop constraint household_task_changes_kind_check;
alter table public.household_task_changes add check
  (kind in ('create','complete','reopen','edit','repeat','restore'));

create function public.export_household_task_backup(p_household uuid)
returns jsonb language plpgsql security definer set search_path = '' set timezone = 'UTC' as $$
declare
  v_body jsonb;
  v_key bytea;
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'task backup owner required' using errcode = '42501';
  end if;
  select jsonb_build_object('format','talabat-household-tasks','version',1,
    'household_id',p_household,'created_at',statement_timestamp(),
    'tasks',coalesce(jsonb_agg(to_jsonb(t) order by t.id),'[]'::jsonb))
  into v_body from (select * from public.household_tasks where household_id=p_household
    order by id limit 501) t;
  if jsonb_array_length(v_body->'tasks') > 500 or octet_length(v_body::text) > 1000000 then
    raise exception 'task backup exceeds supported limit' using errcode = '22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  return v_body || jsonb_build_object('signature', encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex'));
end;
$$;

-- Null preview means inspect only. A non-null preview must match both the file
-- and current same-household record states under the ordinary task lock.
create function public.restore_household_task_backup(p_household uuid, p_backup jsonb, p_preview text default null)
returns jsonb language plpgsql security definer set search_path = '' set timezone = 'UTC' as $$
declare
  v_actor uuid := auth.uid();
  v_body jsonb := p_backup-'signature';
  v_key bytea;
  v_signature text;
  v_token text;
  v_missing int;
  v_same int;
  v_conflicts int;
  v_unavailable int;
  v_state jsonb;
  v_row public.household_tasks;
  v_imported int := 0;
begin
  if v_actor is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'task backup owner required' using errcode = '42501';
  end if;
  if jsonb_typeof(p_backup) is distinct from 'object' or octet_length(p_backup::text) > 1000100
    or p_backup->>'format' is distinct from 'talabat-household-tasks'
    or p_backup->'version' is distinct from '1'::jsonb
    or p_backup->>'household_id' is distinct from p_household::text
    or jsonb_typeof(p_backup->'tasks') is distinct from 'array'
    or coalesce(p_backup->>'signature','') !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid or wrong-household task backup' using errcode = '22023';
  end if;
  if jsonb_array_length(v_body->'tasks') > 500 then
    raise exception 'task backup exceeds supported limit' using errcode = '22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  v_signature := encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex');
  if v_signature is distinct from p_backup->>'signature' then
    raise exception 'task backup integrity check failed' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('household-tasks:' || p_household::text, 0));
  perform 1 from public.household_members where household_id=p_household and user_id=v_actor and role='owner' for share;
  if not found then raise exception 'task backup owner required' using errcode = '42501'; end if;

  perform 1 from public.household_members where household_id=p_household order by user_id for share;
  -- Only authenticated export rows are parsed. Account and recurrence links
  -- are rechecked in today's destination, and existing rows are never edited.
  with rows as (
    select a.* from jsonb_populate_recordset(null::public.household_tasks,v_body->'tasks') a
  ), classified as (
    select a.id, t.id is null missing, to_jsonb(t) = to_jsonb(a) identical,
      t.id is null and (
        exists (select 1 from unnest(a.assignees) u where not exists (
          select 1 from public.household_members m where m.household_id=p_household and m.user_id=u))
        or exists (select 1 from unnest(array[a.created_by,a.completed_by]) u where u is not null and not exists (
          select 1 from auth.users m where m.id=u))
        or (a.previous_occurrence is not null and not exists (
          select 1 from rows b where b.id=a.previous_occurrence) and not exists (
          select 1 from public.household_tasks b where b.household_id=p_household and b.id=a.previous_occurrence))
        or (a.previous_occurrence is not null and exists (
          select 1 from public.household_tasks b where b.household_id=p_household and b.previous_occurrence=a.previous_occurrence and b.id<>a.id))
      ) unavailable,
      to_jsonb(t) existing_row
    from rows a left join public.household_tasks t on t.household_id=p_household and t.id=a.id
  ) select count(*) filter(where missing),count(*) filter(where identical),
    count(*) filter(where not missing and not identical),count(*) filter(where unavailable),
    coalesce(jsonb_agg(jsonb_build_array(id,existing_row,unavailable) order by id),'[]'::jsonb)
  into v_missing,v_same,v_conflicts,v_unavailable,v_state from classified;

  v_token := encode(extensions.hmac(convert_to(jsonb_build_array(v_actor,p_household,v_signature,v_state)::text,'UTF8'),v_key,'sha256'),'hex');
  if p_preview is not null then
    if p_preview is distinct from v_token then
      raise exception 'task restore preview changed' using errcode = '40001';
    end if;
    if v_conflicts > 0 or v_unavailable > 0 then
      raise exception 'task restore has conflicts or missing references' using errcode = '22023';
    end if;
    for v_row in
      insert into public.household_tasks
        select a.* from jsonb_populate_recordset(null::public.household_tasks,v_body->'tasks') a
        where not exists(select 1 from public.household_tasks t where t.household_id=p_household and t.id=a.id)
        returning *
    loop
      insert into public.household_task_changes(household_id,task_id,actor_id,kind,payload)
        values(p_household,v_row.id,v_actor,'restore',to_jsonb(v_row));
      v_imported := v_imported + 1;
    end loop;
  end if;
  return jsonb_build_object('missing',v_missing,'unchanged',v_same,'conflicts',v_conflicts,
    'unavailable',v_unavailable,'restored',v_imported,'preview',v_token);
end;
$$;
revoke all on function public.export_household_task_backup(uuid),
  public.restore_household_task_backup(uuid,jsonb,text) from public, anon;
grant execute on function public.export_household_task_backup(uuid),
  public.restore_household_task_backup(uuid,jsonb,text) to authenticated;
