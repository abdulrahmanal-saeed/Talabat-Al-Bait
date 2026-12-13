-- A receipt discount is an explicitly transcribed amount, never a ledger
-- adjustment. Its own append-only history works without touching the paid total.
create table public.receipt_discount_records (
  household_id uuid not null,
  receipt_id uuid not null,
  revision int not null check (revision > 0),
  amount numeric(14,2) check (amount >= 0),
  recorded_by uuid references auth.users(id) on delete set null,
  recorded_at timestamptz not null default now(),
  primary key (household_id, receipt_id, revision),
  foreign key (household_id, receipt_id) references public.receipts(household_id, id) on delete cascade
);
alter table public.receipt_discount_records enable row level security;
revoke all on public.receipt_discount_records from public, anon, authenticated;

create function public.record_receipt_discount(
  p_household uuid, p_receipt uuid, p_expected_revision int, p_amount text
) returns void language plpgsql security definer set search_path = '' as $$
declare
  current_revision int;
  current_amount numeric;
  revised_amount numeric;
begin
  if auth.uid() is null or not public.is_household_member(p_household) then
    raise exception 'receipt discount household access denied' using errcode = '42501';
  end if;
  if p_expected_revision is null or p_expected_revision < 0 or
      (p_amount is not null and p_amount !~ '^[0-9]{1,12}([.][0-9]{1,2})?$') then
    raise exception 'invalid receipt discount' using errcode = '22023';
  end if;
  revised_amount := p_amount::numeric;
  -- Serialize with finance writers and both receipt backup workflows.
  perform pg_advisory_xact_lock(hashtextextended('finance:' || p_household::text, 0));
  perform 1 from public.household_members
    where household_id=p_household and user_id=auth.uid() for key share;
  if not found then
    raise exception 'receipt discount household access denied' using errcode = '42501';
  end if;
  perform 1 from public.receipts r where r.household_id=p_household and r.id=p_receipt
    and exists(select 1 from public.expenses e where e.household_id=r.household_id and e.receipt_id=r.id)
    for update;
  if not found then raise exception 'confirmed receipt required' using errcode = '22023'; end if;
  select d.revision,d.amount into current_revision,current_amount from public.receipt_discount_records d
    where d.household_id=p_household and d.receipt_id=p_receipt order by d.revision desc limit 1;
  if coalesce(current_revision,0) <> p_expected_revision then
    raise exception 'receipt discount changed; refresh before editing' using errcode = '40001';
  end if;
  if current_amount is not distinct from revised_amount then return; end if;
  insert into public.receipt_discount_records(household_id,receipt_id,revision,amount,recorded_by)
    values(p_household,p_receipt,p_expected_revision+1,revised_amount,auth.uid());
  -- Move the recovery replay stamp even if the receipt graph is later lost.
  insert into public.finance_operations(household_id,actor_id,operation_id,kind,request,result_id)
    values(p_household,auth.uid(),gen_random_uuid(),'record_receipt_discount',
      jsonb_build_object('receipt',p_receipt,'revision',p_expected_revision+1),p_receipt);
end;
$$;

