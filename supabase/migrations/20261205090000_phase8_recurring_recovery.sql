-- Recovered shopping rules must never recreate an overdue occurrence.
alter table public.shopping_recovery_marks drop constraint shopping_recovery_marks_kind_check;
alter table public.shopping_recovery_marks add check(kind in ('product','list','item','trip','rule','run'));

create table public.shopping_recurring_recovery (
  household_id uuid not null,
  rule_id uuid not null,
  original_next_at timestamptz,
  primary key(household_id,rule_id),
  foreign key(household_id,rule_id) references public.recurring_rules(household_id,id) on delete cascade
);
alter table public.shopping_recurring_recovery enable row level security;
revoke all on public.shopping_recurring_recovery from public,anon,authenticated,service_role;

create function public.recurring_recovery_projection(p_kind text,p_data jsonb)
returns jsonb language sql immutable set search_path='' as $$
  select case when p_kind='rule' then p_data||jsonb_build_object('quantity',p_data->>'quantity',
    'estimated_cost',p_data->>'estimated_cost') else p_data end
$$;
revoke all on function public.recurring_recovery_projection(text,jsonb) from public,anon,authenticated,service_role;

create function public.record_recurring_recovery_mark()
returns trigger language plpgsql security definer set search_path='' set timezone='UTC' as $$
declare v_kind text := tg_argv[0];
begin
  if tg_op='DELETE' then
    if exists(select 1 from public.households where id=old.household_id) then
      insert into public.shopping_recovery_marks(household_id,kind,id,digest) values(old.household_id,v_kind,old.id,null)
        on conflict(household_id,kind,id) do update set digest=null;
    end if;
    return old;
  end if;
  insert into public.shopping_recovery_marks(household_id,kind,id,digest) values(new.household_id,v_kind,new.id,
    extensions.digest(convert_to(public.recurring_recovery_projection(v_kind,to_jsonb(new))::text,'UTF8'),'sha256'))
    on conflict(household_id,kind,id) do update set digest=excluded.digest;
  return new;
end;
$$;
revoke all on function public.record_recurring_recovery_mark() from public,anon,authenticated,service_role;
create trigger recurring_rules_recovery_mark after insert or update or delete on public.recurring_rules
  for each row execute function public.record_recurring_recovery_mark('rule');
create trigger recurring_runs_recovery_mark after insert or update or delete on public.recurring_runs
  for each row execute function public.record_recurring_recovery_mark('run');

create function public.backfill_recurring_recovery_marks()
returns void language sql set search_path='' set timezone='UTC' as $$
  insert into public.shopping_recovery_marks(household_id,kind,id,digest)
  select r.household_id,'rule',r.id,extensions.digest(convert_to(public.recurring_recovery_projection('rule',to_jsonb(r))::text,'UTF8'),'sha256')
  from public.recurring_rules r
  union all select h.household_id,'run',h.id,extensions.digest(convert_to(to_jsonb(h)::text,'UTF8'),'sha256') from public.recurring_runs h
  on conflict(household_id,kind,id) do nothing
$$;
select public.backfill_recurring_recovery_marks();
drop function public.backfill_recurring_recovery_marks();

-- Normal clients and older offline updates cannot remove a recovery pause.
-- Only the explicit owner resume RPC can delete the private guard first.
create function public.guard_recovered_recurring_schedule()
returns trigger language plpgsql security definer set search_path='' as $$
begin
  if exists(select 1 from public.shopping_recurring_recovery r where r.household_id=old.household_id and r.rule_id=old.id) then
    if new.paused is not true or new.next_run_at is not null then
      raise exception 'recovered schedule needs explicit restart' using errcode='22023';
    end if;
  end if;
  return new;
end;
$$;
revoke all on function public.guard_recovered_recurring_schedule() from public,anon,authenticated,service_role;
create trigger recurring_rules_recovery_guard before update on public.recurring_rules
  for each row execute function public.guard_recovered_recurring_schedule();

