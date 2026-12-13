-- A saved estimate is a dated calculation record, not an actual meal cost.
-- Only a household member can explicitly snapshot one already-computed total.
alter table public.food_meals add unique (household_id, id);

create table public.meal_estimate_snapshots (
  household_id uuid not null references public.households(id) on delete cascade,
  meal_id uuid not null,
  revision int not null check (revision > 0),
  ingredient_count int not null check (ingredient_count between 1 and 60),
  total_minor bigint not null check (total_minor between 0 and 99999999999999),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  estimated_at date not null check (isfinite(estimated_at)),
  source_lines jsonb not null check (jsonb_typeof(source_lines)='array'),
  operation uuid not null,
  recorded_by uuid references auth.users(id) on delete set null,
  recorded_at timestamptz not null default now(),
  primary key (household_id, meal_id, revision),
  unique(household_id, operation),
  constraint meal_estimate_snapshots_meal foreign key (household_id,meal_id) references public.food_meals(household_id,id) on delete cascade
);
alter table public.meal_estimate_snapshots enable row level security;
revoke all on public.meal_estimate_snapshots from public, anon, authenticated;

-- Resolve the estimate again on the backend. The client supplies product
-- choices (one position per normalized ingredient) and the amount it showed,
-- never an authoritative amount or accounting date.
create function public.record_meal_estimate_snapshot(
  p_household uuid, p_meal uuid, p_operation uuid, p_products uuid[],
  p_expected_minor bigint, p_expected_day date, p_expected_sources jsonb
) returns int language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := auth.uid();
  v_currency text;
  v_day date;
  v_recipe jsonb;
  v_meal_day date;
  v_cooked timestamptz;
  v_revision int;
  v_prior public.meal_estimate_snapshots;
  v_need record;
  v_price record;
  v_item public.inventory_items;
  v_matches int;
  v_available numeric;
  v_undated boolean;
  v_missing numeric;
  v_price_minor numeric;
  v_total numeric := 0;
  v_count int := 0;
  v_line_preview jsonb;
  v_sources jsonb := '[]'::jsonb;
  v_preview jsonb := '[]'::jsonb;
