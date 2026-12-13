-- Emit notifications for committed events only. Keep private payload details
-- in the owning domain and preserve the existing queue and inbox dedupe.
create function public.notify_confirmed_event(p_home uuid,p_actor uuid,p_kind text,p_key text,p_people uuid[] default null)
returns void language sql security definer set search_path='' as $$
  select public.enqueue_notification(p_home,m.user_id,p_kind,'طلبات البيت','تحديث في البيت','{}'::jsonb,
    p_kind||':'||p_home::text||':'||p_key)
  from public.household_members m
  left join public.notification_preferences p on p.household_id=m.household_id and p.user_id=m.user_id
  where p_actor is not null and m.household_id=p_home and m.user_id<>p_actor
    and (p_people is null or m.user_id=any(p_people))
    and not(p_kind=any(coalesce(p.muted_types,'{}')))
$$;

create function public.notify_task_assignment() returns trigger
language plpgsql security definer set search_path='' as $$
declare
  recipients uuid[];
begin
  if new.kind not in ('create','edit') or new.actor_id is null then return new; end if;
  select array(select x::uuid from jsonb_array_elements_text(coalesce(new.payload->'assignees','[]')) t(x)
    except select x::uuid from (select c.payload from public.household_task_changes c where c.household_id=new.household_id
       and c.task_id=new.task_id and c.id<new.id order by c.id desc limit 1) prior
       cross join lateral jsonb_array_elements_text(coalesce(prior.payload->'assignees','[]')) t(x)) into recipients;
  if cardinality(recipients)>0 then
    perform public.notify_confirmed_event(new.household_id,new.actor_id,'task_assigned',new.id::text,recipients);
  end if;
  return new;
end;
$$;
create trigger notify_task_new_assignment after insert on public.household_task_changes
  for each row execute function public.notify_task_assignment();

create function public.notify_trip_completion() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  if old.status<>'completed' and new.status='completed' then
    perform public.notify_confirmed_event(new.household_id,auth.uid(),'trip_completed',new.id::text);
  end if;
  return new;
end;
$$;
create trigger notify_trip_completed after update of status on public.shopping_sessions
  for each row execute function public.notify_trip_completion();
revoke all on function public.notify_confirmed_event(uuid,uuid,text,text,uuid[]),public.notify_task_assignment(),public.notify_trip_completion() from public,anon,authenticated;

create or replace function public.apply_food_command(
  p_household uuid, p_operation uuid, p_action text, p_data jsonb
) returns void language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  entry public.food_entries;
  preference public.food_preferences;
  meal public.food_meals;
  event_entity text;
  event_key text;
  event_payload jsonb;
  record_uuid uuid;
  was_voted boolean;