-- Start again only at a future time explicitly supplied by the owner.
-- Weekday/date filters use the household timezone and retain archived runs.
create function public.resume_recovered_recurring_schedule(p_household uuid,p_rule uuid,p_next timestamptz,p_timezone text,p_revision text)
returns void language plpgsql security definer set search_path='' set timezone='UTC' as $$
declare v_rule public.recurring_rules; v_tz text; v_local date;
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'recurring backup owner required' using errcode='42501';
  end if;
  select * into v_rule from public.recurring_rules where household_id=p_household and id=p_rule for update;
  if not found or not v_rule.active or p_next is null or not isfinite(p_next) or p_next<=clock_timestamp() then
    raise exception 'future recovered schedule required' using errcode='22023';
  end if;
  perform 1 from public.household_members where household_id=p_household and user_id=auth.uid() and role='owner' for share;
  if not found then raise exception 'recurring backup owner required' using errcode='42501'; end if;
  select timezone into v_tz from public.households where id=p_household;
  if v_tz is distinct from p_timezone then raise exception 'household timezone changed' using errcode='40001'; end if;
  if p_revision is distinct from encode(extensions.digest(convert_to(public.recurring_recovery_projection('rule',to_jsonb(v_rule))::text,'UTF8'),'sha256'),'hex') then
    raise exception 'recovered schedule changed' using errcode='40001';
  end if;
  v_local := (p_next at time zone v_tz)::date;
  if (v_rule.frequency='weekdays' and not (extract(isodow from v_local)::int%7=any(v_rule.weekdays)))
    or (v_rule.frequency='specific_dates' and not (v_local=any(v_rule.specific_dates)))
    or (v_rule.frequency='monthly' and extract(day from v_local)::int<>least(coalesce(v_rule.month_day,extract(day from v_local)::int),
      extract(day from (date_trunc('month',v_local::timestamp)+interval '1 month - 1 day'))::int))
    or exists(select 1 from public.recurring_runs r where r.household_id=p_household and r.rule_id=p_rule and r.scheduled_for=p_next) then
    raise exception 'date does not match recovered schedule' using errcode='22023';
  end if;
  delete from public.shopping_recurring_recovery where household_id=p_household and rule_id=p_rule;
  if not found then raise exception 'no recovered schedule to restart' using errcode='22023'; end if;
  update public.recurring_rules set next_run_at=p_next,paused=false,updated_at=now() where household_id=p_household and id=p_rule;
end;
$$;
revoke all on function public.resume_recovered_recurring_schedule(uuid,uuid,timestamptz,text,text) from public,anon;
grant execute on function public.resume_recovered_recurring_schedule(uuid,uuid,timestamptz,text,text) to authenticated;

create function public.list_recovered_recurring_schedules(p_household uuid)
returns table(id uuid,name text,timezone text,revision text)
language plpgsql stable security definer set search_path='' set timezone='UTC' as $$
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'recurring backup owner required' using errcode='42501';
  end if;
  return query select r.id,r.name,h.timezone,
    encode(extensions.digest(convert_to(public.recurring_recovery_projection('rule',to_jsonb(r))::text,'UTF8'),'sha256'),'hex')
    from public.recurring_rules r
    join public.shopping_recurring_recovery q on q.household_id=r.household_id and q.rule_id=r.id
    join public.households h on h.id=r.household_id
    where r.household_id=p_household and r.active order by r.name,r.id limit 500;
end;
$$;
revoke all on function public.list_recovered_recurring_schedules(uuid) from public,anon;
grant execute on function public.list_recovered_recurring_schedules(uuid) to authenticated;

create function public.recurring_backup_rows(p_household uuid)
returns table(id uuid,data jsonb) language sql stable set search_path='' set timezone='UTC' as $$
  select r.id,jsonb_build_object('rule',public.recurring_recovery_projection('rule',to_jsonb(r)),
    'restart_required', exists(select 1 from public.shopping_recurring_recovery q where q.household_id=r.household_id and q.rule_id=r.id),
    'runs',coalesce((select jsonb_agg(to_jsonb(h) order by h.scheduled_for,h.id)
      from public.recurring_runs h where h.household_id=r.household_id and h.rule_id=r.id),'[]'::jsonb))
  from public.recurring_rules r where r.household_id=p_household
