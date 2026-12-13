-- Restore finance projections without replaying any historical alerts.
alter table public.finance_changes add column origin text not null default 'normal'
  check (origin in ('normal','restore'));
create index finance_changes_budget_identity on public.finance_changes(household_id,record_id,id desc)
  where entity='budget' and origin='normal';

create or replace function public.queue_finance_budget_alerts()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  v_month date;
  v_current_month date;
  v_currency text;
  v_day date;
  v_category text;
  v_budget record;
  v_level text;
  v_key text;
  v_member uuid;
  v_type constant text := 'budget_threshold';
begin
  if new.origin = 'restore' then return new; end if;
  if new.entity = 'receipt' then return new; end if;
  if new.entity = 'budget' then
    v_day := (new.payload->>'month_start')::date;
    v_currency := new.payload->>'currency';
  elsif new.entity = 'adjustment' then
    -- Refunds and downward corrections cannot newly cross a threshold.
    if (new.payload->>'delta_minor')::numeric <= 0 then return new; end if;
    select purchased_on, currency, category into v_day, v_currency, v_category
      from public.expenses where household_id=new.household_id
        and id=(new.payload->>'expense_id')::uuid;
  elsif new.entity = 'expense' then
    -- Linking an existing receipt/session does not add spending.
    if exists (select 1 from public.finance_changes c where c.household_id=new.household_id
        and c.entity='expense' and c.record_id=new.record_id and c.id<new.id) then return new; end if;
    v_day := (new.payload->>'purchased_on')::date;
    v_currency := new.payload->>'currency';
    v_category := new.payload->>'category';
  else
    return new;
  end if;
  v_month := date_trunc('month', v_day::timestamp)::date;
  select date_trunc('month', now() at time zone tz.name)::date into v_current_month
    from public.households h join pg_catalog.pg_timezone_names tz on tz.name=h.timezone
    where h.id=new.household_id;
  if v_month is null or v_month is distinct from v_current_month then return new; end if;

  for v_budget in
    with purchases as (
      select e.category, e.amount + coalesce(sum(a.delta),0) as effective
      from public.expenses e left join public.expense_adjustments a
        on a.household_id=e.household_id and a.expense_id=e.id
      where e.household_id=new.household_id and e.currency=v_currency
        and e.purchased_on>=v_month and e.purchased_on<(v_month+interval '1 month')::date
      group by e.id
    )
    select b.id,b.amount_limit,
      coalesce((select sum(p.effective) from purchases p where b.category='' or p.category=b.category),0) as spent
    from public.budgets b
    where b.household_id=new.household_id and b.month_start=v_month and b.currency=v_currency
      and (new.entity='budget' and b.id=new.record_id or new.entity<>'budget' and (b.category='' or b.category=v_category))
  loop
    v_level := case when v_budget.spent>v_budget.amount_limit then 'over'
      when v_budget.spent*5>=v_budget.amount_limit*4 then 'near' end;
    if v_level is null then continue; end if;
    v_key := 'budget-threshold:' || v_budget.id::text || ':';
    for v_member in
      select m.user_id from public.household_members m left join public.notification_preferences p
        on p.household_id=m.household_id and p.user_id=m.user_id
      where m.household_id=new.household_id and not (v_type=any(coalesce(p.muted_types,'{}')))
    loop
      if v_level='near' and exists (select 1 from public.notifications n
          where n.user_id=v_member and n.dedupe_key=v_key||'over') then continue; end if;
      -- Do not publish personal spending amounts, currency or categories
      -- to lock screens or the push provider.
      perform public.enqueue_notification(new.household_id,v_member,v_type,
        case when v_level='over' then 'الميزانية اتعدّت' else 'الميزانية قربت من الحد' end,
        'افتح الميزانية في طلبات البيت للتفاصيل.', jsonb_build_object('screen','budget'),
        v_key||v_level);
    end loop;
  end loop;
  return new;
end;
$$;

-- Same-household confirmed monthly budget limits. No purchases, receipts or expenses.
create function public.export_household_budget_backup(p_household uuid)
returns jsonb language plpgsql security definer set search_path = '' set timezone = 'UTC' as $$
declare
  v_body jsonb;
  v_key bytea;
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'budget backup owner required' using errcode = '42501';
  end if;
  select jsonb_build_object('format','talabat-household-budgets','version',1,
    'household_id',p_household,'created_at',statement_timestamp(),
    'budgets',coalesce(jsonb_agg(to_jsonb(t) || jsonb_build_object('amount_limit',t.amount_limit::text) order by t.id),'[]'::jsonb))
  into v_body from (select * from public.budgets where household_id=p_household
    order by id limit 501) t;
  if jsonb_array_length(v_body->'budgets') > 500 or octet_length(v_body::text) > 1000000 then
    raise exception 'budget backup exceeds supported limit' using errcode = '22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  return v_body || jsonb_build_object('signature', encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex'));
end;
$$;

