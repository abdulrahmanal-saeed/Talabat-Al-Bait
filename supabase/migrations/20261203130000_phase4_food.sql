-- Private household food data and a paged feed for the local Drift replica.
create function public.valid_food_ingredients(p_value jsonb)
returns boolean language sql immutable set search_path = '' as $$
  select case when jsonb_typeof(p_value) = 'array' then
    jsonb_array_length(p_value) <= 60 and not exists (
      select 1 from jsonb_array_elements(p_value) as element(value)
      where (jsonb_typeof(value) = 'object'
        and jsonb_typeof(value->'name') = 'string'
        and char_length(btrim(value->>'name')) between 1 and 120
        and jsonb_typeof(value->'amount') = 'number'
        and value->>'amount' ~ '^[1-9][0-9]{0,5}$'
        and value->>'unit' in ('unit', 'g', 'kg', 'ml', 'l')) is not true
    )
  else false end
$$;

create table public.food_entries (
  id uuid primary key,
  household_id uuid not null references public.households(id) on delete cascade,
  created_by uuid references auth.users(id) on delete set null,
  kind text not null check (kind in ('idea', 'recipe')),
  name text not null check (char_length(btrim(name)) between 1 and 120),
  category text check (char_length(category) <= 60),
  notes text check (char_length(notes) <= 4000),
  ingredients jsonb not null default '[]' check (public.valid_food_ingredients(ingredients)),
  steps text check (char_length(steps) <= 6000),
  servings int check (servings between 1 and 100),
  prep_minutes int check (prep_minutes between 0 and 1440),
  cook_minutes int check (cook_minutes between 0 and 1440),
  unique (household_id, id)
);

create table public.food_preferences (
  household_id uuid not null,
  entry_id uuid not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  favorite boolean not null default false,
  voted boolean not null default false,
  primary key (household_id, entry_id, user_id),
  foreign key (household_id, entry_id)
    references public.food_entries(household_id, id) on delete cascade
);

create table public.food_meals (
  id uuid primary key,
  household_id uuid not null,
  entry_id uuid not null,
  meal_day date not null check (meal_day between date '2000-01-01' and date '2099-12-31'),
  slot text not null check (char_length(btrim(slot)) between 1 and 60),
  cooked_at timestamptz,
  cooked_by uuid references auth.users(id) on delete set null,
  unique (household_id, entry_id, meal_day, slot),
  foreign key (household_id, entry_id)
    references public.food_entries(household_id, id) on delete cascade
);

create table public.food_changes (
  id bigint generated always as identity primary key,
  household_id uuid not null references public.households(id) on delete cascade,
  entity text not null check (entity in ('entry', 'preference', 'meal')),
  record_id text not null,
  payload jsonb
);
create index food_changes_household_cursor on public.food_changes(household_id, id);

create table public.food_operations (
  household_id uuid not null references public.households(id) on delete cascade,
  actor_id uuid not null references auth.users(id) on delete cascade,
  operation_id uuid not null,
  primary key (household_id, actor_id, operation_id)
);

alter table public.food_entries enable row level security;
alter table public.food_preferences enable row level security;
alter table public.food_meals enable row level security;
alter table public.food_changes enable row level security;
alter table public.food_operations enable row level security;
revoke all on public.food_entries, public.food_preferences, public.food_meals,
  public.food_operations, public.food_changes from public, anon, authenticated;
grant select on public.food_changes to authenticated;
create policy food_changes_household on public.food_changes for select to authenticated
  using (household_id = (select public.current_user_household_id()));

create function public.apply_food_command(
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

revoke all on function public.apply_food_command(uuid, uuid, text, jsonb) from public, anon;
grant execute on function public.apply_food_command(uuid, uuid, text, jsonb) to authenticated;

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') and
     not exists (select 1 from pg_publication_tables
       where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'food_changes') then
    alter publication supabase_realtime add table public.food_changes;
  end if;
end;
$$;
