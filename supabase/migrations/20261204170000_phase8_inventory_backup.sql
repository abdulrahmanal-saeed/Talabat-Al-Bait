-- Consistent, signed snapshot of confirmed stock and its provenance. No device
-- queue or feed cursors. Decimal values are strings in the transport format.
create function public.inventory_backup_items(p_household uuid)
returns table (id uuid, data jsonb)
language sql stable set search_path = '' set timezone = 'UTC' as $$
  select i.id,to_jsonb(i) || jsonb_build_object('low_stock_threshold',i.low_stock_threshold::text)
  from public.inventory_items i where i.household_id=p_household
$$;

create function public.inventory_backup_batches(p_household uuid, p_ids uuid[] default null)
returns table (id uuid, data jsonb)
language sql stable set search_path = '' set timezone = 'UTC' as $$
  select b.id, jsonb_build_object(
    'batch',to_jsonb(b) || jsonb_build_object('quantity',b.quantity::text),
    'movements',coalesce((select jsonb_agg(
      (to_jsonb(t)-'id') || jsonb_build_object('quantity_delta',t.quantity_delta::text)
      order by t.id) from public.inventory_transactions t
      where t.household_id=p_household and t.batch_id=b.id),'[]'::jsonb),
    'sources',coalesce((select jsonb_agg(to_jsonb(s) order by s.receipt_id,s.line_number)
      from public.inventory_receipt_imports s
      where s.household_id=p_household and s.batch_id=b.id),'[]'::jsonb))
  from public.inventory_batches b
  where b.household_id=p_household and (p_ids is null or b.id=any(p_ids))
$$;

-- Bind recovery to the unchanged private replay state without exposing
-- operation IDs, command bodies, or decisions from pending devices.
create function public.inventory_backup_replay_stamp(p_household uuid,p_key bytea)
returns text language sql stable set search_path = '' as $$
  select encode(extensions.hmac(convert_to(coalesce(string_agg(
    encode(extensions.digest(convert_to(to_jsonb(op)::text,'UTF8'),'sha256'),'hex'), ''
    order by op.actor_id,op.operation_id),''),'UTF8'),p_key,'sha256'),'hex')
  from public.inventory_operations op where op.household_id=p_household
$$;

revoke all on function public.inventory_backup_items(uuid), public.inventory_backup_batches(uuid,uuid[]),
  public.inventory_backup_replay_stamp(uuid,bytea) from public, anon, authenticated, service_role;