begin
  if v_actor is null or not public.is_household_member(p_household) then
    raise exception 'meal estimate household access denied' using errcode = '42501';
  end if;
  if p_operation is null or coalesce(cardinality(p_products),0) not between 1 and 60
     or p_expected_minor is null or p_expected_day is null
     or jsonb_typeof(p_expected_sources) is distinct from 'array' or octet_length(p_expected_sources::text)>16000 then
    raise exception 'invalid meal estimate snapshot' using errcode = '22023';
  end if;
  -- Match the existing finance-before-inventory lock order. Serialize food
  -- changes separately; finance and inventory writers never acquire food.
  perform pg_advisory_xact_lock(hashtextextended('finance:'||p_household::text,0));
  perform pg_advisory_xact_lock(hashtextextended('inventory:'||p_household::text,0));
  perform pg_advisory_xact_lock(hashtextextended('food:'||p_household::text,0));
  perform 1 from public.household_members where household_id=p_household and user_id=v_actor for key share;
  if not found then raise exception 'meal estimate household access denied' using errcode = '42501'; end if;
  select * into v_prior from public.meal_estimate_snapshots where household_id=p_household and operation=p_operation;
  if found then
    if v_prior.meal_id=p_meal and v_prior.recorded_by=v_actor and v_prior.total_minor=p_expected_minor
       and v_prior.estimated_at=p_expected_day and (select jsonb_agg(x->'preview' order by pos)
         from jsonb_array_elements(v_prior.source_lines) with ordinality items(x,pos))=p_expected_sources and (select array_agg((x->>'product')::uuid order by pos)
         from jsonb_array_elements(v_prior.source_lines) with ordinality t(x,pos))=p_products then
      return v_prior.revision;
    end if;
    raise exception 'meal estimate operation differs' using errcode = '22023';
  end if;
  select h.currency,(statement_timestamp() at time zone h.timezone)::date into strict v_currency,v_day
    from public.households h where h.id=p_household;
  select e.ingredients,m.meal_day,m.cooked_at into v_recipe,v_meal_day,v_cooked
    from public.food_meals m join public.food_entries e on (e.household_id,e.id)=(m.household_id,m.entry_id)
    where m.household_id=p_household and m.id=p_meal;
  if not found or v_cooked is not null or v_meal_day<v_day then
    raise exception 'current or upcoming uncooked planned meal required' using errcode = '22023';
  end if;
  if p_expected_day <> v_day then raise exception 'meal estimate changed' using errcode = '40001'; end if;
  for v_need in
    with rows as (
      select lower(btrim(regexp_replace(i->>'name','[[:space:]]+',' ','g'))) name,
        case i->>'unit' when 'kg' then 'g' when 'l' then 'ml' else i->>'unit' end unit,
        (i->>'amount')::numeric * case when i->>'unit' in ('kg','l') then 10 else 0.01 end qty,pos
      from jsonb_array_elements(v_recipe) with ordinality x(i,pos)
    ) select name,unit,sum(qty) qty from rows group by name,unit order by min(pos)
  loop
    v_count := v_count + 1;
    select count(*) into v_matches from public.inventory_items i where i.household_id=p_household
      and lower(btrim(regexp_replace(i.name,'[[:space:]]+',' ','g')))=v_need.name;
    if v_matches>1 then raise exception 'ambiguous stock' using errcode='22023'; end if;
    v_available := 0;
    if v_matches=1 then
      select * into v_item from public.inventory_items i where i.household_id=p_household
        and lower(btrim(regexp_replace(i.name,'[[:space:]]+',' ','g')))=v_need.name;
      if (case v_item.unit when 'kg' then 'g' when 'l' then 'ml' when 'piece' then 'unit' else v_item.unit end)
        <> v_need.unit then raise exception 'ambiguous stock' using errcode='22023'; end if;
      select coalesce(sum(b.quantity) filter(where b.expires_on>=v_day),0),
        coalesce(bool_or(b.expires_on is null),false) into v_available,v_undated
        from public.inventory_batches b where b.household_id=p_household and b.item_id=v_item.id and b.quantity>0;
      if v_undated then raise exception 'ambiguous stock' using errcode='22023'; end if;
      v_available := v_available * case when v_item.unit in ('kg','l') then 1000 else 1 end;
    end if;
    v_missing := greatest(v_need.qty-v_available,0);
    v_line_preview := jsonb_build_object('unit',v_need.unit,'required_milli',trunc(v_need.qty*1000)::text,
      'missing_milli',trunc(v_missing*1000)::text);
    if v_missing = 0 then
      if p_products[v_count] is not null then raise exception 'meal estimate changed' using errcode='40001'; end if;
      v_sources := v_sources||jsonb_build_array(jsonb_build_object('name',v_need.name,'unit',v_need.unit,'required',v_need.qty,'missing',0,'preview',v_line_preview));
      v_preview := v_preview||jsonb_build_array(v_line_preview);
      continue;
    end if;
    if not exists(select 1 from public.products p where p.household_id=p_household and p.id=p_products[v_count]) then
      raise exception 'no selected product' using errcode='22023';
    end if;
    select h.receipt_id,h.line_number,i.line_total,i.quantity,h.package_size,h.package_unit,
      coalesce(c.receipt_date,r.purchased_on) price_day into v_price
    from public.product_price_history h
    join public.receipt_items i on (i.household_id,i.receipt_id,i.line_number)=(h.household_id,h.receipt_id,h.line_number)
    join public.receipts r on (r.household_id,r.id)=(h.household_id,h.receipt_id)
    left join lateral (select m.receipt_date from public.receipt_metadata_corrections m
      where m.household_id=r.household_id and m.receipt_id=r.id order by m.revision desc limit 1) c on true
    where h.household_id=p_household and h.product_id=p_products[v_count] and r.currency=v_currency
      and (case h.package_unit when 'kg' then 'g' when 'l' then 'ml' when 'piece' then 'unit' else h.package_unit end)=v_need.unit
      and coalesce(c.receipt_date,r.purchased_on)<=v_day and i.line_total>=0 and i.quantity>0
      and exists(select 1 from public.expenses e where e.household_id=r.household_id and e.receipt_id=r.id)
    order by price_day desc,h.receipt_id desc,h.line_number desc limit 1;
    if not found then raise exception 'complete receipt price history required' using errcode='22023'; end if;
    v_price_minor := round(v_price.line_total*100*v_missing/(v_price.quantity*v_price.package_size
      *case when v_price.package_unit in ('kg','l') then 1000 else 1 end));
    v_total := v_total + v_price_minor;
    v_line_preview := v_line_preview||jsonb_build_object('receipt',v_price.receipt_id,
      'line',v_price.line_number,'date',v_price.price_day,'minor',v_price_minor);
    v_preview := v_preview||jsonb_build_array(v_line_preview);
    v_sources := v_sources||jsonb_build_array(jsonb_build_object('name',v_need.name,'unit',v_need.unit,
      'required',v_need.qty,'missing',v_missing,'product',p_products[v_count],
      'receipt',v_price.receipt_id,'line',v_price.line_number,'date',v_price.price_day,'minor',v_price_minor,'preview',v_line_preview));
  end loop;
  if v_count<>cardinality(p_products) or v_total<>p_expected_minor or v_total>99999999999999 or v_preview<>p_expected_sources then
    raise exception 'meal estimate changed' using errcode='40001';
  end if;
  insert into public.meal_estimate_snapshots(household_id,meal_id,revision,ingredient_count,total_minor,currency,
    estimated_at,source_lines,operation,recorded_by)
    values(p_household,p_meal,coalesce((select max(s.revision) from public.meal_estimate_snapshots s
      where s.household_id=p_household and s.meal_id=p_meal),0)+1,v_count,v_total::bigint,v_currency,v_day,
      v_sources,p_operation,v_actor) returning revision into v_revision;
  return v_revision;
