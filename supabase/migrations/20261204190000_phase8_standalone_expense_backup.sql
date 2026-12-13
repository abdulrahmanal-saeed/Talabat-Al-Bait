-- Recovery only checks the preserved paired audit and replay entries.
create index finance_changes_adjustment_expense on public.finance_changes(household_id,(payload->>'expense_id'),record_id)
  where entity='adjustment' and origin='normal';
create index finance_operations_recovery_result on public.finance_operations(household_id,kind,result_id);
create index finance_operations_adjustment_expense on public.finance_operations(household_id,(request->>'expense'),result_id)
  where kind='record_expense_adjustment';

-- Standalone expenses only. Keep receipt-linked or trip-linked purchases out
-- until their entire set of dependencies can be recovered atomically.
create function public.standalone_expense_backup_rows(p_household uuid,p_ids uuid[] default null)
returns table(id uuid,data jsonb) language sql stable set search_path = '' set timezone = 'UTC' as $$
  select e.id,jsonb_build_object(
    'expense',to_jsonb(e)||jsonb_build_object('amount',e.amount::text),
    'adjustments',coalesce((select jsonb_agg(to_jsonb(a)||jsonb_build_object('delta',a.delta::text) order by a.id)
      from public.expense_adjustments a where a.household_id=e.household_id and a.expense_id=e.id),'[]'::jsonb))
  from public.expenses e where e.household_id=p_household and (p_ids is null or e.id=any(p_ids))
    and e.receipt_id is null and e.shopping_session_id is null
$$;
revoke all on function public.standalone_expense_backup_rows(uuid,uuid[]) from public, anon, authenticated, service_role;