$$;
revoke all on function public.recurring_backup_rows(uuid) from public,anon,authenticated,service_role;

create function public.export_household_recurring_backup(p_household uuid)
returns jsonb language plpgsql stable security definer set search_path='' set timezone='UTC' as $$
declare v_body jsonb; v_key bytea;
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'recurring backup owner required' using errcode='42501';
  end if;
  if (select count(*) from public.recurring_rules where household_id=p_household)
    +(select count(*) from public.recurring_runs where household_id=p_household)>500 then
    raise exception 'recurring backup exceeds supported limit' using errcode='22023';
  end if;
  select jsonb_build_object('format','talabat-household-recurring','version',1,'household_id',p_household,
    'created_at',statement_timestamp(),'rules',coalesce(jsonb_agg(data order by id),'[]'::jsonb))
    into v_body from public.recurring_backup_rows(p_household);
  if octet_length(v_body::text)>1000000 then raise exception 'recurring backup exceeds supported limit' using errcode='22023'; end if;
  select secret into strict v_key from public.task_backup_signing_key;
  return v_body||jsonb_build_object('signature',encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex'));
end;
$$;
revoke all on function public.export_household_recurring_backup(uuid) from public,anon;
grant execute on function public.export_household_recurring_backup(uuid) to authenticated;

create function public.restore_household_recurring_backup(p_household uuid,p_backup jsonb,p_preview text default null)
returns jsonb language plpgsql security definer set search_path='' set timezone='UTC' set jit=off as $$
declare
  v_actor uuid := auth.uid(); v_body jsonb := p_backup-'signature'; v_key bytea; v_signature text; v_token text;
  v_missing int; v_same int; v_conflicts int; v_unavailable int; v_state jsonb;
  v_archive jsonb; v_rule public.recurring_rules; v_imported int := 0;
begin
  if v_actor is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'recurring backup owner required' using errcode='42501';
  end if;
  if jsonb_typeof(p_backup) is distinct from 'object' or octet_length(p_backup::text)>1000100
    or p_backup->>'format' is distinct from 'talabat-household-recurring' or p_backup->'version' is distinct from '1'::jsonb
    or p_backup->>'household_id' is distinct from p_household::text or jsonb_typeof(p_backup->'rules') is distinct from 'array'
    or coalesce(p_backup->>'signature','') !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid or wrong-household recurring backup' using errcode='22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  v_signature := encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex');
  if v_signature is distinct from p_backup->>'signature' then
    raise exception 'recurring backup integrity check failed' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('shopping-recovery:'||p_household::text,0));
  perform 1 from public.recurring_rules r where r.household_id=p_household and exists(
    select 1 from jsonb_array_elements(v_body->'rules') a where r.id=(a#>>'{rule,id}')::uuid) order by r.id for share;
  perform 1 from public.household_members where household_id=p_household and user_id=v_actor and role='owner' for share;
  if not found then raise exception 'recurring backup owner required' using errcode='42501'; end if;
  perform 1 from public.shopping_recovery_marks m where m.household_id=p_household and exists(
    select 1 from jsonb_array_elements(v_body->'rules') a where (m.kind='rule' and m.id=(a#>>'{rule,id}')::uuid)
      or (m.kind='run' and exists(select 1 from jsonb_array_elements(a->'runs') h where m.id=(h->>'id')::uuid)))
    order by m.kind,m.id for update;

  with source as (
    select a.data,(a.data#>>'{rule,id}')::uuid id,(a.data#>>'{rule,product_id}')::uuid product_id,
      (a.data#>>'{rule,created_by}')::uuid created_by
    from jsonb_array_elements(v_body->'rules') a(data)
  ), classified as (
    select a.id,t.id is null missing,l.data=a.data identical,l.data current_row,t.id is not null occupied,
      t.id is null and (
        m.digest is distinct from extensions.digest(convert_to((a.data->'rule')::text,'UTF8'),'sha256')
        or (a.product_id is not null and not exists(select 1 from public.products p where p.household_id=p_household and p.id=a.product_id))
        or not exists(select 1 from auth.users u where u.id=a.created_by)
        or exists(select 1 from jsonb_array_elements(a.data->'runs') h(data)
          left join public.shopping_recovery_marks hm on hm.household_id=p_household and hm.kind='run' and hm.id=(h.data->>'id')::uuid
          where hm.digest is distinct from extensions.digest(convert_to(h.data::text,'UTF8'),'sha256')
            or exists(select 1 from public.recurring_runs existing where existing.id=(h.data->>'id')::uuid)
            or (h.data->>'item_id' is not null and not exists(select 1 from public.shopping_items i
              where i.household_id=p_household and i.id=(h.data->>'item_id')::uuid and (i.recurring_rule_id is null or i.recurring_rule_id=a.id))))
      ) unavailable
    from source a left join public.recurring_rules t on t.id=a.id
      left join public.recurring_backup_rows(p_household) l on l.id=a.id
      left join public.shopping_recovery_marks m on m.household_id=p_household and m.kind='rule' and m.id=a.id
  ) select count(*) filter(where missing),count(*) filter(where identical),count(*) filter(where occupied and identical is not true),
    count(*) filter(where unavailable),coalesce(jsonb_agg(jsonb_build_array(id,current_row,occupied,unavailable) order by id),'[]'::jsonb)
    into v_missing,v_same,v_conflicts,v_unavailable,v_state from classified;
  v_token := encode(extensions.hmac(convert_to(jsonb_build_array(v_actor,p_household,'recurring',v_signature,v_state)::text,'UTF8'),v_key,'sha256'),'hex');
  if p_preview is not null then
    if p_preview is distinct from v_token then raise exception 'recurring restore preview changed' using errcode='40001'; end if;
    if v_conflicts>0 or v_unavailable>0 then raise exception 'recurring restore has conflicts or missing references' using errcode='22023'; end if;
    for v_archive in select a.data from jsonb_array_elements(v_body->'rules') a(data)
    loop
      v_rule:=jsonb_populate_record(null::public.recurring_rules,v_archive->'rule');
      if exists(select 1 from public.recurring_rules l where l.household_id=p_household and l.id=v_rule.id) then continue; end if;
      insert into public.recurring_rules(household_id,id,product_id,name,category,quantity,unit,brand,store,estimated_cost,
        frequency,interval_days,weekdays,specific_dates,month_day,next_run_at,auto_add,paused,active,created_by,created_at,updated_at)
        values(p_household,v_rule.id,v_rule.product_id,v_rule.name,v_rule.category,v_rule.quantity,v_rule.unit,v_rule.brand,
          v_rule.store,v_rule.estimated_cost,v_rule.frequency,v_rule.interval_days,v_rule.weekdays,v_rule.specific_dates,
          v_rule.month_day,null,v_rule.auto_add,true,v_rule.active,v_rule.created_by,v_rule.created_at,v_rule.updated_at);
      insert into public.shopping_recurring_recovery(household_id,rule_id,original_next_at)
        values(p_household,v_rule.id,v_rule.next_run_at);
      insert into public.recurring_runs(household_id,id,rule_id,item_id,scheduled_for,status,processed_at)
        select p_household,h.id,v_rule.id,h.item_id,h.scheduled_for,h.status,h.processed_at
        from jsonb_populate_recordset(null::public.recurring_runs,v_archive->'runs') h;
      v_imported:=v_imported+1;
    end loop;
  end if;
  return jsonb_build_object('missing',v_missing,'unchanged',v_same,'conflicts',v_conflicts,
    'unavailable',v_unavailable,'restored',v_imported,'preview',v_token);
end;
$$;
revoke all on function public.restore_household_recurring_backup(uuid,jsonb,text) from public,anon;
grant execute on function public.restore_household_recurring_backup(uuid,jsonb,text) to authenticated;