end;
$$;

-- Latest stored estimate per selected month and currency. Missing rows are
-- never filled as zero, and the saved total is not treated as the meal's cost.
create or replace function public.monthly_meal_estimate_snapshots(
  p_household uuid, p_month date, p_currency text
) returns table(meal_id uuid, revision int, ingredient_count int, total_minor bigint, estimated_at date)
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null or not public.is_household_member(p_household) then
    raise exception 'meal estimate household access denied' using errcode = '42501';
  end if;
  if (isfinite(p_month) and p_month >= date '0001-01-01' and p_month <= date '9999-12-01'
      and extract(day from p_month)=1 and p_currency ~ '^[A-Z]{3}$') is not true then
    raise exception 'invalid report month or currency' using errcode = '22023';
  end if;
  return query
  with latest as (
    select distinct on (s.meal_id) s.*
      from public.meal_estimate_snapshots s
      join public.food_meals m on m.household_id=s.household_id and m.id=s.meal_id
      where s.household_id=p_household and s.currency=p_currency
        and m.meal_day >= p_month and m.meal_day < (p_month + interval '1 month')::date
      order by s.meal_id,s.revision desc
  ) select l.meal_id,l.revision,l.ingredient_count,l.total_minor,l.estimated_at from latest l;
end;
$$;

revoke all on function public.record_meal_estimate_snapshot(uuid,uuid,uuid,uuid[],bigint,date,jsonb),
  public.monthly_meal_estimate_snapshots(uuid,date,text) from public, anon;
grant execute on function public.record_meal_estimate_snapshot(uuid,uuid,uuid,uuid[],bigint,date,jsonb),
  public.monthly_meal_estimate_snapshots(uuid,date,text) to authenticated;

-- The meal backup remains a sibling format. Snapshots have their own signed,
-- owner-only, same-household additive recovery and never change plan state.
create or replace function public.export_household_meal_backup(p_household uuid)
returns jsonb language plpgsql security definer set search_path = '' set timezone = 'UTC' set jit = off as $$
declare
  v_body jsonb;
  v_key bytea;
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'meal backup owner required' using errcode = '42501';
  end if;
  select jsonb_build_object('format','talabat-household-meals','version',1,
    'household_id',p_household,'created_at',statement_timestamp(),
    'meals',coalesce(jsonb_agg(to_jsonb(t) order by t.id),'[]'::jsonb),
    'estimates',coalesce((select jsonb_agg(to_jsonb(s)||jsonb_build_object('total_minor',s.total_minor::text) order by s.meal_id,s.revision)
      from (select * from public.meal_estimate_snapshots z where z.household_id=p_household order by z.meal_id,z.revision limit 1501) s),'[]'::jsonb))
  into v_body from (select * from public.food_meals where household_id=p_household
    order by id limit 501) t;
  if jsonb_array_length(v_body->'meals') > 500 or jsonb_array_length(v_body->'estimates') > 1500
      or octet_length(v_body::text) > 1000000 then
    raise exception 'meal backup exceeds supported limit' using errcode = '22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  return v_body || jsonb_build_object('signature', encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex'));
end;
$$;
revoke all on function public.export_household_meal_backup(uuid) from public, anon;
grant execute on function public.export_household_meal_backup(uuid) to authenticated;