begin
  if actor is null or p_household is null or not public.is_household_member(p_household) then
    raise exception 'food household access denied' using errcode = '42501';
  end if;
  if p_operation is null or p_action is null or p_data is null
     or jsonb_typeof(p_data) <> 'object' or octet_length(p_data::text) > 48000 then
    raise exception 'invalid food command' using errcode = '22023';
  end if;

  -- Commit each household's events in the same order as their sequence IDs.
  -- A client can advance its cursor after applying a page without skipping
  -- a lower ID from a concurrent, still uncommitted household transaction.
  perform pg_advisory_xact_lock(hashtextextended('food:' || p_household::text, 0));
  insert into public.food_operations values (p_household, actor, p_operation)
    on conflict do nothing;
  if not found then return; end if;
  record_uuid := (p_data->>'id')::uuid;
  event_key := record_uuid::text;

  case p_action
  when 'entry.create' then
    entry := jsonb_populate_record(null::public.food_entries, p_data);
    insert into public.food_entries
      (id, household_id, created_by, kind, name, category, notes, ingredients,
       steps, servings, prep_minutes, cook_minutes)
    values (record_uuid, p_household, actor, entry.kind, btrim(entry.name),
      entry.category, entry.notes, coalesce(entry.ingredients, '[]'), entry.steps,
      entry.servings, entry.prep_minutes, entry.cook_minutes)
    returning * into entry;
    event_entity := 'entry';
    event_payload := to_jsonb(entry);
    if entry.kind='idea' then
      perform public.notify_confirmed_event(p_household,actor,'idea_added',record_uuid::text);
    end if;
  when 'entry.update' then
    select * into entry from public.food_entries
      where household_id = p_household and id = record_uuid;
    if not found then raise exception 'food entry unavailable' using errcode = '22023'; end if;
    entry := jsonb_populate_record(entry, p_data - array['id', 'kind', 'household_id', 'created_by']);
    update public.food_entries set name = btrim(entry.name), category = entry.category,
      notes = entry.notes, ingredients = entry.ingredients, steps = entry.steps,
      servings = entry.servings, prep_minutes = entry.prep_minutes,
      cook_minutes = entry.cook_minutes
      where household_id = p_household and id = record_uuid returning * into entry;
    event_entity := 'entry';
    event_payload := to_jsonb(entry);
  when 'preference.set' then
    if (p_data->>'field' in ('favorite', 'voted')
        and jsonb_typeof(p_data->'value') = 'boolean') is not true then
      raise exception 'invalid food preference' using errcode = '22023';
    end if;
    if p_data->>'field'='voted' then
      select f.voted into was_voted from public.food_preferences f where f.household_id=p_household
        and f.entry_id=record_uuid and f.user_id=actor;
    end if;
    insert into public.food_preferences (household_id, entry_id, user_id, favorite, voted)
      values (p_household, record_uuid, actor,
        p_data->>'field' = 'favorite' and (p_data->>'value')::boolean,
        p_data->>'field' = 'voted' and (p_data->>'value')::boolean)
      on conflict (household_id, entry_id, user_id) do update
        set favorite = case when p_data->>'field' = 'favorite' then excluded.favorite
                           else food_preferences.favorite end,
            voted = case when p_data->>'field' = 'voted' then excluded.voted
                         else food_preferences.voted end
      returning * into preference;
    event_entity := 'preference';
    event_key := record_uuid::text || ':' || actor::text;
    event_payload := to_jsonb(preference);
    if p_data->>'field'='voted' and preference.voted and was_voted is distinct from true then
      perform public.notify_confirmed_event(p_household,actor,'meal_voted',actor::text||':'||p_operation::text);
    end if;
  when 'meal.schedule' then
    insert into public.food_meals (id, household_id, entry_id, meal_day, slot)
      values (record_uuid, p_household, (p_data->>'entry_id')::uuid,
        (p_data->>'meal_day')::date, btrim(p_data->>'slot'))
      on conflict (household_id, entry_id, meal_day, slot) do nothing
      returning * into meal;
    if not found then return; end if;
    event_entity := 'meal';
    event_payload := to_jsonb(meal);

    perform public.enqueue_notification(p_household, recipient.user_id,
      'meal_planned', 'تحديث خطة الأكل', 'تمت إضافة وجبة لخطة الأكل',
      jsonb_build_object('meal_id', meal.id), 'meal-planned:' || meal.id::text)
    from public.household_members recipient
    left join public.notification_preferences prefs on prefs.user_id = recipient.user_id
      and prefs.household_id = recipient.household_id
    where recipient.household_id = p_household and recipient.user_id <> actor
      and not ('meal_planned' = any(coalesce(prefs.muted_types, '{}')));
  when 'meal.cook' then
    update public.food_meals set cooked_at = coalesce(cooked_at, now()),
      cooked_by = coalesce(cooked_by, actor)
      where household_id = p_household and id = record_uuid returning * into meal;
    if not found then return; end if;
    event_entity := 'meal';
    event_payload := to_jsonb(meal);
  when 'meal.remove' then
    delete from public.food_meals
      where household_id = p_household and id = record_uuid and cooked_at is null;
    if not found then return; end if;
    event_entity := 'meal';
  else
    raise exception 'unknown food command' using errcode = '22023';
  end case;

  insert into public.food_changes (household_id, entity, record_id, payload)
    values (p_household, event_entity, event_key, event_payload);
end;
$$;

