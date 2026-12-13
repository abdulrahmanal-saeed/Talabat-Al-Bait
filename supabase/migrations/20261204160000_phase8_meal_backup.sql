-- Same-household confirmed meal plans and cooked state, no preference data.
create function public.export_household_meal_backup(p_household uuid)
returns jsonb language plpgsql security definer set search_path = '' set timezone = 'UTC' as $$
declare
  v_body jsonb;
  v_key bytea;
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'meal backup owner required' using errcode = '42501';
  end if;
  select jsonb_build_object('format','talabat-household-meals','version',1,
    'household_id',p_household,'created_at',statement_timestamp(),
    'meals',coalesce(jsonb_agg(to_jsonb(t) order by t.id),'[]'::jsonb))
  into v_body from (select * from public.food_meals where household_id=p_household
    order by id limit 501) t;
  if jsonb_array_length(v_body->'meals') > 500 or octet_length(v_body::text) > 1000000 then
    raise exception 'meal backup exceeds supported limit' using errcode = '22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  return v_body || jsonb_build_object('signature', encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex'));
end;
$$;

-- Null preview means inspect only. A non-null preview must match both the file
-- and current same-household record states under the ordinary food lock.
create function public.restore_household_meal_backup(p_household uuid, p_backup jsonb, p_preview text default null)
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
  v_row public.food_meals;
  v_imported int := 0;
begin
  if v_actor is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'meal backup owner required' using errcode = '42501';
  end if;
  if jsonb_typeof(p_backup) is distinct from 'object' or octet_length(p_backup::text) > 1000100
    or p_backup->>'format' is distinct from 'talabat-household-meals'
    or p_backup->'version' is distinct from '1'::jsonb
    or p_backup->>'household_id' is distinct from p_household::text
    or jsonb_typeof(p_backup->'meals') is distinct from 'array'
    or coalesce(p_backup->>'signature','') !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid or wrong-household meal backup' using errcode = '22023';
  end if;
  if jsonb_array_length(v_body->'meals') > 500 then
    raise exception 'meal backup exceeds supported limit' using errcode = '22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  v_signature := encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex');
  if v_signature is distinct from p_backup->>'signature' then
    raise exception 'meal backup integrity check failed' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('food:' || p_household::text, 0));
  perform 1 from public.household_members where household_id=p_household and user_id=v_actor and role='owner' for share;
  if not found then raise exception 'meal backup owner required' using errcode = '42501'; end if;

  perform 1 from public.household_members where household_id=p_household order by user_id for share;
  -- A distinct ID already occupying the same scheduling slot is a conflict.
  with rows as (
    select a.* from jsonb_populate_recordset(null::public.food_meals,v_body->'meals') a
  ), classified as (
    select a.id,
      t.id is null and slot_match.id is null missing,
      (case when t.household_id=p_household then to_jsonb(t) end) = to_jsonb(a) identical,
      t.id is null and slot_match.id is null and (
        not exists(select 1 from public.food_entries e where e.household_id=p_household and e.id=a.entry_id)
        or (a.cooked_by is not null and not exists(select 1 from auth.users u where u.id=a.cooked_by))
      ) unavailable,
      case when t.household_id=p_household then to_jsonb(t)
        when t.id is not null then jsonb_build_object('occupied',true) end existing_row,
      slot_match.id slot_match_id
    from rows a left join public.food_meals t on t.id=a.id
    left join public.food_meals slot_match on slot_match.household_id=p_household
      and slot_match.entry_id=a.entry_id and slot_match.meal_day=a.meal_day and slot_match.slot=a.slot
      and slot_match.id <> a.id
  ) select count(*) filter(where missing),count(*) filter(where identical),
    count(*) filter(where not missing and identical is not true),count(*) filter(where unavailable),
    coalesce(jsonb_agg(jsonb_build_array(id,existing_row,slot_match_id,unavailable) order by id),'[]'::jsonb)
  into v_missing,v_same,v_conflicts,v_unavailable,v_state from classified;

  v_token := encode(extensions.hmac(convert_to(jsonb_build_array(v_actor,p_household,'meals',v_signature,v_state)::text,'UTF8'),v_key,'sha256'),'hex');
  if p_preview is not null then
    if p_preview is distinct from v_token then
      raise exception 'meal restore preview changed' using errcode = '40001';
    end if;
    if v_conflicts > 0 or v_unavailable > 0 then
      raise exception 'meal restore has conflicts or missing references' using errcode = '22023';
    end if;
    for v_row in
      insert into public.food_meals
        (id, household_id, entry_id, meal_day, slot, cooked_at, cooked_by)
        select a.id,p_household,a.entry_id,a.meal_day,a.slot,a.cooked_at,a.cooked_by
        from jsonb_populate_recordset(null::public.food_meals,v_body->'meals') a
        where not exists(select 1 from public.food_meals t where t.household_id=p_household and t.id=a.id)
        returning *
    loop
      insert into public.food_changes(household_id,entity,record_id,payload)
        values(p_household,'meal',v_row.id::text,to_jsonb(v_row));
      v_imported := v_imported + 1;
    end loop;
  end if;
  return jsonb_build_object('missing',v_missing,'unchanged',v_same,'conflicts',v_conflicts,
    'unavailable',v_unavailable,'restored',v_imported,'preview',v_token);
end;
$$;
revoke all on function public.export_household_meal_backup(uuid),
  public.restore_household_meal_backup(uuid,jsonb,text) from public, anon;
grant execute on function public.export_household_meal_backup(uuid),
  public.restore_household_meal_backup(uuid,jsonb,text) to authenticated;