-- Null preview means inspect only. A non-null preview must match both the file
-- and current same-household record states under the ordinary finance lock.
create function public.restore_household_budget_backup(p_household uuid, p_backup jsonb, p_preview text default null)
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
  v_row public.budgets;
  v_imported int := 0;
begin
  if v_actor is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'budget backup owner required' using errcode = '42501';
  end if;
  if jsonb_typeof(p_backup) is distinct from 'object' or octet_length(p_backup::text) > 1000100
    or p_backup->>'format' is distinct from 'talabat-household-budgets'
    or p_backup->'version' is distinct from '1'::jsonb
    or p_backup->>'household_id' is distinct from p_household::text
    or jsonb_typeof(p_backup->'budgets') is distinct from 'array'
    or coalesce(p_backup->>'signature','') !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid or wrong-household budget backup' using errcode = '22023';
  end if;
  if jsonb_array_length(v_body->'budgets') > 500 then
    raise exception 'budget backup exceeds supported limit' using errcode = '22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  v_signature := encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex');
  if v_signature is distinct from p_backup->>'signature' then
    raise exception 'budget backup integrity check failed' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('finance:' || p_household::text, 0));
  perform 1 from public.household_members where household_id=p_household and user_id=v_actor and role='owner' for share;
  if not found then raise exception 'budget backup owner required' using errcode = '42501'; end if;

  perform 1 from public.household_members where household_id=p_household order by user_id for share;
  -- Bind every missing budget to the latest ordinary budget projection. If a
  -- more recent edit exists, an older export cannot replace that limit.
  with rows as (
    select a.* from jsonb_populate_recordset(null::public.budgets,v_body->'budgets') a
  ), classified as (
    select a.id,t.id is null and occupying.id is null missing,
      (case when t.household_id=p_household then to_jsonb(t) end)=to_jsonb(a) identical,
      t.id is null and occupying.id is null and (
        (a.created_by is not null and not exists(select 1 from auth.users u where u.id=a.created_by))
        or not exists(select 1 from public.finance_changes c
          where c.household_id=p_household and c.entity='budget' and c.record_id=a.id
            and c.origin='normal' and c.id=(select max(last.id) from public.finance_changes last
              where last.household_id=p_household and last.entity='budget' and last.record_id=a.id and last.origin='normal')
            and (c.payload->>'updated_at')::timestamptz=a.updated_at
            and c.payload-'updated_at'=(to_jsonb(a)-array['updated_at','amount_limit'])
                || jsonb_build_object('limit_minor',(a.amount_limit*100)::bigint))
      ) unavailable,
      case when t.household_id=p_household then to_jsonb(t) when t.id is not null then jsonb_build_object('occupied',true) end existing_row,
      occupying.id occupying_id
    from rows a left join public.budgets t on t.id=a.id
    left join public.budgets occupying on occupying.household_id=p_household
      and occupying.month_start=a.month_start and occupying.currency=a.currency
      and occupying.category=a.category and occupying.id<>a.id
  ) select count(*) filter(where missing),count(*) filter(where identical),
    count(*) filter(where not missing and identical is not true),count(*) filter(where unavailable),
    coalesce(jsonb_agg(jsonb_build_array(id,existing_row,occupying_id,unavailable) order by id),'[]'::jsonb)
  into v_missing,v_same,v_conflicts,v_unavailable,v_state from classified;

  v_token := encode(extensions.hmac(convert_to(jsonb_build_array(v_actor,p_household,'budgets',v_signature,v_state)::text,'UTF8'),v_key,'sha256'),'hex');
  if p_preview is not null then
    if p_preview is distinct from v_token then
      raise exception 'budget restore preview changed' using errcode = '40001';
    end if;
    if v_conflicts > 0 or v_unavailable > 0 then
      raise exception 'budget restore has conflicts or missing references' using errcode = '22023';
    end if;
    for v_row in
      insert into public.budgets
        (id,household_id,month_start,currency,category,amount_limit,created_by,updated_at)
        select a.id,p_household,a.month_start,a.currency,a.category,a.amount_limit,a.created_by,a.updated_at
        from jsonb_populate_recordset(null::public.budgets,v_body->'budgets') a
        where not exists(select 1 from public.budgets t where t.household_id=p_household and t.id=a.id)
        returning *
    loop
      insert into public.finance_changes(household_id,entity,record_id,payload,origin)
        values(p_household,'budget',v_row.id,(to_jsonb(v_row)-'amount_limit') ||
          jsonb_build_object('limit_minor',(v_row.amount_limit*100)::bigint),'restore');
      v_imported := v_imported + 1;
    end loop;
  end if;
  return jsonb_build_object('missing',v_missing,'unchanged',v_same,'conflicts',v_conflicts,
    'unavailable',v_unavailable,'restored',v_imported,'preview',v_token);
end;
$$;
revoke all on function public.export_household_budget_backup(uuid),
  public.restore_household_budget_backup(uuid,jsonb,text) from public, anon;
grant execute on function public.export_household_budget_backup(uuid),
  public.restore_household_budget_backup(uuid,jsonb,text) to authenticated;