-- The purchase command knows whether this transaction also closes a trip.
-- A checkout gets only the trip event; an independent purchase gets one finance event.
create or replace function public.reconcile_purchase(
  p_household uuid, p_operation uuid, p_purchase_key uuid, p_purchase jsonb,
  p_receipt jsonb default null, p_shopping_session_id uuid default null,
  p_finalize_session boolean default false
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  request jsonb := jsonb_build_object('purchase_key', p_purchase_key, 'purchase', p_purchase,
    'receipt', p_receipt, 'session', p_shopping_session_id, 'finalize', p_finalize_session);
  replay uuid;
  purchase_total numeric;
  purchase_currency text;
  purchase_date date;
  purchase_label text;
  purchase_category text;
  receipt_id_to_link uuid;
  receipt_store text;
  receipt_lines jsonb;
  receipt_row public.receipts;
  session_row public.shopping_sessions;
  expense_row public.expenses;
  matches uuid[];
  corrected_amount numeric;
begin
  replay := public.finance_replay(p_household, p_operation, 'reconcile_purchase', request);
  if replay is not null then return replay; end if;
  if p_purchase_key is null or jsonb_typeof(p_purchase) is distinct from 'object'
     or p_finalize_session is null or (p_finalize_session and p_shopping_session_id is null) then
    raise exception 'invalid purchase' using errcode = '22023';
  end if;
  purchase_total := public.finance_amount(p_purchase->>'amount');
  purchase_currency := upper(btrim(p_purchase->>'currency'));
  purchase_date := (p_purchase->>'purchased_on')::date;
  purchase_label := btrim(p_purchase->>'label');
  purchase_category := nullif(lower(btrim(p_purchase->>'category')), '');
  if (purchase_total > 0 and purchase_currency ~ '^[A-Z]{3}$'
       and char_length(purchase_label) between 1 and 120
       and isfinite(purchase_date)) is not true
     or char_length(purchase_category) > 60 then
    raise exception 'confirmed amount, currency, description and date are required' using errcode = '22023';
  end if;

  if p_shopping_session_id is not null then
    select * into session_row from public.shopping_sessions
      where household_id = p_household and id = p_shopping_session_id for update;
    if not found then raise exception 'shopping session unavailable' using errcode = '22023'; end if;
  end if;
  if p_finalize_session and purchase_total > 99999999.99 then
    raise exception 'amount exceeds shopping session capacity' using errcode = '22023';
  end if;

  if p_receipt is not null then
    if jsonb_typeof(p_receipt) <> 'object' or p_receipt->>'id' is null then
      raise exception 'receipt ID required' using errcode = '22023';
    end if;
    receipt_id_to_link := (p_receipt->>'id')::uuid;
    receipt_store := nullif(btrim(p_receipt->>'store'), '');
    receipt_lines := coalesce(p_receipt->'items', '[]'::jsonb);
  end if;

  select array_agg(e.id) into matches from public.expenses e
    where e.household_id = p_household and
      (e.purchase_key = p_purchase_key or e.receipt_id = receipt_id_to_link
        or e.shopping_session_id = p_shopping_session_id);
  if cardinality(matches) > 1 then
    raise exception 'purchase references identify different expenses; review both entries' using errcode = '23505';
  end if;
  if matches[1] is not null then
    select * into expense_row from public.expenses where id = matches[1];
    select expense_row.amount + coalesce(sum(a.delta), 0) into corrected_amount
      from public.expense_adjustments a where a.household_id = p_household
        and a.expense_id = expense_row.id and a.kind = 'correction';
    if purchase_total <> corrected_amount or purchase_currency <> expense_row.currency then
      raise exception 'confirmed total differs; record an audited correction before linking' using errcode = '22023';
    end if;
    if (receipt_id_to_link is not null and expense_row.receipt_id is not null
          and receipt_id_to_link <> expense_row.receipt_id)
       or (p_shopping_session_id is not null and expense_row.shopping_session_id is not null
          and p_shopping_session_id <> expense_row.shopping_session_id) then
      raise exception 'purchase already has a different receipt or session' using errcode = '23505';
    end if;
  end if;

  if receipt_id_to_link is not null then
    select * into receipt_row from public.receipts where household_id = p_household and id = receipt_id_to_link;
    if not found then
      if jsonb_typeof(receipt_lines) is distinct from 'array' then
        raise exception 'receipt items must be an array' using errcode = '22023';
      end if;
      if jsonb_array_length(receipt_lines) > 100 or exists (
        select 1 from jsonb_array_elements(receipt_lines) item
        where (jsonb_typeof(item) = 'object' and jsonb_typeof(item->'name') = 'string'
          and char_length(btrim(item->>'name')) between 1 and 120
          and coalesce(item->>'quantity','1') ~ '^[0-9]{1,9}([.][0-9]{1,3})?$') is not true
      ) then raise exception 'invalid receipt items' using errcode = '22023'; end if;
      insert into public.receipts(id, household_id, store, purchased_on, currency, total, created_by)
        values (receipt_id_to_link, p_household, receipt_store, purchase_date,
          purchase_currency, purchase_total, auth.uid()) returning * into receipt_row;
      insert into public.receipt_items(household_id, receipt_id, line_number, name, quantity, line_total)
        select p_household, receipt_id_to_link, position::int, btrim(item->>'name'),
          coalesce(item->>'quantity','1')::numeric,
          case when item->>'line_total' is not null then public.finance_amount(item->>'line_total') end
        from jsonb_array_elements(receipt_lines) with ordinality as lines(item, position);
      -- The immutable source is the newly inserted line, not the basket or a
      -- mutable shopping-list row. An optional explicit selection is all-or-nothing.
      if exists (
        select 1 from jsonb_array_elements(receipt_lines) with ordinality lines(item, position)
        join public.receipt_items i on i.household_id = p_household
          and i.receipt_id = receipt_id_to_link and i.line_number = position
        left join public.products p on p.household_id = p_household
          and p.id::text = item->>'price_product'
        where (item ?| array['price_product', 'price_package_size', 'price_package_unit']) and (
          p.id is null or i.line_total is null or item->>'quantity' is null
          or (item->>'price_package_unit' in ('g','kg','ml','l','piece')) is not true
          or case when item->>'price_package_size' ~ '^[0-9]{1,9}([.][0-9]{1,3})?$'
             then (item->>'price_package_size')::numeric <= 0
               or (item->>'price_package_unit' = 'piece' and
                 (item->>'price_package_size')::numeric <> trunc((item->>'price_package_size')::numeric))
             else true end
        )
      ) then
        raise exception 'price history needs a matched product, package and paid receipt line' using errcode = '22023';
      end if;
      insert into public.product_price_history(household_id, receipt_id, line_number,
        product_id, product_name, brand, package_size, package_unit)
        select p_household, receipt_id_to_link, position::int, p.id, p.name, p.brand,
          (item->>'price_package_size')::numeric, item->>'price_package_unit'
        from jsonb_array_elements(receipt_lines) with ordinality lines(item, position)
        join public.products p on p.household_id = p_household and p.id::text = item->>'price_product';
      perform public.finance_emit(p_household, 'receipt', receipt_row.id,
        (to_jsonb(receipt_row) - 'total') || jsonb_build_object('total_minor', (receipt_row.total * 100)::bigint,
          'items', coalesce((select jsonb_agg((to_jsonb(i) - array['line_total','quantity']) ||
            jsonb_build_object('total_minor', (i.line_total * 100)::bigint, 'quantity', i.quantity::text,
              'price_recorded', exists (select 1 from public.product_price_history h
                where (h.household_id,h.receipt_id,h.line_number) = (i.household_id,i.receipt_id,i.line_number)))
            order by i.line_number) from public.receipt_items i
            where i.household_id = p_household and i.receipt_id = receipt_row.id), '[]'::jsonb)));
      if p_finalize_session is not true then
        perform public.notify_confirmed_event(p_household,auth.uid(),'receipt_added',receipt_row.id::text);
      end if;
    elsif receipt_row.total <> purchase_total or receipt_row.currency <> purchase_currency then
      raise exception 'receipt total or currency conflicts with confirmed purchase' using errcode = '22023';
    end if;
  end if;

  if expense_row.id is null then
    insert into public.expenses(household_id, purchase_key, receipt_id, shopping_session_id,
      label, category, purchased_on, currency, amount, created_by)
      values (p_household, p_purchase_key, receipt_id_to_link, p_shopping_session_id,
        purchase_label, purchase_category, purchase_date, purchase_currency, purchase_total, auth.uid())
      returning * into expense_row;
    perform public.finance_emit(p_household, 'expense', expense_row.id,
      (to_jsonb(expense_row) - 'amount') || jsonb_build_object('amount_minor', (expense_row.amount * 100)::bigint));
    if receipt_id_to_link is null and p_finalize_session is not true then
      perform public.notify_confirmed_event(p_household,auth.uid(),'expense_added',expense_row.id::text);
    end if;
  elsif (expense_row.receipt_id is null and receipt_id_to_link is not null)
     or (expense_row.shopping_session_id is null and p_shopping_session_id is not null) then
    update public.expenses set receipt_id = coalesce(receipt_id, receipt_id_to_link),
      shopping_session_id = coalesce(shopping_session_id, p_shopping_session_id)
      where id = expense_row.id returning * into expense_row;
    perform public.finance_emit(p_household, 'expense', expense_row.id,
      (to_jsonb(expense_row) - 'amount') || jsonb_build_object('amount_minor', (expense_row.amount * 100)::bigint));
  end if;

  if p_finalize_session then
    perform public.finalize_shopping_session(p_shopping_session_id);
    update public.shopping_sessions set actual_total = purchase_total,
      receipt_id = coalesce(expense_row.receipt_id, receipt_id), updated_at = now()
      where household_id = p_household and id = p_shopping_session_id
        and (actual_total is distinct from purchase_total
          or (expense_row.receipt_id is not null and receipt_id is distinct from expense_row.receipt_id));
  elsif expense_row.receipt_id is not null and expense_row.shopping_session_id is not null then
    update public.shopping_sessions set receipt_id = expense_row.receipt_id, updated_at = now()
      where household_id = p_household and id = expense_row.shopping_session_id
        and receipt_id is distinct from expense_row.receipt_id;
  end if;
  insert into public.finance_operations values
    (p_household, auth.uid(), p_operation, 'reconcile_purchase', request, expense_row.id);
  return expense_row.id;
end;
$$;
