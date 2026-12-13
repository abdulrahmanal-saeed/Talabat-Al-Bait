-- Urgent requests are separate from the optional routine shopping digest.
create or replace function public.notify_item_added() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  if exists(select 1 from public.shopping_restore_inserts i where i.transaction_id=txid_current()
    and i.household_id=new.household_id and i.id=new.id) then return new; end if;
  if new.priority='urgent' and new.status='pending' then
    perform public.notify_confirmed_event(new.household_id,new.requested_by,'shopping_urgent','add:'||new.id::text);
  else
    -- Preserve the established key for routine additions and their retries.
    perform public.enqueue_notification(new.household_id,m.user_id,'shopping_item_added',
      'طلبات البيت','تحديث في البيت','{}'::jsonb,'item:'||new.id::text)
    from public.household_members m
    left join public.notification_preferences p on p.household_id=m.household_id and p.user_id=m.user_id
    where m.household_id=new.household_id and m.user_id<>new.requested_by
      and not ('shopping_item_added'=any(coalesce(p.muted_types,'{}')));
  end if;
  return new;
end;
$$;

create or replace function public.apply_shopping_item_patch(
  p_item uuid,
  p_operation_id text,
  p_patch jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := auth.uid();
  v_item public.shopping_items;
  v_next public.shopping_items;
  v_inserted int;
begin
  if v_actor is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if p_operation_id is null or char_length(p_operation_id) not between 1 and 200
     or p_patch is null or jsonb_typeof(p_patch) <> 'object'
     or p_patch - array[
       'name','category','quantity','unit','brand','store','estimated_price',
       'actual_price','notes','priority','status','sort_order',
       'purchased_by','purchased_at'
     ]::text[] <> '{}'::jsonb then
    raise exception 'invalid item patch' using errcode = '22023';
  end if;

  select i.* into v_item from public.shopping_items i
  where i.id = p_item and public.is_household_member(i.household_id)
  for update;
  if not found then
    return; -- remote deletion wins; do not reveal rows in other households
  end if;

  insert into public.market_item_operations (household_id, actor_id, operation_id)
  values (v_item.household_id, v_actor, p_operation_id)
  on conflict do nothing;
  get diagnostics v_inserted = row_count;
  if v_inserted = 0 then
    return; -- acknowledgement may have been lost; never apply twice
  end if;

  v_next := jsonb_populate_record(v_item, p_patch);
  if v_item.status = 'purchased' and p_patch->>'status' = 'purchased'
     and v_next.purchased_by is distinct from v_item.purchased_by then
    -- Two clients bought the same item concurrently. First purchase wins.
    v_next.purchased_by := v_item.purchased_by;
    v_next.purchased_at := v_item.purchased_at;
    v_next.actual_price := v_item.actual_price;
  end if;
  update public.shopping_items
  set name = v_next.name,
      category = v_next.category,
      quantity = v_next.quantity,
      unit = v_next.unit,
      brand = v_next.brand,
      store = v_next.store,
      estimated_price = v_next.estimated_price,
      actual_price = v_next.actual_price,
      notes = v_next.notes,
      priority = v_next.priority,
      status = v_next.status,
      sort_order = v_next.sort_order,
      purchased_by = v_next.purchased_by,
      purchased_at = v_next.purchased_at,
      updated_at = now()
  where id = v_item.id;

  -- Exact operation replay is already guarded. Ignore reorder-only changes,
  -- unchanged values and checkout price attribution. One edit, one category.
  if v_next.status='pending' and v_next.priority='urgent' and v_item.priority<>'urgent' then
    perform public.notify_confirmed_event(v_item.household_id,v_actor,'shopping_urgent',
      'edit:'||v_actor::text||':'||p_operation_id);
  elsif row(v_next.name,v_next.category,v_next.quantity,v_next.unit,v_next.brand,v_next.store,
    v_next.estimated_price,v_next.notes,v_next.priority,v_next.status)
    is distinct from row(v_item.name,v_item.category,v_item.quantity,v_item.unit,v_item.brand,v_item.store,
    v_item.estimated_price,v_item.notes,v_item.priority,v_item.status) then
    perform public.notify_confirmed_event(v_item.household_id,v_actor,'shopping_item_updated',
      v_actor::text||':'||p_operation_id);
  end if;
end;
$$;

create or replace function public.enqueue_notification(
  p_household uuid,
  p_user uuid,
  p_type text,
  p_title text,
  p_body text,
  p_data jsonb default '{}'::jsonb,
  p_dedupe_key text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_notification uuid;
  v_queue_key text;
  v_ready timestamptz := now();
  v_bucket timestamptz;
begin
  insert into public.notifications
    (household_id, user_id, type, title, body, data, dedupe_key)
  values (p_household, p_user, p_type, p_title, p_body, p_data, p_dedupe_key)
  on conflict (user_id, dedupe_key) do nothing
  returning id into v_notification;
  if v_notification is null then
    select n.id into v_notification
    from public.notifications n
    where n.user_id = p_user and n.dedupe_key = p_dedupe_key;
    return v_notification;
  end if;
  v_queue_key := coalesce(p_dedupe_key,v_notification::text);
  -- Keep individual history rows but queue at most one push per recipient,
  -- household and five-minute window for routine shopping additions and edits.
  if p_type in ('shopping_item_added','shopping_item_updated') and exists(select 1 from public.notification_preferences p
    where p.household_id=p_household and p.user_id=p_user and p.group_shopping) then
    v_bucket := date_bin(interval '5 minutes',statement_timestamp(),timestamptz '2000-01-01 00:00:00+00');
    v_ready := v_bucket + interval '5 minutes';
    v_queue_key := 'shopping-group:'||p_household::text||':'||extract(epoch from v_bucket)::bigint::text;
  end if;
  insert into public.notification_queue
    (household_id, user_id, notification_id, dedupe_key,
     type, title, body, data, next_attempt_at)
  values (
    p_household, p_user, v_notification,
    v_queue_key,
    p_type, p_title, p_body, p_data, v_ready
  )
  on conflict (user_id, dedupe_key) do nothing;
  return v_notification;
end;
$$;
