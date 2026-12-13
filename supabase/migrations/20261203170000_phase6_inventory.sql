-- Phase 6 inventory ledger. Batches carry quantities and expiry dates;
-- clients write through checked RPCs and read the household change feed.
create table public.inventory_items (
  id uuid not null,
  household_id uuid not null references public.households(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 120),
  category text check (char_length(category) between 1 and 60),
  unit text not null default 'piece' check (char_length(unit) between 1 and 20),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (household_id, id)
);
-- One inventory item per name per household (case-insensitive, surrounding
-- whitespace ignored), matching the products convention from Phase 3.
create unique index inventory_items_household_lower_name
  on public.inventory_items (household_id, lower(btrim(name)));

create table public.inventory_batches (
  id uuid not null,
  household_id uuid not null,
  item_id uuid not null,
  quantity numeric(12,3) not null,
  expires_on date,
  added_by uuid references auth.users(id) on delete set null,
  added_at timestamptz not null default now(),
  depleted_at timestamptz,
  revision integer not null default 1 check (revision > 0),
  check ((quantity > 0 and depleted_at is null) or (quantity = 0 and depleted_at is not null)),
  check (expires_on is null or expires_on between date '0001-01-01' and date '9999-12-31'),
  primary key (household_id, id),
  foreign key (household_id, item_id)
    references public.inventory_items(household_id, id) on delete cascade
);
create index inventory_batches_expiry
  on public.inventory_batches(household_id, expires_on) where depleted_at is null;

-- Append-only movement ledger. Cached batch balances can be independently
-- reconstructed from this table. The feed is a separate sync projection.
create table public.inventory_transactions (
  id bigint generated always as identity primary key,
  household_id uuid not null,
  batch_id uuid not null,
  actor_id uuid references auth.users(id) on delete set null,
  operation_id uuid not null,
  kind text not null check (kind in ('add','consume','discard','correct')),
  quantity_delta numeric(13,3) not null,
  previous_expiry date,
  resulting_expiry date,
  reason text,
  recorded_at timestamptz not null default now(),
  foreign key (household_id,batch_id)
    references public.inventory_batches(household_id,id) on delete cascade
);
create index inventory_transactions_batch on public.inventory_transactions(household_id,batch_id,id);

create table public.inventory_operations (
  household_id uuid not null references public.households(id) on delete cascade,
  actor_id uuid not null references auth.users(id) on delete cascade,
  operation_id uuid not null,
  kind text not null,
  request jsonb not null,
  result_id uuid not null,
  primary key (household_id, actor_id, operation_id)
);

create table public.inventory_changes (
  id bigint generated always as identity primary key,
  household_id uuid not null references public.households(id) on delete cascade,
  entity text not null check (entity in ('item','batch')),
  record_id uuid not null,
  payload jsonb not null
);
create index inventory_changes_household_cursor on public.inventory_changes(household_id,id);

alter table public.inventory_items enable row level security;
alter table public.inventory_batches enable row level security;
alter table public.inventory_transactions enable row level security;
alter table public.inventory_operations enable row level security;
alter table public.inventory_changes enable row level security;
revoke all on public.inventory_items, public.inventory_batches,
  public.inventory_transactions, public.inventory_operations, public.inventory_changes from public, anon, authenticated;
grant select on public.inventory_changes to authenticated;
create policy inventory_changes_household on public.inventory_changes for select to authenticated
  using (household_id = (select public.current_user_household_id()));

-- Internal helpers run inside the checked RPCs. The household lock serializes
-- stock movements and feed allocation through commit.
create function public.inventory_replay(
  p_household uuid, p_operation uuid, p_kind text, p_request jsonb
) returns uuid language plpgsql set search_path = '' as $$
declare
  actor uuid := auth.uid();
  prior public.inventory_operations;
begin
  if actor is null or p_household is null or not public.is_household_member(p_household) then
    raise exception 'inventory household access denied' using errcode = '42501';
  end if;
  if p_operation is null or p_request is null or octet_length(p_request::text) > 8000 then
    raise exception 'invalid inventory operation' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('inventory:' || p_household::text, 0));
  perform 1 from public.household_members
    where household_id = p_household and user_id = actor for key share;
  if not found then raise exception 'inventory household access denied' using errcode = '42501'; end if;

  select * into prior from public.inventory_operations
    where household_id = p_household and actor_id = actor and operation_id = p_operation;
  if not found then return null; end if;
  if prior.kind <> p_kind or prior.request <> p_request then
    raise exception 'operation ID already used for a different request' using errcode = '22023';
  end if;
  return prior.result_id;
end;
$$;