create function public.export_household_expense_backup(p_household uuid)
returns jsonb language plpgsql security definer set search_path = '' set timezone = 'UTC' as $$
declare
  v_body jsonb;
  v_key bytea;
  v_total bigint;
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'expense backup owner required' using errcode='42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('finance:' || p_household::text,0));
  perform 1 from public.household_members where household_id=p_household and user_id=auth.uid() and role='owner' for share;
  if not found then raise exception 'expense backup owner required' using errcode='42501'; end if;
  select count(e.id)+coalesce(sum((select count(*) from public.expense_adjustments a
    where a.household_id=e.household_id and a.expense_id=e.id)),0)
  into v_total from public.expenses e where e.household_id=p_household and e.receipt_id is null and e.shopping_session_id is null;
  if v_total>500 then raise exception 'expense backup exceeds supported limit' using errcode='22023'; end if;
  select jsonb_build_object('format','talabat-household-expenses','version',1,
    'household_id',p_household,'created_at',statement_timestamp(),
    'expenses',coalesce(jsonb_agg(data order by id),'[]'::jsonb))
    into v_body from public.standalone_expense_backup_rows(p_household);
  if octet_length(v_body::text)>1000000 then raise exception 'expense backup exceeds supported limit' using errcode='22023'; end if;
  select secret into strict v_key from public.task_backup_signing_key;
  return v_body||jsonb_build_object('signature',encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex'));
end;
$$;
revoke all on function public.export_household_expense_backup(uuid) from public, anon;
grant execute on function public.export_household_expense_backup(uuid) to authenticated;

create function public.restore_household_expense_backup(p_household uuid,p_backup jsonb,p_preview text default null)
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
  v_row public.expenses;
  v_adjustment public.expense_adjustments;
  v_archive jsonb;
  v_imported int := 0;
begin
  if v_actor is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'expense backup owner required' using errcode='42501';
  end if;
  if jsonb_typeof(p_backup) is distinct from 'object' or octet_length(p_backup::text)>1000100
    or p_backup->>'format' is distinct from 'talabat-household-expenses'
    or p_backup->'version' is distinct from '1'::jsonb
    or p_backup->>'household_id' is distinct from p_household::text
    or jsonb_typeof(p_backup->'expenses') is distinct from 'array'
    or coalesce(p_backup->>'signature','') !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid or wrong-household expense backup' using errcode='22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  v_signature := encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex');
  if v_signature is distinct from p_backup->>'signature' then
    raise exception 'expense backup integrity check failed' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('finance:' || p_household::text,0));
  perform 1 from public.household_members where household_id=p_household and user_id=v_actor and role='owner' for share;
  if not found then raise exception 'expense backup owner required' using errcode='42501'; end if;

  -- Require both original replay guards and exact latest ordinary finance
  -- projections. Never import an older amount, a subset of adjustments, or
  -- a row that was linked to a shopping trip or receipt since the backup.
  with source as (
    select a.data,e.* from jsonb_array_elements(v_body->'expenses') a(data)
    cross join lateral jsonb_populate_record(null::public.expenses,a.data->'expense') e
  ), classified as (
    select a.id,(t.id is null and competing.id is null) missing,l.data=a.data identical,
      case when t.id is not null then coalesce(l.data,jsonb_build_object('occupied',true)) end current_row,
      competing.id competing_id,
      t.id is null and competing.id is null and (
        a.receipt_id is not null or a.shopping_session_id is not null
        or (a.created_by is not null and not exists(select 1 from auth.users u where u.id=a.created_by))
        or not exists(select 1 from public.finance_operations f where f.household_id=p_household and f.result_id=a.id and f.kind='reconcile_purchase' and f.actor_id=a.created_by)
        or not exists(
          select 1 from public.finance_changes c where c.id=(select max(last.id) from public.finance_changes last
            where last.household_id=p_household and last.entity='expense' and last.record_id=a.id and last.origin='normal')
          and (c.payload->>'created_at')::timestamptz=a.created_at
          and c.payload-'created_at'=((a.data->'expense')-array['created_at','amount'])||jsonb_build_object('amount_minor',(a.amount*100)::bigint)
        )
        or exists(select 1 from jsonb_populate_recordset(null::public.expense_adjustments,a.data->'adjustments') adj
          where (adj.created_by is not null and not exists(select 1 from auth.users u where u.id=adj.created_by))
            or exists(select 1 from public.expense_adjustments existing where existing.id=adj.id)
            or not exists(select 1 from public.finance_operations f where f.household_id=p_household
              and f.result_id=adj.id and f.kind='record_expense_adjustment' and f.actor_id=adj.created_by)
            or not exists(select 1 from public.finance_changes c where c.household_id=p_household
              and c.entity='adjustment' and c.record_id=adj.id and c.origin='normal'
              and (c.payload->>'created_at')::timestamptz=adj.created_at
              and c.payload-'created_at'=(to_jsonb(adj)-array['created_at','delta'])||jsonb_build_object('delta_minor',(adj.delta*100)::bigint)))
        or exists(select 1 from public.finance_changes c where c.household_id=p_household
          and c.entity='adjustment' and c.origin='normal' and c.payload->>'expense_id'=a.id::text
          and not exists(select 1 from jsonb_array_elements(a.data->'adjustments') adj where adj->>'id'=c.record_id::text))
        or exists(select 1 from public.finance_operations f where f.household_id=p_household
          and f.kind='record_expense_adjustment' and f.request->>'expense'=a.id::text
          and not exists(select 1 from jsonb_array_elements(a.data->'adjustments') adj where adj->>'id'=f.result_id::text))
        or exists(select 1 from public.finance_operations f where f.household_id=p_household
          and f.kind='reconcile_purchase' and f.result_id=a.id
          and (nullif(f.request->'receipt','null'::jsonb) is not null
            or nullif(f.request->'session','null'::jsonb) is not null))
        or a.amount+coalesce((select sum(adj.delta) from jsonb_populate_recordset(null::public.expense_adjustments,a.data->'adjustments') adj),0)
          not between 0 and 999999999999.99
      ) unavailable
    from source a left join public.expenses t on t.id=a.id
    left join public.standalone_expense_backup_rows(p_household,array(select id from source)) l on l.id=a.id
    left join public.expenses competing on competing.household_id=p_household and competing.purchase_key=a.purchase_key and competing.id<>a.id
  ) select count(*) filter(where missing),count(*) filter(where identical),
    count(*) filter(where not missing and identical is not true),count(*) filter(where unavailable),
    coalesce(jsonb_agg(jsonb_build_array(id,current_row,competing_id,unavailable) order by id),'[]'::jsonb)
    into v_missing,v_same,v_conflicts,v_unavailable,v_state from classified;
  v_token := encode(extensions.hmac(convert_to(jsonb_build_array(v_actor,p_household,'expenses',v_signature,v_state)::text,'UTF8'),v_key,'sha256'),'hex');
  if p_preview is not null then
    if p_preview is distinct from v_token then raise exception 'expense restore preview changed' using errcode='40001'; end if;
    if v_conflicts>0 or v_unavailable>0 then raise exception 'expense restore has conflicts or missing references' using errcode='22023'; end if;
    for v_archive in select data from jsonb_array_elements(v_body->'expenses') a(data)
    loop
      v_row := jsonb_populate_record(null::public.expenses,v_archive->'expense');
      if exists(select 1 from public.expenses e where e.household_id=p_household and e.id=v_row.id) then continue; end if;
      insert into public.expenses(id,household_id,purchase_key,label,category,purchased_on,currency,amount,created_by,created_at)
        values(v_row.id,p_household,v_row.purchase_key,v_row.label,v_row.category,v_row.purchased_on,v_row.currency,v_row.amount,v_row.created_by,v_row.created_at);
      insert into public.finance_changes(household_id,entity,record_id,payload,origin)
        values(p_household,'expense',v_row.id,(to_jsonb(v_row)-'amount')||jsonb_build_object('amount_minor',(v_row.amount*100)::bigint),'restore');
      for v_adjustment in insert into public.expense_adjustments(id,household_id,expense_id,kind,delta,reason,created_by,created_at)
        select a.id,p_household,v_row.id,a.kind,a.delta,a.reason,a.created_by,a.created_at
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
revoke all on function public.restore_household_expense_backup(uuid,jsonb,text) from public, anon;
grant execute on function public.restore_household_expense_backup(uuid,jsonb,text) to authenticated;
