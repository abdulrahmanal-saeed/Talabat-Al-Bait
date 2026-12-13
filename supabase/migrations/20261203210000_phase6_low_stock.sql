-- Configurable low-stock threshold per item (in the item unit) and a
-- member-checked movement history read. No notification is sent here;
-- alert delivery is designed with the notification phase.
alter table public.inventory_items
  add column low_stock_threshold numeric(12,3)
  check (low_stock_threshold is null or low_stock_threshold > 0);

create or replace function public.upsert_inventory_item(
  p_household uuid, p_operation uuid, p_item jsonb
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  request jsonb := jsonb_build_object('item', p_item);
  replay uuid;
  item_id uuid;
  item_name text;
  item_category text;
  item_unit text;
  item_threshold numeric;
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
  -- Absent key keeps the stored value on update; explicit null clears it.
  if p_item ? 'low_stock_threshold' and jsonb_typeof(p_item->'low_stock_threshold') is distinct from 'null' then
    item_threshold := public.inventory_quantity(p_item->>'low_stock_threshold');
  end if;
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
    update public.inventory_items set name = item_name, category = case when p_item ? 'category' then item_category else item_row.category end,
      unit = item_unit, updated_at = now(),
      low_stock_threshold = case
        when p_item ? 'low_stock_threshold' then item_threshold
        else item_row.low_stock_threshold end
      where household_id = p_household and id = item_row.id returning * into item_row;
  else
    if item_id is null then item_id := gen_random_uuid(); end if;
    select i.id into conflict_id from public.inventory_items i
      where i.household_id = p_household and lower(btrim(i.name)) = lower(item_name);
    if conflict_id is not null then
      raise exception 'an inventory item already has this name' using errcode = '23505';
    end if;
    insert into public.inventory_items(id, household_id, name, category, unit, created_by, low_stock_threshold)
      values (item_id, p_household, item_name, item_category, item_unit, auth.uid(), item_threshold)
      returning * into item_row;
  end if;
  perform public.inventory_emit(p_household, 'item', item_row.id, to_jsonb(item_row));
  insert into public.inventory_operations values
    (p_household, auth.uid(), p_operation, 'upsert_inventory_item', request, item_row.id);
  return item_row.id;
end;
$$;

-- Append-only movement history for one item, newest first.
create function public.inventory_item_movements(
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
    order by t.id desc
    limit p_limit;
end;
$$;

revoke all on function public.inventory_item_movements(uuid,uuid,int) from public, anon;
grant execute on function public.inventory_item_movements(uuid,uuid,int) to authenticated;