create function public.inventory_quantity(p_quantity text)
returns numeric language plpgsql immutable set search_path = '' as $$
begin
  if p_quantity is null or p_quantity !~ '^[0-9]{1,9}([.][0-9]{1,3})?$' then
    raise exception 'quantity must have at most three decimal places' using errcode = '22023';
  end if;
  if p_quantity::numeric <= 0 then
    raise exception 'quantity must be greater than zero' using errcode = '22023';
  end if;
  return p_quantity::numeric;
end;
$$;

create function public.inventory_emit(p_household uuid, p_entity text, p_id uuid, p_data jsonb)
returns void language sql set search_path = '' as $$
  insert into public.inventory_changes(household_id, entity, record_id, payload)
  values (p_household, p_entity, p_id, p_data)
$$;

-- Add or rename an inventory item. Offline clients may supply a stable id;
-- a replayed operation returns the original result without writing again.
create function public.upsert_inventory_item(
  p_household uuid, p_operation uuid, p_item jsonb
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  request jsonb := jsonb_build_object('item', p_item);
  replay uuid;
  item_id uuid;
  item_name text;
  item_category text;
  item_unit text;
  item_row public.inventory_items;
  conflict_id uuid;
begin
  replay := public.inventory_replay(p_household, p_operation, 'upsert_inventory_item', request);
  if replay is not null then return replay; end if;
  if jsonb_typeof(p_item) is distinct from 'object' then
    raise exception 'invalid inventory item' using errcode = '22023';
  end if;
  item_name := btrim(p_item->>'name');
  item_category := nullif(lower(btrim(p_item->>'category')), '');
  item_unit := coalesce(nullif(btrim(p_item->>'unit'), ''), 'piece');
  if (char_length(item_name) between 1 and 120
      and char_length(item_unit) between 1 and 20) is not true
     or char_length(item_category) > 60 then
    raise exception 'invalid inventory name, unit or category' using errcode = '22023';
  end if;
  item_id := nullif(p_item->>'id', '');
  if item_id is not null then
    select * into item_row from public.inventory_items
      where household_id = p_household and id = item_id;
  end if;
  if item_row.id is not null then
    select i.id into conflict_id from public.inventory_items i
      where i.household_id = p_household and i.id <> item_row.id
        and lower(btrim(i.name)) = lower(item_name);
    if conflict_id is not null then
      raise exception 'another inventory item already has this name' using errcode = '23505';
    end if;
    if item_row.unit <> item_unit and exists (select 1 from public.inventory_batches b
        where b.household_id = p_household and b.item_id = item_row.id) then
      raise exception 'unit cannot change after stock is recorded' using errcode = '22023';
    end if;
    update public.inventory_items set name = item_name, category = item_category,
      unit = item_unit, updated_at = now()
      where household_id = p_household and id = item_row.id returning * into item_row;
  else
    if item_id is null then item_id := gen_random_uuid(); end if;
    select i.id into conflict_id from public.inventory_items i
      where i.household_id = p_household and lower(btrim(i.name)) = lower(item_name);
    if conflict_id is not null then
      raise exception 'an inventory item already has this name' using errcode = '23505';
    end if;
    insert into public.inventory_items(id, household_id, name, category, unit, created_by)
      values (item_id, p_household, item_name, item_category, item_unit, auth.uid())
      returning * into item_row;
  end if;
  perform public.inventory_emit(p_household, 'item', item_row.id, to_jsonb(item_row));
  insert into public.inventory_operations values
    (p_household, auth.uid(), p_operation, 'upsert_inventory_item', request, item_row.id);
  return item_row.id;
end;
$$;

-- Add a batch of stock. A past expiry date is allowed: it records reality,
-- and the expiring view surfaces it for disposal.
create function public.add_inventory_batch(
  p_household uuid, p_operation uuid, p_batch jsonb
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  request jsonb := jsonb_build_object('batch', p_batch);
  replay uuid;
  batch_id uuid;
  batch_item uuid;
  batch_quantity numeric;
  batch_expiry date;
  batch_row public.inventory_batches;
begin
  replay := public.inventory_replay(p_household, p_operation, 'add_inventory_batch', request);
  if replay is not null then return replay; end if;
  if jsonb_typeof(p_batch) is distinct from 'object' then
    raise exception 'invalid inventory batch' using errcode = '22023';
  end if;
  batch_item := nullif(p_batch->>'item_id', '');
  batch_quantity := public.inventory_quantity(p_batch->>'quantity');
  if p_batch->>'expires_on' is not null and p_batch->>'expires_on' !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' then
    raise exception 'expiry must be a calendar date' using errcode = '22023';
  end if;
  batch_expiry := (p_batch->>'expires_on')::date;
  if batch_item is null or (batch_expiry is not null and not isfinite(batch_expiry)) then
    raise exception 'invalid batch item or expiry' using errcode = '22023';
  end if;
  perform 1 from public.inventory_items
    where household_id = p_household and id = batch_item;
  if not found then raise exception 'inventory item unavailable' using errcode = '22023'; end if;
  batch_id := coalesce(nullif(p_batch->>'id', ''), gen_random_uuid()::text)::uuid;
  insert into public.inventory_batches(id, household_id, item_id, quantity, expires_on, added_by)
    values (batch_id, p_household, batch_item, batch_quantity, batch_expiry, auth.uid())
    returning * into batch_row;
  insert into public.inventory_transactions(household_id,batch_id,actor_id,operation_id,kind,quantity_delta,resulting_expiry)
    values (p_household,batch_row.id,auth.uid(),p_operation,'add',batch_row.quantity,batch_row.expires_on);
  perform public.inventory_emit(p_household, 'batch', batch_row.id,
    to_jsonb(batch_row) || jsonb_build_object('quantity', batch_row.quantity::text));
  insert into public.inventory_operations values
    (p_household, auth.uid(), p_operation, 'add_inventory_batch', request, batch_row.id);
  return batch_row.id;
end;
$$;

-- Record confirmed consumption from non-expired stock, earliest expiry first.
-- Expired stock stays visible until the user explicitly discards it.
create function public.consume_inventory(
  p_household uuid, p_operation uuid, p_item uuid, p_quantity text, p_batch uuid default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  request jsonb := jsonb_build_object('item', p_item, 'quantity', p_quantity, 'batch', p_batch);
  replay uuid;
  needed numeric;
  available numeric;
  batch_row public.inventory_batches;
  take numeric;
  today date;
begin
  replay := public.inventory_replay(p_household, p_operation, 'consume_inventory', request);
  if replay is not null then return replay; end if;
  needed := public.inventory_quantity(p_quantity);
  select (now() at time zone coalesce(tz.name,'UTC'))::date into today
    from public.households h left join pg_catalog.pg_timezone_names tz on tz.name = h.timezone
    where h.id = p_household;
  if p_item is null then raise exception 'inventory item unavailable' using errcode = '22023'; end if;
  perform 1 from public.inventory_items
    where household_id = p_household and id = p_item;
  if not found then raise exception 'inventory item unavailable' using errcode = '22023'; end if;

  if p_batch is not null then
    select * into batch_row from public.inventory_batches
      where household_id = p_household and id = p_batch and item_id = p_item for update;
    if not found or batch_row.depleted_at is not null or batch_row.expires_on < today then
      raise exception 'inventory batch unavailable' using errcode = '22023';
    end if;
    if batch_row.quantity < needed then
      raise exception 'not enough stock in this batch' using errcode = '22023';
    end if;
    update public.inventory_batches set quantity = quantity - needed, revision = revision + 1,
      depleted_at = case when quantity - needed = 0 then now() end
      where household_id = p_household and id = batch_row.id returning * into batch_row;
    insert into public.inventory_transactions(household_id,batch_id,actor_id,operation_id,kind,quantity_delta,previous_expiry,resulting_expiry)
      values (p_household,batch_row.id,auth.uid(),p_operation,'consume',-needed,batch_row.expires_on,batch_row.expires_on);
    perform public.inventory_emit(p_household, 'batch', batch_row.id,
      to_jsonb(batch_row) || jsonb_build_object('quantity', batch_row.quantity::text));
  else
    select coalesce(sum(b.quantity), 0) into available from public.inventory_batches b
      where b.household_id = p_household and b.item_id = p_item and b.depleted_at is null
        and (b.expires_on is null or b.expires_on >= today);
    if available < needed then
      raise exception 'not enough stock for this item' using errcode = '22023';
    end if;
    for batch_row in
      select * from public.inventory_batches b
        where b.household_id = p_household and b.item_id = p_item and b.depleted_at is null
        and (b.expires_on is null or b.expires_on >= today)
        order by b.expires_on asc nulls last, b.added_at asc, b.id
        for update
    loop
      exit when needed <= 0;
      take := least(needed, batch_row.quantity);
      needed := needed - take;
      update public.inventory_batches set quantity = quantity - take, revision = revision + 1,
        depleted_at = case when quantity - take = 0 then now() end
        where household_id = p_household and id = batch_row.id returning * into batch_row;
      insert into public.inventory_transactions(household_id,batch_id,actor_id,operation_id,kind,quantity_delta,previous_expiry,resulting_expiry)
        values (p_household,batch_row.id,auth.uid(),p_operation,'consume',-take,batch_row.expires_on,batch_row.expires_on);
      perform public.inventory_emit(p_household, 'batch', batch_row.id,
        to_jsonb(batch_row) || jsonb_build_object('quantity', batch_row.quantity::text));
    end loop;
  end if;
  insert into public.inventory_operations values
    (p_household, auth.uid(), p_operation, 'consume_inventory', request, p_item);
  return p_item;
end;
$$;

-- Discard a batch (expired, spoiled or otherwise unusable) with an optional
-- audited reason. The batch keeps its history row.
create function public.discard_inventory_batch(
  p_household uuid, p_operation uuid, p_batch uuid, p_expected_revision int, p_reason text default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  request jsonb := jsonb_build_object('batch', p_batch, 'expected_revision', p_expected_revision, 'reason', p_reason);
  replay uuid;
  batch_row public.inventory_batches;
begin
  replay := public.inventory_replay(p_household, p_operation, 'discard_inventory_batch', request);
  if replay is not null then return replay; end if;
  if p_reason is not null and char_length(btrim(p_reason)) not between 1 and 300 then
    raise exception 'invalid discard reason' using errcode = '22023';
  end if;
  select * into batch_row from public.inventory_batches
    where household_id = p_household and id = p_batch for update;
  if not found then raise exception 'inventory batch unavailable' using errcode = '22023'; end if;
  if batch_row.depleted_at is not null then
    raise exception 'inventory batch is already depleted' using errcode = '22023';
  end if;
  if batch_row.revision is distinct from p_expected_revision then
    raise exception 'stock has changed; review the current batch' using errcode = '40001';
  end if;
  insert into public.inventory_transactions(household_id,batch_id,actor_id,operation_id,kind,quantity_delta,previous_expiry,resulting_expiry,reason)
    values (p_household,batch_row.id,auth.uid(),p_operation,'discard',-batch_row.quantity,batch_row.expires_on,batch_row.expires_on,p_reason);
  update public.inventory_batches set quantity = 0, depleted_at = now(), revision = revision + 1
    where household_id = p_household and id = batch_row.id returning * into batch_row;
  perform public.inventory_emit(p_household, 'batch', batch_row.id,
    (to_jsonb(batch_row) || jsonb_build_object('quantity', batch_row.quantity::text))
      || jsonb_build_object('discard_reason', nullif(btrim(p_reason), '')));
  insert into public.inventory_operations values
    (p_household, auth.uid(), p_operation, 'discard_inventory_batch', request, batch_row.id);
  return batch_row.id;
end;
$$;

-- Correct a miscounted quantity or a wrong expiry date. The change feed
-- records the before and after values.
create function public.correct_inventory_batch(
  p_household uuid, p_operation uuid, p_batch uuid,
  p_expected_revision int, p_delta text default null, p_expires_on date default null, p_clear_expiry boolean default false
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  request jsonb := jsonb_build_object('batch', p_batch, 'delta', p_delta, 'expected_revision', p_expected_revision,
    'expires_on', p_expires_on, 'clear_expiry', p_clear_expiry);
  replay uuid;
  before_row public.inventory_batches;
  after_row public.inventory_batches;
  new_quantity numeric;
  new_expiry date;
begin
  replay := public.inventory_replay(p_household, p_operation, 'correct_inventory_batch', request);
  if replay is not null then return replay; end if;
  if p_clear_expiry is null or (p_clear_expiry and p_expires_on is not null)
      or (p_delta is null and p_expires_on is null and not p_clear_expiry) then
    raise exception 'nothing to correct' using errcode = '22023';
  end if;
  select * into before_row from public.inventory_batches
    where household_id = p_household and id = p_batch for update;
  if not found then raise exception 'inventory batch unavailable' using errcode = '22023'; end if;
  if before_row.depleted_at is not null then
    raise exception 'inventory batch is already depleted' using errcode = '22023';
  end if;
  if before_row.revision is distinct from p_expected_revision then
    raise exception 'stock has changed; review the current batch' using errcode = '40001';
  end if;
  new_quantity := before_row.quantity + case when p_delta is null then 0
    when left(p_delta,1) = '-' then -public.inventory_quantity(substr(p_delta,2))
    else public.inventory_quantity(p_delta) end;
  if new_quantity not between 0 and 999999999.999 then
    raise exception 'correction would put stock outside the allowed quantity' using errcode = '22023';
  end if;
  new_expiry := case when p_clear_expiry then null
    else coalesce(p_expires_on, before_row.expires_on) end;
  if new_expiry is not null and not isfinite(new_expiry) then
    raise exception 'invalid expiry date' using errcode = '22023';
  end if;
  insert into public.inventory_transactions(household_id,batch_id,actor_id,operation_id,kind,quantity_delta,previous_expiry,resulting_expiry)
    values (p_household,before_row.id,auth.uid(),p_operation,'correct',new_quantity-before_row.quantity,before_row.expires_on,new_expiry);
  update public.inventory_batches set quantity = new_quantity, expires_on = new_expiry,
    revision = revision + 1, depleted_at = case when new_quantity = 0 then now() end
    where household_id = p_household and id = before_row.id returning * into after_row;
  perform public.inventory_emit(p_household, 'batch', after_row.id,
    to_jsonb(after_row) || jsonb_build_object('quantity', after_row.quantity::text,
      'before', to_jsonb(before_row) || jsonb_build_object('quantity', before_row.quantity::text)));
  insert into public.inventory_operations values
    (p_household, auth.uid(), p_operation, 'correct_inventory_batch', request, after_row.id);
  return after_row.id;
end;
$$;

-- Batches expiring within p_days in the household's timezone, expired ones
-- first. Days left is negative once a batch has expired.
create function public.inventory_expiring(p_household uuid, p_days int default 7)
returns table(item_id uuid, item_name text, unit text, batch_id uuid,
  quantity numeric, expires_on date, days_left int)
language plpgsql stable security definer set search_path = '' as $$
declare
  v_today date;
begin
  if auth.uid() is null or not public.is_household_member(p_household) then
    raise exception 'inventory household access denied' using errcode = '42501';
  end if;
  if p_days is null or p_days not between 0 and 365 then
    raise exception 'invalid expiry window' using errcode = '22023';
  end if;
  select (now() at time zone coalesce(tz.name,'UTC'))::date into v_today
    from public.households h left join pg_catalog.pg_timezone_names tz on tz.name = h.timezone
    where h.id = p_household;
  return query
    select b.item_id, i.name, i.unit, b.id, b.quantity, b.expires_on,
      (b.expires_on - v_today)::int
    from public.inventory_batches b
    join public.inventory_items i on i.household_id = b.household_id and i.id = b.item_id
    where b.household_id = p_household and b.depleted_at is null
      and b.expires_on is not null and b.expires_on <= v_today + p_days
    order by b.expires_on asc, b.added_at asc, b.id;
end;
$$;

-- Per-item stock totals for the inventory list.
create function public.inventory_stock(p_household uuid)
returns table(item_id uuid, name text, category text, unit text,
  total_quantity numeric, batch_count int, next_expiry date)
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null or not public.is_household_member(p_household) then
    raise exception 'inventory household access denied' using errcode = '42501';
  end if;
  return query
    select i.id, i.name, i.category, i.unit,
      coalesce(sum(b.quantity) filter (where b.depleted_at is null), 0),
      count(b.id) filter (where b.depleted_at is null)::int,
      min(b.expires_on) filter (where b.depleted_at is null)
    from public.inventory_items i
    left join public.inventory_batches b
      on b.household_id = i.household_id and b.item_id = i.id
    where i.household_id = p_household
    group by i.household_id, i.id
    order by i.name;
end;
$$;

revoke all on function public.inventory_replay(uuid,uuid,text,jsonb),
  public.inventory_quantity(text), public.inventory_emit(uuid,text,uuid,jsonb) from public, anon, authenticated;
revoke all on function public.upsert_inventory_item(uuid,uuid,jsonb),
  public.add_inventory_batch(uuid,uuid,jsonb), public.consume_inventory(uuid,uuid,uuid,text,uuid),
  public.discard_inventory_batch(uuid,uuid,uuid,int,text),
  public.correct_inventory_batch(uuid,uuid,uuid,int,text,date,boolean),
  public.inventory_expiring(uuid,int), public.inventory_stock(uuid) from public, anon;
grant execute on function public.upsert_inventory_item(uuid,uuid,jsonb),
  public.add_inventory_batch(uuid,uuid,jsonb), public.consume_inventory(uuid,uuid,uuid,text,uuid),
  public.discard_inventory_batch(uuid,uuid,uuid,int,text),
  public.correct_inventory_batch(uuid,uuid,uuid,int,text,date,boolean),
  public.inventory_expiring(uuid,int), public.inventory_stock(uuid) to authenticated;

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') and
     not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime'
       and schemaname = 'public' and tablename = 'inventory_changes') then
    alter publication supabase_realtime add table public.inventory_changes;
  end if;
end;
$$;