create function public.read_receipt_discount(p_household uuid,p_receipt uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  output jsonb;
begin
  if auth.uid() is null or not public.is_household_member(p_household) then
    raise exception 'receipt discount household access denied' using errcode = '42501';
  end if;
  perform 1 from public.receipts r where r.household_id=p_household and r.id=p_receipt
    and exists(select 1 from public.expenses e where e.household_id=r.household_id and e.receipt_id=r.id);
  if not found then raise exception 'confirmed receipt required' using errcode = '22023'; end if;
  select jsonb_build_object('revision',d.revision,'amount_minor',round(d.amount*100)::text) into output
    from public.receipt_discount_records d where d.household_id=p_household and d.receipt_id=p_receipt
    order by d.revision desc limit 1;
  return coalesce(output,jsonb_build_object('revision',0,'amount_minor',null));
end;
$$;

create function public.monthly_recorded_receipt_discounts(p_household uuid,p_month date,p_currency text)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  output jsonb;
begin
  if auth.uid() is null or not public.is_household_member(p_household) then
    raise exception 'receipt discount household access denied' using errcode = '42501';
  end if;
  if (isfinite(p_month) and p_month >= date '0001-01-01' and p_month <= date '9999-12-01'
      and extract(day from p_month)=1 and p_currency ~ '^[A-Z]{3}$') is not true then
    raise exception 'invalid report month or currency' using errcode = '22023';
  end if;
  select jsonb_build_object('receipts',count(*),'recorded',count(d.amount),'total_minor',round(sum(d.amount)*100)::text) into output
  from public.receipts r
  left join lateral (select m.receipt_date from public.receipt_metadata_corrections m
    where m.household_id=r.household_id and m.receipt_id=r.id order by m.revision desc limit 1) c on true
  left join lateral (select v.amount from public.receipt_discount_records v
    where v.household_id=r.household_id and v.receipt_id=r.id order by v.revision desc limit 1) d on true
  where r.household_id=p_household and r.currency=p_currency
    and exists(select 1 from public.expenses e where e.household_id=r.household_id and e.receipt_id=r.id)
    and coalesce(c.receipt_date,r.purchased_on) >= p_month
    and coalesce(c.receipt_date,r.purchased_on) < (p_month + interval '1 month')::date;
  return output;
end;
$$;

revoke all on function public.record_receipt_discount(uuid,uuid,int,text), public.read_receipt_discount(uuid,uuid), public.monthly_recorded_receipt_discounts(uuid,date,text) from public, anon;
grant execute on function public.record_receipt_discount(uuid,uuid,int,text), public.read_receipt_discount(uuid,uuid), public.monthly_recorded_receipt_discounts(uuid,date,text) to authenticated;

-- Keep both existing signed backup formats compatible. Omit discounts for receipts
-- with no history; include exact amount, recorder and audit history otherwise.
-- Existing restore rules remain additive and do not overwrite a live receipt.
create or replace function public.receipt_purchase_backup_rows(p_household uuid,p_ids uuid[] default null)
returns table(id uuid,data jsonb) language sql stable set search_path = '' set timezone = 'UTC' as $$
  select e.id,jsonb_build_object(
    'expense',to_jsonb(e)||jsonb_build_object('amount',e.amount::text),
    'receipt',to_jsonb(r)||jsonb_build_object('total',r.total::text),
    'lines',coalesce((select jsonb_agg(to_jsonb(i)||jsonb_build_object('quantity',i.quantity::text,'line_total',i.line_total::text) order by i.line_number)
      from public.receipt_items i where i.household_id=e.household_id and i.receipt_id=r.id),'[]'::jsonb),
    'prices',coalesce((select jsonb_agg(to_jsonb(p)||jsonb_build_object('package_size',p.package_size::text) order by p.line_number)
      from public.product_price_history p where p.household_id=e.household_id and p.receipt_id=r.id),'[]'::jsonb),
    'corrections',coalesce((select jsonb_agg(to_jsonb(c) order by c.revision)
      from public.receipt_metadata_corrections c where c.household_id=e.household_id and c.receipt_id=r.id),'[]'::jsonb),
    'adjustments',coalesce((select jsonb_agg(to_jsonb(a)||jsonb_build_object('delta',a.delta::text) order by a.id)
      from public.expense_adjustments a where a.household_id=e.household_id and a.expense_id=e.id),'[]'::jsonb)) || coalesce((select jsonb_build_object('discounts',jsonb_agg(to_jsonb(d)
      ||jsonb_build_object('amount',d.amount::text) order by d.revision)) from public.receipt_discount_records d
      where d.household_id=e.household_id and d.receipt_id=r.id having count(*)>0),'{}'::jsonb)
  from public.expenses e join public.receipts r on r.household_id=e.household_id and r.id=e.receipt_id
  where e.household_id=p_household and e.shopping_session_id is null and (p_ids is null or e.id=any(p_ids))
$$;

create or replace function public.export_household_receipt_purchase_backup(p_household uuid)
returns jsonb language plpgsql security definer set search_path = '' set timezone = 'UTC' as $$
declare v_body jsonb; v_key bytea; v_total bigint;
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'receipt purchase backup owner required' using errcode='42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('finance:' || p_household::text,0));
  perform 1 from public.household_members where household_id=p_household and user_id=auth.uid() and role='owner' for share;
  if not found then raise exception 'receipt purchase backup owner required' using errcode='42501'; end if;
  select coalesce(sum(2
    +(select count(*) from public.receipt_items i where i.household_id=e.household_id and i.receipt_id=e.receipt_id)
    +(select count(*) from public.product_price_history p where p.household_id=e.household_id and p.receipt_id=e.receipt_id)
    +(select count(*) from public.receipt_metadata_corrections c where c.household_id=e.household_id and c.receipt_id=e.receipt_id)
    +(select count(*) from public.receipt_discount_records d where d.household_id=e.household_id and d.receipt_id=e.receipt_id)
    +(select count(*) from public.expense_adjustments a where a.household_id=e.household_id and a.expense_id=e.id)),0)
  into v_total from public.expenses e where e.household_id=p_household and e.receipt_id is not null and e.shopping_session_id is null;
  if v_total>500 then raise exception 'receipt purchase backup exceeds supported limit' using errcode='22023'; end if;
  select secret into strict v_key from public.task_backup_signing_key;
  select jsonb_build_object('format','talabat-household-receipt-purchases','version',1,
    'household_id',p_household,'created_at',statement_timestamp(),
    'replay_stamp',public.receipt_purchase_backup_stamp(p_household,v_key),
    'purchases',coalesce(jsonb_agg(data order by id),'[]'::jsonb))
    into v_body from public.receipt_purchase_backup_rows(p_household);
  if octet_length(v_body::text)>1000000 then raise exception 'receipt purchase backup exceeds supported limit' using errcode='22023'; end if;
  return v_body||jsonb_build_object('signature',encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex'));
end;
$$;

create or replace function public.restore_household_receipt_purchase_backup(p_household uuid,p_backup jsonb,p_preview text default null)
returns jsonb language plpgsql security definer set search_path = '' set timezone = 'UTC' set jit = off as $$
declare
  v_actor uuid := auth.uid(); v_body jsonb := p_backup-'signature'; v_key bytea;
  v_signature text; v_token text; v_replay_matches boolean;
  v_missing int; v_same int; v_conflicts int; v_unavailable int; v_state jsonb;
  v_expense public.expenses; v_receipt public.receipts; v_adjustment public.expense_adjustments;
  v_archive jsonb; v_latest public.receipt_metadata_corrections; v_imported int := 0;
begin
  if v_actor is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'receipt purchase backup owner required' using errcode='42501';
  end if;
  if jsonb_typeof(p_backup) is distinct from 'object' or octet_length(p_backup::text)>1000100
    or p_backup->>'format' is distinct from 'talabat-household-receipt-purchases'
    or p_backup->'version' is distinct from '1'::jsonb
    or p_backup->>'household_id' is distinct from p_household::text
    or jsonb_typeof(p_backup->'purchases') is distinct from 'array'
    or coalesce(p_backup->>'signature','') !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid or wrong-household receipt purchase backup' using errcode='22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  v_signature := encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex');
  if v_signature is distinct from p_backup->>'signature' then
    raise exception 'receipt purchase backup integrity check failed' using errcode='22023';
  end if;
  -- Take both ordinary write locks before checking for receipt-to-stock links.
  perform pg_advisory_xact_lock(hashtextextended('finance:' || p_household::text,0));
  perform pg_advisory_xact_lock(hashtextextended('inventory:' || p_household::text,0));
  perform 1 from public.household_members where household_id=p_household and user_id=v_actor and role='owner' for share;
  if not found then raise exception 'receipt purchase backup owner required' using errcode='42501'; end if;
  v_replay_matches := public.receipt_purchase_backup_stamp(p_household,v_key) is not distinct from v_body->>'replay_stamp';

  with source as (
    select a.data,e.* from jsonb_array_elements(v_body->'purchases') a(data)
      cross join lateral jsonb_populate_record(null::public.expenses,a.data->'expense') e
  ), classified as (
    select a.id,t.id is null and r.id is null and competing.id is null missing,l.data=a.data identical,
      case when t.id is not null then coalesce(l.data,jsonb_build_object('occupied',true)) end live_purchase,
      r.id is not null live_receipt,competing.id competing_id,
      t.id is null and r.id is null and competing.id is null and (
        not v_replay_matches or a.receipt_id is null or a.shopping_session_id is not null
        or exists(select 1 from public.shopping_sessions s where s.household_id=p_household and s.receipt_id=a.receipt_id)
        or exists(select 1 from public.inventory_receipt_imports s where s.household_id=p_household and s.receipt_id=a.receipt_id)
        or exists(select 1 from public.inventory_operations s where s.household_id=p_household
          and s.kind='import_receipt_line_stock' and s.request->>'receipt'=a.receipt_id::text)
        or not exists(select 1 from public.finance_operations op where op.household_id=p_household
          and op.kind='reconcile_purchase' and op.result_id=a.id and op.request#>>'{receipt,id}'=a.receipt_id::text)
        or exists(select 1 from public.finance_operations op where op.household_id=p_household
          and op.kind='reconcile_purchase' and op.result_id=a.id and op.request->>'session' is not null)
        or exists(select 1 from public.expense_adjustments j where j.id in (
          select (data->>'id')::uuid from jsonb_array_elements(a.data->'adjustments') j(data)))
        or exists(select 1 from unnest(array[a.created_by,(a.data#>>'{receipt,created_by}')::uuid]
          || array(select (data->>'created_by')::uuid from jsonb_array_elements(a.data->'adjustments') j(data))
          || array(select (data->>'created_by')::uuid from jsonb_array_elements(a.data->'corrections') j(data))
          || array(select (data->>'recorded_by')::uuid from jsonb_array_elements(a.data->'discounts') j(data))) creator(id)
          where creator.id is not null and not exists(select 1 from auth.users u where u.id=creator.id))
      ) unavailable
    from source a
    left join public.receipt_purchase_backup_rows(p_household,array(select id from source)) l on l.id=a.id
    left join public.expenses t on t.id=a.id
    left join public.receipts r on r.id=a.receipt_id
    left join lateral (select p.id from public.expenses p where p.household_id=p_household and p.id<>a.id
      and (p.purchase_key=a.purchase_key or p.receipt_id=a.receipt_id) order by p.id limit 1) competing on true
  ) select count(*) filter(where missing),count(*) filter(where identical),
    count(*) filter(where not missing and identical is not true),count(*) filter(where unavailable),
    coalesce(jsonb_agg(jsonb_build_array(id,live_purchase,live_receipt,competing_id,unavailable) order by id),'[]'::jsonb)
    into v_missing,v_same,v_conflicts,v_unavailable,v_state from classified;

  v_token := encode(extensions.hmac(convert_to(jsonb_build_array(v_actor,p_household,'receipt-purchases',v_signature,v_state)::text,'UTF8'),v_key,'sha256'),'hex');
  if p_preview is not null then
    if p_preview is distinct from v_token then raise exception 'receipt purchase restore preview changed' using errcode='40001'; end if;
    if v_conflicts>0 or v_unavailable>0 then raise exception 'receipt purchase restore has conflicts or missing references' using errcode='22023'; end if;
    for v_archive in select data from jsonb_array_elements(v_body->'purchases') a(data)
    loop
      v_expense := jsonb_populate_record(null::public.expenses,v_archive->'expense');
      if exists(select 1 from public.expenses e where e.household_id=p_household and e.id=v_expense.id) then continue; end if;
      v_receipt := jsonb_populate_record(null::public.receipts,v_archive->'receipt');
      insert into public.receipts(id,household_id,store,purchased_on,currency,total,created_by,created_at)
        values(v_receipt.id,p_household,v_receipt.store,v_receipt.purchased_on,v_receipt.currency,v_receipt.total,v_receipt.created_by,v_receipt.created_at);
      insert into public.receipt_items(household_id,receipt_id,line_number,name,quantity,line_total)
        select p_household,v_receipt.id,a.line_number,a.name,a.quantity,a.line_total
        from jsonb_populate_recordset(null::public.receipt_items,v_archive->'lines') a;
      insert into public.product_price_history(household_id,receipt_id,line_number,product_id,product_name,brand,package_size,package_unit,created_at)
        select p_household,v_receipt.id,a.line_number,a.product_id,a.product_name,a.brand,a.package_size,a.package_unit,a.created_at
        from jsonb_populate_recordset(null::public.product_price_history,v_archive->'prices') a;
      insert into public.receipt_metadata_corrections(household_id,receipt_id,revision,store,receipt_date,reason,created_by,created_at)
        select p_household,v_receipt.id,a.revision,a.store,a.receipt_date,a.reason,a.created_by,a.created_at
        from jsonb_populate_recordset(null::public.receipt_metadata_corrections,v_archive->'corrections') a;
      insert into public.receipt_discount_records(household_id,receipt_id,revision,amount,recorded_by,recorded_at)
        select p_household,v_receipt.id,d.revision,d.amount,d.recorded_by,d.recorded_at
        from jsonb_populate_recordset(null::public.receipt_discount_records,v_archive->'discounts') d;
      select a.* into v_latest from jsonb_populate_recordset(null::public.receipt_metadata_corrections,v_archive->'corrections') a
        order by a.revision desc limit 1;
      insert into public.finance_changes(household_id,entity,record_id,payload,origin)
        values(p_household,'receipt',v_receipt.id,(to_jsonb(v_receipt)-'total')||jsonb_build_object(
          'total_minor',(v_receipt.total*100)::bigint,'original_store',v_receipt.store,
          'store',case when v_latest.revision is null then v_receipt.store else v_latest.store end,
          'metadata_revision',coalesce(v_latest.revision,0),'receipt_date',coalesce(v_latest.receipt_date,v_receipt.purchased_on),
          'corrections',v_archive->'corrections','items',coalesce((select jsonb_agg((to_jsonb(a)-array['line_total','quantity'])
            ||jsonb_build_object('total_minor',(a.line_total*100)::bigint,'quantity',a.quantity::text,
            'price_recorded',exists(select 1 from public.product_price_history h where h.household_id=p_household
              and h.receipt_id=v_receipt.id and h.line_number=a.line_number)) order by a.line_number)
            from public.receipt_items a where a.household_id=p_household and a.receipt_id=v_receipt.id),'[]'::jsonb)),'restore');
      insert into public.expenses(id,household_id,purchase_key,receipt_id,label,category,purchased_on,currency,amount,created_by,created_at)
        values(v_expense.id,p_household,v_expense.purchase_key,v_receipt.id,v_expense.label,v_expense.category,
          v_expense.purchased_on,v_expense.currency,v_expense.amount,v_expense.created_by,v_expense.created_at);
      insert into public.finance_changes(household_id,entity,record_id,payload,origin)
        values(p_household,'expense',v_expense.id,(to_jsonb(v_expense)-'amount')||jsonb_build_object('amount_minor',(v_expense.amount*100)::bigint),'restore');
      for v_adjustment in insert into public.expense_adjustments(id,household_id,expense_id,kind,delta,reason,created_by,created_at)
        select a.id,p_household,v_expense.id,a.kind,a.delta,a.reason,a.created_by,a.created_at
        from jsonb_populate_recordset(null::public.expense_adjustments,v_archive->'adjustments') a returning *
      loop
        insert into public.finance_changes(household_id,entity,record_id,payload,origin)
          values(p_household,'adjustment',v_adjustment.id,(to_jsonb(v_adjustment)-'delta')||jsonb_build_object('delta_minor',(v_adjustment.delta*100)::bigint),'restore');
      end loop;
      v_imported := v_imported+1;
    end loop;
  end if;
  return jsonb_build_object('missing',v_missing,'unchanged',v_same,'conflicts',v_conflicts,
    'unavailable',v_unavailable,'restored',v_imported,'preview',v_token);
end;
$$;

create or replace function public.shopping_trip_backup_rows(p_household uuid,p_ids uuid[] default null)
returns table(id uuid,data jsonb) language sql stable set search_path='' set timezone='UTC' as $$
  select s.id,jsonb_build_object(
    'session',public.shopping_trip_recovery_projection(to_jsonb(s)),
    'expense',case when e.id is not null then to_jsonb(e)||jsonb_build_object('amount',e.amount::text) end,
    'receipt',case when r.id is not null then to_jsonb(r)||jsonb_build_object('total',r.total::text) end,
    'lines',coalesce((select jsonb_agg(to_jsonb(i)||jsonb_build_object('quantity',i.quantity::text,'line_total',i.line_total::text) order by i.line_number)
      from public.receipt_items i where i.household_id=e.household_id and i.receipt_id=r.id),'[]'::jsonb),
    'prices',coalesce((select jsonb_agg(to_jsonb(p)||jsonb_build_object('package_size',p.package_size::text) order by p.line_number)
      from public.product_price_history p where p.household_id=e.household_id and p.receipt_id=r.id),'[]'::jsonb),
    'corrections',coalesce((select jsonb_agg(to_jsonb(c) order by c.revision)
      from public.receipt_metadata_corrections c where c.household_id=e.household_id and c.receipt_id=r.id),'[]'::jsonb),
    'adjustments',coalesce((select jsonb_agg(to_jsonb(a)||jsonb_build_object('delta',a.delta::text) order by a.id)
      from public.expense_adjustments a where a.household_id=e.household_id and a.expense_id=e.id),'[]'::jsonb)) || coalesce((select jsonb_build_object('discounts',jsonb_agg(to_jsonb(d)
      ||jsonb_build_object('amount',d.amount::text) order by d.revision)) from public.receipt_discount_records d
      where d.household_id=e.household_id and d.receipt_id=r.id having count(*)>0),'{}'::jsonb)
  from public.shopping_sessions s
  left join public.expenses e on e.household_id=s.household_id and e.shopping_session_id=s.id
  left join public.receipts r on r.household_id=e.household_id and r.id=e.receipt_id
  where s.household_id=p_household and s.status='completed' and s.ended_at is not null
    and (p_ids is null or s.id=any(p_ids))
$$;

create or replace function public.export_household_trip_backup(p_household uuid)
returns jsonb language plpgsql security definer set search_path='' set timezone='UTC' as $$
declare v_body jsonb; v_key bytea; v_total bigint;
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'trip backup owner required' using errcode='42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('finance:'||p_household::text,0));
  perform 1 from public.household_members where household_id=p_household and user_id=auth.uid() and role='owner' for share;
  if not found then raise exception 'trip backup owner required' using errcode='42501'; end if;
  select secret into strict v_key from public.task_backup_signing_key;
  select coalesce(sum(1+case when data->'expense'='null'::jsonb then 0 else 1 end
    +case when data->'receipt'='null'::jsonb then 0 else 1 end
    +jsonb_array_length(data->'lines')+jsonb_array_length(data->'prices')
    +jsonb_array_length(data->'corrections')+jsonb_array_length(data->'adjustments')+coalesce(jsonb_array_length(data->'discounts'),0)),0),
    jsonb_build_object('format','talabat-household-trips','version',1,'household_id',p_household,
      'created_at',statement_timestamp(),'replay_stamp',public.receipt_purchase_backup_stamp(p_household,v_key),
      'trips',coalesce(jsonb_agg(data order by id),'[]'::jsonb))
    into v_total,v_body from (select * from public.shopping_trip_backup_rows(p_household) limit 501) r;
  if v_total>500 then raise exception 'trip backup exceeds supported limit' using errcode='22023'; end if;
  if octet_length(v_body::text)>1000000 then raise exception 'trip backup exceeds supported limit' using errcode='22023'; end if;
  return v_body||jsonb_build_object('signature',encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex'));
end;
$$;

create or replace function public.restore_household_trip_backup(p_household uuid,p_backup jsonb,p_preview text default null)
returns jsonb language plpgsql security definer set search_path = '' set timezone = 'UTC' set jit = off as $$
declare
  v_actor uuid := auth.uid(); v_body jsonb := p_backup-'signature'; v_key bytea;
  v_signature text; v_token text; v_replay_matches boolean;
  v_missing int; v_same int; v_conflicts int; v_unavailable int; v_state jsonb;
  v_expense public.expenses; v_receipt public.receipts; v_adjustment public.expense_adjustments;
  v_session public.shopping_sessions; v_archive jsonb; v_latest public.receipt_metadata_corrections; v_imported int := 0;
begin
  if v_actor is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'trip backup owner required' using errcode='42501';
  end if;
  if jsonb_typeof(p_backup) is distinct from 'object' or octet_length(p_backup::text)>1000100
    or p_backup->>'format' is distinct from 'talabat-household-trips'
    or p_backup->'version' is distinct from '1'::jsonb
    or p_backup->>'household_id' is distinct from p_household::text
    or jsonb_typeof(p_backup->'trips') is distinct from 'array'
    or coalesce(p_backup->>'signature','') !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid or wrong-household trip backup' using errcode='22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  v_signature := encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex');
  if v_signature is distinct from p_backup->>'signature' then
    raise exception 'trip backup integrity check failed' using errcode='22023';
  end if;
  -- Take both ordinary write locks before checking for receipt-to-stock links.
  perform pg_advisory_xact_lock(hashtextextended('finance:' || p_household::text,0));
  perform pg_advisory_xact_lock(hashtextextended('inventory:' || p_household::text,0));
  perform 1 from public.household_members where household_id=p_household and user_id=v_actor and role='owner' for share;
  if not found then raise exception 'trip backup owner required' using errcode='42501'; end if;
  v_replay_matches := public.receipt_purchase_backup_stamp(p_household,v_key) is not distinct from v_body->>'replay_stamp';

  perform 1 from public.shopping_lists l where l.household_id=p_household and exists(
    select 1 from jsonb_array_elements(v_body->'trips') a where l.id=(a#>>'{session,list_id}')::uuid)
    order by l.id for key share;
  perform 1 from public.shopping_sessions t where t.household_id=p_household and exists(
    select 1 from jsonb_array_elements(v_body->'trips') a where t.id=(a#>>'{session,id}')::uuid)
    order by t.id for share;
  perform 1 from public.shopping_recovery_marks m where m.household_id=p_household and m.kind='trip' and exists(
    select 1 from jsonb_array_elements(v_body->'trips') a where m.id=(a#>>'{session,id}')::uuid)
    order by m.id for update;


  with source as (
    select a.data,(a.data#>>'{session,id}')::uuid id,(a.data#>>'{session,list_id}')::uuid list_id,
      (a.data#>>'{session,receipt_id}')::uuid receipt_id,(a.data#>>'{expense,id}')::uuid expense_id,
      (a.data#>>'{expense,purchase_key}')::uuid purchase_key
    from jsonb_array_elements(v_body->'trips') a(data)
  ), classified as (
    select a.id,live.data=a.data identical,
      live.data live_row,t.id is not null session_exists,r.id is not null receipt_exists,
      competing.id competing_id,
      (t.id is null or (t.household_id=p_household and (live.data->'session')=(a.data->'session') and a.expense_id is not null))
        and r.id is null and competing.id is null missing,
      (a.data#>>'{session,status}' is distinct from 'completed' or a.data#>>'{session,ended_at}' is null
        or m.digest is distinct from extensions.digest(convert_to((a.data->'session')::text,'UTF8'),'sha256')
        or (a.list_id is not null and not exists(select 1 from public.shopping_lists l where l.household_id=p_household and l.id=a.list_id))
        or ((a.data#>>'{expense,receipt_id}')::uuid is distinct from a.receipt_id)
        or ((a.data#>>'{receipt,id}')::uuid is distinct from a.receipt_id)
        or (a.expense_id is not null and (a.data#>>'{expense,shopping_session_id}')::uuid is distinct from a.id)
        or (a.expense_id is not null and (not v_replay_matches or not exists(select 1 from public.finance_operations op
          where op.household_id=p_household and op.kind='reconcile_purchase' and op.result_id=a.expense_id
            and op.request->>'session'=a.id::text)))
        or (a.expense_id is null and exists(select 1 from public.finance_operations op
          where op.household_id=p_household and op.kind='reconcile_purchase' and op.request->>'session'=a.id::text))
        or (a.receipt_id is not null and (exists(select 1 from public.inventory_receipt_imports i where i.household_id=p_household and i.receipt_id=a.receipt_id)
          or exists(select 1 from public.inventory_operations i where i.household_id=p_household and i.kind='import_receipt_line_stock' and i.request->>'receipt'=a.receipt_id::text)
          or exists(select 1 from public.shopping_sessions i where i.household_id=p_household and i.receipt_id=a.receipt_id and i.id<>a.id)))
        or exists(select 1 from public.expense_adjustments j where j.id in (
          select (data->>'id')::uuid from jsonb_array_elements(a.data->'adjustments') j(data)))
        or exists(select 1 from unnest(array[a.data#>>'{session,started_by}',a.data#>>'{expense,created_by}',a.data#>>'{receipt,created_by}']
          || array(select data->>'created_by' from jsonb_array_elements(a.data->'adjustments') j(data))
          || array(select data->>'created_by' from jsonb_array_elements(a.data->'corrections') j(data))
          || array(select data->>'recorded_by' from jsonb_array_elements(a.data->'discounts') j(data))) u(id)
          where u.id is not null and not exists(select 1 from auth.users h where h.id=u.id::uuid))
      ) unavailable
    from source a left join public.shopping_trip_backup_rows(p_household,array(select id from source)) live on live.id=a.id
      left join public.shopping_sessions t on t.id=a.id
      left join public.shopping_recovery_marks m on m.household_id=p_household and m.kind='trip' and m.id=a.id
      left join public.receipts r on r.id=a.receipt_id
      left join lateral(select e.id from public.expenses e where e.id=a.expense_id or (e.household_id=p_household and (
        e.shopping_session_id=a.id or e.purchase_key=a.purchase_key or e.receipt_id=a.receipt_id)) order by e.id limit 1) competing on true
  ) select count(*) filter(where missing and identical is not true),count(*) filter(where identical),
    count(*) filter(where not missing and identical is not true),count(*) filter(where missing and identical is not true and unavailable),
    coalesce(jsonb_agg(jsonb_build_array(id,live_row,session_exists,receipt_exists,competing_id,unavailable) order by id),'[]'::jsonb)
    into v_missing,v_same,v_conflicts,v_unavailable,v_state from classified;

  v_token := encode(extensions.hmac(convert_to(jsonb_build_array(v_actor,p_household,'trips',v_signature,v_state)::text,'UTF8'),v_key,'sha256'),'hex');
  if p_preview is not null then
    if p_preview is distinct from v_token then raise exception 'trip restore preview changed' using errcode='40001'; end if;
    if v_conflicts>0 or v_unavailable>0 then raise exception 'trip restore has conflicts or missing references' using errcode='22023'; end if;
    for v_archive in select data from jsonb_array_elements(v_body->'trips') a(data)
    loop
      v_session := jsonb_populate_record(null::public.shopping_sessions,v_archive->'session');
      if exists(select 1 from public.shopping_trip_backup_rows(p_household,array[v_session.id]) r where r.data=v_archive) then continue; end if;
      v_expense := jsonb_populate_record(null::public.expenses,nullif(v_archive->'expense','null'::jsonb));
      v_receipt := jsonb_populate_record(null::public.receipts,nullif(v_archive->'receipt','null'::jsonb));
      if v_receipt.id is not null then
      insert into public.receipts(id,household_id,store,purchased_on,currency,total,created_by,created_at)
        values(v_receipt.id,p_household,v_receipt.store,v_receipt.purchased_on,v_receipt.currency,v_receipt.total,v_receipt.created_by,v_receipt.created_at);
      insert into public.receipt_items(household_id,receipt_id,line_number,name,quantity,line_total)
        select p_household,v_receipt.id,a.line_number,a.name,a.quantity,a.line_total
        from jsonb_populate_recordset(null::public.receipt_items,v_archive->'lines') a;
      insert into public.product_price_history(household_id,receipt_id,line_number,product_id,product_name,brand,package_size,package_unit,created_at)
        select p_household,v_receipt.id,a.line_number,a.product_id,a.product_name,a.brand,a.package_size,a.package_unit,a.created_at
        from jsonb_populate_recordset(null::public.product_price_history,v_archive->'prices') a;
      insert into public.receipt_metadata_corrections(household_id,receipt_id,revision,store,receipt_date,reason,created_by,created_at)
        select p_household,v_receipt.id,a.revision,a.store,a.receipt_date,a.reason,a.created_by,a.created_at
        from jsonb_populate_recordset(null::public.receipt_metadata_corrections,v_archive->'corrections') a;
      insert into public.receipt_discount_records(household_id,receipt_id,revision,amount,recorded_by,recorded_at)
        select p_household,v_receipt.id,d.revision,d.amount,d.recorded_by,d.recorded_at
        from jsonb_populate_recordset(null::public.receipt_discount_records,v_archive->'discounts') d;
      select a.* into v_latest from jsonb_populate_recordset(null::public.receipt_metadata_corrections,v_archive->'corrections') a
        order by a.revision desc limit 1;
      insert into public.finance_changes(household_id,entity,record_id,payload,origin)
        values(p_household,'receipt',v_receipt.id,(to_jsonb(v_receipt)-'total')||jsonb_build_object(
          'total_minor',(v_receipt.total*100)::bigint,'original_store',v_receipt.store,
          'store',case when v_latest.revision is null then v_receipt.store else v_latest.store end,
          'metadata_revision',coalesce(v_latest.revision,0),'receipt_date',coalesce(v_latest.receipt_date,v_receipt.purchased_on),
          'corrections',v_archive->'corrections','items',coalesce((select jsonb_agg((to_jsonb(a)-array['line_total','quantity'])
            ||jsonb_build_object('total_minor',(a.line_total*100)::bigint,'quantity',a.quantity::text,
            'price_recorded',exists(select 1 from public.product_price_history h where h.household_id=p_household
              and h.receipt_id=v_receipt.id and h.line_number=a.line_number)) order by a.line_number)
            from public.receipt_items a where a.household_id=p_household and a.receipt_id=v_receipt.id),'[]'::jsonb)),'restore');
      end if;
      if not exists(select 1 from public.shopping_sessions t where t.household_id=p_household and t.id=v_session.id) then
        insert into public.shopping_sessions(household_id,id,list_id,store,trip_budget,status,actual_total,
          receipt_id,started_by,started_at,ended_at,created_at,updated_at)
          values(p_household,v_session.id,v_session.list_id,v_session.store,v_session.trip_budget,v_session.status,
            v_session.actual_total,v_session.receipt_id,v_session.started_by,v_session.started_at,v_session.ended_at,
            v_session.created_at,v_session.updated_at);
      end if;
      if v_expense.id is not null then
      insert into public.expenses(id,household_id,purchase_key,receipt_id,shopping_session_id,label,category,purchased_on,currency,amount,created_by,created_at)
        values(v_expense.id,p_household,v_expense.purchase_key,v_receipt.id,v_session.id,v_expense.label,v_expense.category,
          v_expense.purchased_on,v_expense.currency,v_expense.amount,v_expense.created_by,v_expense.created_at);
      insert into public.finance_changes(household_id,entity,record_id,payload,origin)
        values(p_household,'expense',v_expense.id,(to_jsonb(v_expense)-'amount')||jsonb_build_object('amount_minor',(v_expense.amount*100)::bigint),'restore');
      for v_adjustment in insert into public.expense_adjustments(id,household_id,expense_id,kind,delta,reason,created_by,created_at)
        select a.id,p_household,v_expense.id,a.kind,a.delta,a.reason,a.created_by,a.created_at
        from jsonb_populate_recordset(null::public.expense_adjustments,v_archive->'adjustments') a returning *
      loop
        insert into public.finance_changes(household_id,entity,record_id,payload,origin)
          values(p_household,'adjustment',v_adjustment.id,(to_jsonb(v_adjustment)-'delta')||jsonb_build_object('delta_minor',(v_adjustment.delta*100)::bigint),'restore');
      end loop;
      end if;
      v_imported := v_imported+1;
    end loop;
  end if;
  return jsonb_build_object('missing',v_missing,'unchanged',v_same,'conflicts',v_conflicts,
    'unavailable',v_unavailable,'restored',v_imported,'preview',v_token);
end;
$$;