-- The existing restore classifier and slot conflict checks are unchanged. This
-- redefinition preserves the additive policy and then restores estimates only
-- when their archived meals already live in the same household database.
create or replace function public.restore_household_meal_backup(p_household uuid, p_backup jsonb, p_preview text default null)
returns jsonb language plpgsql security definer set search_path = '' set timezone = 'UTC' set jit = off as $$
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
    or jsonb_typeof(coalesce(p_backup->'estimates','[]'::jsonb)) is distinct from 'array'
    or jsonb_array_length(v_body->'meals') > 500
    or jsonb_array_length(coalesce(v_body->'estimates','[]'::jsonb)) > 1500
    or coalesce(p_backup->>'signature','') !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid or wrong-household meal backup' using errcode = '22023';
  end if;
  if exists(select 1 from jsonb_array_elements(coalesce(v_body->'estimates','[]'::jsonb)) a(data)
    where jsonb_typeof(a.data) is distinct from 'object'
       or not exists(select 1 from jsonb_array_elements(v_body->'meals') m(data)
         where m.data->>'id' = a.data->>'meal_id')) then
    raise exception 'invalid meal estimate backup' using errcode = '22023';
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
      (case when t.household_id=p_household then to_jsonb(t) end) = to_jsonb(a)
        and coalesce(est.live,'[]'::jsonb)=coalesce(arc.saved,'[]'::jsonb) identical,
      t.id is null and slot_match.id is null and (
        not exists(select 1 from public.food_entries e where e.household_id=p_household and e.id=a.entry_id)
        or (a.cooked_by is not null and not exists(select 1 from auth.users u where u.id=a.cooked_by))
        or exists(select 1 from jsonb_populate_recordset(null::public.meal_estimate_snapshots,coalesce(arc.saved,'[]'::jsonb)) z
          where (z.recorded_by is not null and not exists(select 1 from auth.users u where u.id=z.recorded_by))
            or exists(select 1 from public.meal_estimate_snapshots op where op.household_id=p_household and op.operation=z.operation))
      ) unavailable,
      case when t.household_id=p_household then to_jsonb(t)
        when t.id is not null then jsonb_build_object('occupied',true) end existing_row,
      slot_match.id slot_match_id,est.live live_estimates
    from rows a left join public.food_meals t on t.id=a.id
    left join lateral (select jsonb_agg(z.data order by (z.data->>'revision')::int) saved
      from jsonb_array_elements(coalesce(v_body->'estimates','[]'::jsonb)) z(data) where z.data->>'meal_id'=a.id::text) arc on true
    left join lateral (select jsonb_agg(to_jsonb(z)||jsonb_build_object('total_minor',z.total_minor::text) order by z.revision) live
      from public.meal_estimate_snapshots z where z.household_id=p_household and z.meal_id=a.id) est on true
    left join public.food_meals slot_match on slot_match.household_id=p_household
      and slot_match.entry_id=a.entry_id and slot_match.meal_day=a.meal_day and slot_match.slot=a.slot
      and slot_match.id <> a.id
  ) select count(*) filter(where missing),count(*) filter(where identical),
    count(*) filter(where not missing and identical is not true),count(*) filter(where unavailable),
    coalesce(jsonb_agg(jsonb_build_array(id,existing_row,slot_match_id,unavailable,live_estimates) order by id),'[]'::jsonb)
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
      insert into public.meal_estimate_snapshots(household_id,meal_id,revision,ingredient_count,total_minor,currency,
        estimated_at,recorded_by,recorded_at,source_lines,operation)
        select p_household,v_row.id,a.revision,a.ingredient_count,a.total_minor,a.currency,
          a.estimated_at,a.recorded_by,a.recorded_at,a.source_lines,a.operation
        from jsonb_populate_recordset(null::public.meal_estimate_snapshots,coalesce(v_body->'estimates','[]'::jsonb)) a
        where a.meal_id=v_row.id;
      v_imported := v_imported + 1;
    end loop;
  end if;
  return jsonb_build_object('missing',v_missing,'unchanged',v_same,'conflicts',v_conflicts,
    'unavailable',v_unavailable,'restored',v_imported,'preview',v_token);
end;
$$;
revoke all on function public.restore_household_meal_backup(uuid,jsonb,text) from public, anon;
grant execute on function public.restore_household_meal_backup(uuid,jsonb,text) to authenticated;