create function public.export_household_inventory_backup(p_household uuid)
returns jsonb language plpgsql security definer set search_path = '' set timezone = 'UTC' as $$
declare
  v_body jsonb;
  v_key bytea;
  v_total bigint;
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'inventory backup owner required' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('inventory:' || p_household::text, 0));
  perform 1 from public.household_members where household_id=p_household
    and user_id=auth.uid() and role='owner' for share;
  if not found then raise exception 'inventory backup owner required' using errcode = '42501'; end if;
  select (select count(*) from public.inventory_items where household_id=p_household)
    + (select count(*) from public.inventory_batches where household_id=p_household)
    + (select count(*) from public.inventory_transactions where household_id=p_household)
    + (select count(*) from public.inventory_receipt_imports where household_id=p_household)
    into v_total;
  if v_total > 500 then
    raise exception 'inventory backup exceeds supported limit' using errcode = '22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  select jsonb_build_object('format','talabat-household-inventory','version',1,
    'household_id',p_household,'created_at',statement_timestamp(),
    'items',coalesce((select jsonb_agg(data order by id) from public.inventory_backup_items(p_household)),'[]'::jsonb),
    'replay_stamp',public.inventory_backup_replay_stamp(p_household,v_key),
    'batches',coalesce((select jsonb_agg(data order by id) from public.inventory_backup_batches(p_household)),'[]'::jsonb))
    into v_body;
  if octet_length(v_body::text) > 1000000 then
    raise exception 'inventory backup exceeds supported limit' using errcode = '22023';
  end if;
  return v_body || jsonb_build_object('signature', encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex'));
end;
$$;
revoke all on function public.export_household_inventory_backup(uuid) from public, anon;
grant execute on function public.export_household_inventory_backup(uuid) to authenticated;

create function public.restore_household_inventory_backup(p_household uuid, p_backup jsonb, p_preview text default null)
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
  v_item public.inventory_items;
  v_stock public.inventory_batches;
  v_archive jsonb;
  v_item_count int := 0;
  v_batch_count int := 0;
  v_replay_matches boolean;
begin
  if v_actor is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'inventory backup owner required' using errcode = '42501';
  end if;
  if jsonb_typeof(p_backup) is distinct from 'object' or octet_length(p_backup::text)>1000100
    or p_backup->>'format' is distinct from 'talabat-household-inventory'
    or p_backup->'version' is distinct from '1'::jsonb
    or p_backup->>'household_id' is distinct from p_household::text
    or jsonb_typeof(p_backup->'items') is distinct from 'array'
    or jsonb_typeof(p_backup->'batches') is distinct from 'array'
    or coalesce(p_backup->>'signature','') !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid or wrong-household inventory backup' using errcode='22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  v_signature := encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex');
  if v_signature is distinct from p_backup->>'signature' then
    raise exception 'inventory backup integrity check failed' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('inventory:' || p_household::text,0));
  perform 1 from public.household_members where household_id=p_household and user_id=v_actor and role='owner' for share;
  if not found then raise exception 'inventory backup owner required' using errcode='42501'; end if;

  v_replay_matches := public.inventory_backup_replay_stamp(p_household,v_key) is not distinct from v_body->>'replay_stamp';

  -- Ordinary stock commands share the household lock. Lock referenced receipt
  -- lines too, so that a validated source cannot be removed during a restore.
  perform 1 from public.receipt_items r where r.household_id=p_household and exists (
    select 1 from jsonb_array_elements(v_body->'batches') b(data)
      cross join lateral jsonb_populate_recordset(null::public.inventory_receipt_imports,b.data->'sources') s
    where s.receipt_id=r.receipt_id and s.line_number=r.line_number
  ) order by r.receipt_id,r.line_number for key share;

  with source_items as (
    select data,(data->>'id')::uuid id,lower(btrim(data->>'name')) normalized_name,
      (data->>'created_by')::uuid created_by from jsonb_array_elements(v_body->'items') a(data)
  ), source_batches as (
    select data,(data#>>'{batch,id}')::uuid id,(data#>>'{batch,item_id}')::uuid item_id,
      (data#>>'{batch,added_by}')::uuid added_by,(data#>>'{batch,quantity}')::numeric quantity
    from jsonb_array_elements(v_body->'batches') b(data)
  ), classified as (
    select 'item' kind,a.id,t.data current_row,t.data=a.data identical,
      (select i.id from public.inventory_items i where i.household_id=p_household
        and i.id<>a.id and lower(btrim(i.name))=a.normalized_name) collision,
      not v_replay_matches or (a.created_by is not null
        and not exists(select 1 from auth.users u where u.id=a.created_by)) unavailable
    from source_items a left join public.inventory_backup_items(p_household) t on t.id=a.id
    union all
    select 'batch',a.id,t.data,t.data=a.data,
      (select s.batch_id from jsonb_populate_recordset(null::public.inventory_receipt_imports,a.data->'sources') src
        join public.inventory_receipt_imports s on s.household_id=p_household
          and s.receipt_id=src.receipt_id and s.line_number=src.line_number and s.batch_id<>a.id
        order by s.batch_id limit 1),
      not v_replay_matches
      or not exists(select 1 from source_items i where i.id=a.item_id)
      or (a.added_by is not null and not exists(select 1 from auth.users u where u.id=a.added_by))
      or (select sum(m.quantity_delta) from jsonb_populate_recordset(null::public.inventory_transactions,a.data->'movements') m)
        is distinct from a.quantity
      or exists (
        select 1 from jsonb_populate_recordset(null::public.inventory_transactions,a.data->'movements') m
        where m.actor_id is null or not exists (
          select 1 from public.inventory_operations op where op.household_id=p_household
            and op.actor_id=m.actor_id and op.operation_id=m.operation_id
            and case m.kind
              when 'add' then op.kind='add_inventory_batch' and op.result_id=a.id
              when 'consume' then op.kind='consume_inventory' and op.result_id=a.item_id
              when 'discard' then op.kind='discard_inventory_batch' and op.result_id=a.id
              when 'correct' then op.kind='correct_inventory_batch' and op.result_id=a.id
              else false end
        ))
      or exists (
        select 1 from jsonb_populate_recordset(null::public.inventory_receipt_imports,a.data->'sources') src
        where not exists(select 1 from public.receipt_items r where r.household_id=p_household
          and r.receipt_id=src.receipt_id and r.line_number=src.line_number)
        or not exists(select 1 from public.expenses e where e.household_id=p_household and e.receipt_id=src.receipt_id)
      )
    from source_batches a left join public.inventory_backup_batches(p_household,
      array(select id from source_batches)) t on t.id=a.id
  ) select count(*) filter(where current_row is null and collision is null),count(*) filter(where identical),
    count(*) filter(where collision is not null or (current_row is not null and identical is not true)),
    count(*) filter(where current_row is null and collision is null and unavailable),
    coalesce(jsonb_agg(jsonb_build_array(kind,id,current_row,collision,unavailable) order by kind,id),'[]'::jsonb)
    into v_missing,v_same,v_conflicts,v_unavailable,v_state from classified;
  v_token := encode(extensions.hmac(convert_to(jsonb_build_array(v_actor,p_household,'inventory',v_signature,v_state)::text,'UTF8'),v_key,'sha256'),'hex');
  if p_preview is not null then
    if p_preview is distinct from v_token then
      raise exception 'inventory restore preview changed' using errcode='40001';
    end if;
    if v_conflicts>0 or v_unavailable>0 then
      raise exception 'inventory restore has conflicts or missing references' using errcode='22023';
    end if;
    for v_item in insert into public.inventory_items
      (id,household_id,name,category,unit,created_by,created_at,updated_at,
        low_stock_threshold,storage_place,custom_place,stock_note)
      select i.id,p_household,i.name,i.category,i.unit,i.created_by,i.created_at,i.updated_at,
        i.low_stock_threshold,i.storage_place,i.custom_place,i.stock_note
      from jsonb_populate_recordset(null::public.inventory_items,v_body->'items') i
      where not exists(select 1 from public.inventory_items t where t.household_id=p_household and t.id=i.id)
      returning *
    loop
      perform public.inventory_emit(p_household,'item',v_item.id,to_jsonb(v_item));
      v_item_count := v_item_count+1;
    end loop;
    for v_archive in select data from jsonb_array_elements(v_body->'batches') b(data)
    loop
      v_stock := jsonb_populate_record(null::public.inventory_batches,v_archive->'batch');
      if exists(select 1 from public.inventory_batches t where t.household_id=p_household and t.id=v_stock.id) then
        continue;
      end if;
      insert into public.inventory_batches
        (id,household_id,item_id,quantity,expires_on,added_by,added_at,depleted_at,revision)
        values(v_stock.id,p_household,v_stock.item_id,v_stock.quantity,v_stock.expires_on,v_stock.added_by,
          v_stock.added_at,v_stock.depleted_at,v_stock.revision);
      insert into public.inventory_transactions
        (household_id,batch_id,actor_id,operation_id,kind,quantity_delta,previous_expiry,resulting_expiry,reason,recorded_at)
        select p_household,v_stock.id,m.actor_id,m.operation_id,m.kind,m.quantity_delta,m.previous_expiry,m.resulting_expiry,m.reason,m.recorded_at
        from jsonb_array_elements(v_archive->'movements') with ordinality a(data,ordinality)
          cross join lateral jsonb_populate_record(null::public.inventory_transactions,a.data) m
        order by a.ordinality;
      insert into public.inventory_receipt_imports(household_id,receipt_id,line_number,batch_id)
        select p_household,s.receipt_id,s.line_number,v_stock.id
        from jsonb_populate_recordset(null::public.inventory_receipt_imports,v_archive->'sources') s;
      perform public.inventory_emit(p_household,'batch',v_stock.id,
        to_jsonb(v_stock) || jsonb_build_object('quantity',v_stock.quantity::text));
      v_batch_count := v_batch_count+1;
    end loop;
  end if;
  return jsonb_build_object('missing',v_missing,'unchanged',v_same,'conflicts',v_conflicts,
    'unavailable',v_unavailable,'restored',v_item_count+v_batch_count,'preview',v_token);
end;
$$;
revoke all on function public.restore_household_inventory_backup(uuid,jsonb,text) from public, anon;
grant execute on function public.restore_household_inventory_backup(uuid,jsonb,text) to authenticated;

-- A recovered movement receives a new internal ID. Keep the visible history
-- ordered by the actual recorded time, not its restoration time.
create or replace function public.inventory_item_movements(
  p_household uuid, p_item uuid, p_limit int default 50
) returns table(recorded_at timestamptz, kind text, quantity_delta text,
  reason text, previous_expiry date, resulting_expiry date)
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null or not public.is_household_member(p_household) then
    raise exception 'inventory household access denied' using errcode = '42501';
  end if;
  if p_limit is null or p_limit not between 1 and 200 then
    raise exception 'invalid movement limit' using errcode = '22023';
  end if;
  return query
    select t.recorded_at, t.kind, t.quantity_delta::text, t.reason,
      t.previous_expiry, t.resulting_expiry
    from public.inventory_transactions t
    join public.inventory_batches b
      on b.household_id = t.household_id and b.id = t.batch_id
    where t.household_id = p_household and b.item_id = p_item
    order by t.recorded_at desc,t.id desc
    limit p_limit;
end;
$$;
