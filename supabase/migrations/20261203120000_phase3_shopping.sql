-- Phase 3: products catalog, shopping lists + items, recurring shopping
-- engine, shopping sessions. Design: docs/PHASE3_PLAN.md (spec sections
-- 7-9). Same conventions as Phase 2: UUID PKs, household_id on every
-- private table with UNIQUE (household_id, id), UTC timestamps, RLS on
-- every table, privileged functions SECURITY DEFINER with empty
-- search_path, server-only functions granted to service_role only.
--
-- Receipts, expenses, budget and inventory integration at session finalize
-- land with Phases 5-6 (their tables do not exist yet); shopping_sessions
-- carries a nullable receipt_id placeholder so no migration rewrite is
-- needed later.

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------
create type public.shopping_priority as enum ('normal', 'urgent');
create type public.shopping_item_status as enum ('pending', 'purchased');
create type public.session_status as enum ('active', 'paused', 'completed');
create type public.recurring_frequency as enum (
  'daily', 'interval', 'weekly', 'weekdays', 'monthly', 'specific_dates'
);
create type public.recurring_run_status as enum ('done', 'skipped');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

-- Household product catalog: powers quick-add suggestions, duplicate
-- detection and (later) price history.
create table public.products (
  household_id uuid not null references public.households (id) on delete cascade,
  id uuid not null default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 120),
  category text,
  default_unit text,
  brand text,
  store text,
  estimated_price numeric(10, 2) check (estimated_price is null or estimated_price >= 0),
  barcode text,
  image_url text,
  times_purchased int not null default 0,
  last_price numeric(10, 2) check (last_price is null or last_price >= 0),
  created_by uuid not null references auth.users (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (id),
  unique (household_id, id)
);
-- One product per name per household (case-insensitive, surrounding
-- whitespace ignored): duplicate detection enforced at the database
-- level, not just in the UI. The app trims names before insert; the
-- index keeps direct SQL writes honest too.
create unique index products_household_lower_name
  on public.products (household_id, lower(btrim(name)));

create table public.shopping_lists (
  household_id uuid not null references public.households (id) on delete cascade,
  id uuid not null default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 80),
  is_archived boolean not null default false,
  created_by uuid not null references auth.users (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (id),
  unique (household_id, id)
);

create table public.shopping_items (
  household_id uuid not null references public.households (id) on delete cascade,
  id uuid not null default gen_random_uuid(),
  list_id uuid not null,
  product_id uuid,
  recurring_rule_id uuid,
  -- Free-text name always present (owner UX rule: only a name is required);
  -- product_id links to the catalog when known.
  name text not null check (char_length(name) between 1 and 120),
  category text,
  quantity numeric(10, 2) not null default 1 check (quantity > 0),
  unit text,
  brand text,
  store text,
  estimated_price numeric(10, 2) check (estimated_price is null or estimated_price >= 0),
  actual_price numeric(10, 2) check (actual_price is null or actual_price >= 0),
  notes text,
  priority public.shopping_priority not null default 'normal',
  status public.shopping_item_status not null default 'pending',
  sort_order int not null default 0,
  requested_by uuid not null references auth.users (id),
  purchased_by uuid references auth.users (id),
  purchased_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (id),
  unique (household_id, id),
  foreign key (household_id, list_id)
    references public.shopping_lists (household_id, id) on delete cascade,
  -- Single-column SET NULL: a composite `on delete set null` would null
  -- household_id too, which is both NOT NULL and wrong. products.id is a
  -- globally unique uuid, so the composite is not needed for integrity;
  -- household scoping is enforced by RLS.
  foreign key (product_id)
    references public.products (id) on delete set null
);
create index shopping_items_list_pending
  on public.shopping_items (list_id, status, sort_order);

create table public.recurring_rules (
  household_id uuid not null references public.households (id) on delete cascade,
  id uuid not null default gen_random_uuid(),
  product_id uuid,
  name text not null check (char_length(name) between 1 and 120),
  category text,
  quantity numeric(10, 2) not null default 1 check (quantity > 0),
  unit text,
  brand text,
  store text,
  estimated_cost numeric(10, 2) check (estimated_cost is null or estimated_cost >= 0),
  frequency public.recurring_frequency not null,
  interval_days int check (interval_days is null or interval_days > 0),
  weekdays int[] check (weekdays is null or weekdays <@ '{0,1,2,3,4,5,6}'::int[]),
  specific_dates date[],
  -- Anchor day for monthly rules: captured from the first next_run_at so
  -- month-end rules (e.g. the 31st) clamp to the last day of short months
  -- without drifting (Jan 31 -> Feb 28 -> Mar 31, not Mar 28).
  month_day smallint check (month_day is null or month_day between 1 and 31),
  next_run_at timestamptz,
  -- auto_add: the scheduler puts the item on the list directly; otherwise
  -- members get a reminder notification to confirm (spec: both modes).
  auto_add boolean not null default false,
  paused boolean not null default false,
  active boolean not null default true,
  created_by uuid not null references auth.users (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (id),
  unique (household_id, id),
  foreign key (product_id)
    references public.products (id) on delete set null,
  check (
    case frequency
      when 'interval' then interval_days is not null
      when 'weekdays' then weekdays is not null and array_length(weekdays, 1) >= 1
      when 'specific_dates' then specific_dates is not null and array_length(specific_dates, 1) >= 1
      else true
    end
  )
);

create table public.recurring_runs (
  household_id uuid not null references public.households (id) on delete cascade,
  id uuid not null default gen_random_uuid(),
  rule_id uuid not null,
  item_id uuid,
  scheduled_for timestamptz not null,
  status public.recurring_run_status not null default 'done',
  processed_at timestamptz not null default now(),
  primary key (id),
  unique (household_id, id),
  -- The dedupe guarantee: one run per rule per scheduled occurrence, so a
  -- retried or duplicated scheduler execution can never double-add.
  unique (rule_id, scheduled_for),
  foreign key (household_id, rule_id)
    references public.recurring_rules (household_id, id) on delete cascade,
  foreign key (item_id)
    references public.shopping_items (id) on delete set null
);

alter table public.shopping_items
  add constraint shopping_items_recurring_rule_fkey
  foreign key (recurring_rule_id)
  references public.recurring_rules (id) on delete set null;

create table public.shopping_sessions (
  household_id uuid not null references public.households (id) on delete cascade,
  id uuid not null default gen_random_uuid(),
  list_id uuid,
  store text,
  trip_budget numeric(10, 2) check (trip_budget is null or trip_budget >= 0),
  status public.session_status not null default 'active',
  actual_total numeric(10, 2) not null default 0 check (actual_total >= 0),
  receipt_id uuid, -- Phase 5 table; placeholder column by design
  started_by uuid not null references auth.users (id),
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (id),
  unique (household_id, id),
  foreign key (list_id)
    references public.shopping_lists (id) on delete set null
);
-- One unfinished shopping session per household: paused still holds the
-- slot, only completed frees it.
create unique index shopping_sessions_one_active
  on public.shopping_sessions (household_id) where status in ('active', 'paused');

-- ---------------------------------------------------------------------------
-- Next-occurrence computation. p_from is the occurrence just processed (not
-- now()) so schedules never drift; the time-of-day of the previous
-- occurrence is preserved.
-- ---------------------------------------------------------------------------
create or replace function public.compute_next_occurrence(
  p_frequency public.recurring_frequency,
  p_interval_days int,
  p_weekdays int[],
  p_specific_dates date[],
  p_from timestamptz,
  p_timezone text default 'UTC',
  p_month_day smallint default null
)
returns timestamptz
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_local timestamp := p_from at time zone p_timezone;
  v_time time := (p_from at time zone p_timezone)::time;
  v_date date;
  v_month_start date;
  v_day int;
begin
  case p_frequency
    when 'daily' then
      return ((v_local::date + 1 + v_time) at time zone p_timezone);
    when 'interval' then
      return p_from + make_interval(days => greatest(coalesce(p_interval_days, 1), 1));
    when 'weekly' then
      return p_from + interval '7 days';
    when 'weekdays' then
      select min(v_local::date + i) into v_date
      from generate_series(1, 8) as i
      where extract(isodow from (v_local::date + i))::int % 7 = any (p_weekdays);
      return case when v_date is null then null
                  else ((v_date + v_time) at time zone p_timezone) end;
    when 'monthly' then
      -- Next calendar month in the household's clock, day clamped to the
      -- month's length (Jan 31 -> Feb 28). The anchor day survives in
      -- month_day, so the following month restores the 31st.
      v_month_start := (date_trunc('month', v_local::date)::date + interval '1 month')::date;
      v_day := least(
        coalesce(p_month_day, extract(day from v_local)::int),
        extract(day from (v_month_start + interval '1 month - 1 day'))::int
      );
      return ((v_month_start + (v_day - 1) + v_time) at time zone p_timezone);
    when 'specific_dates' then
      select min(d) into v_date
      from unnest(p_specific_dates) as d
      where d > v_local::date;
      return case when v_date is null then null
                  else ((v_date + v_time) at time zone p_timezone) end;
    else
      return null;
  end case;
end;
$$;

-- Convenience row wrapper. Reads the household timezone so local-wall-clock
-- schedules (daily 8am, Friday, the 1st of the month) mean the household's
-- clock, not UTC.
create or replace function public.compute_next_occurrence(
  p_rule public.recurring_rules,
  p_from timestamptz
)
returns timestamptz
language plpgsql
stable
set search_path = ''
as $$
declare
  v_tz text;
begin
  select coalesce(h.timezone, 'UTC') into v_tz
  from public.households h where h.id = p_rule.household_id;
  return public.compute_next_occurrence(
    p_rule.frequency, p_rule.interval_days, p_rule.weekdays,
    p_rule.specific_dates, p_from, coalesce(v_tz, 'UTC'), p_rule.month_day
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Recurring scheduler (spec: reliable backend scheduler, works with both
-- apps closed). Called by the GitHub Actions worker as service_role on the
-- existing 5-minute cron. Claim with FOR UPDATE SKIP LOCKED; one run row
-- per (rule, occurrence) makes every execution idempotent.
-- ---------------------------------------------------------------------------
create or replace function public.process_recurring_due(p_batch int default 50)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  r record;
  v_run uuid;
  v_item uuid;
  v_list uuid;
  v_count int := 0;
begin
  for r in
    select rr.*
    from public.recurring_rules rr
    where rr.active
      and not rr.paused
      and rr.next_run_at is not null
      and rr.next_run_at <= now()
    order by rr.next_run_at
    limit p_batch
    for update skip locked
  loop
    if r.auto_add then
      -- The household's active list (oldest non-archived), if any. With no
      -- active list the occurrence must NOT be recorded as done: leave the
      -- rule due so the item appears once a list exists.
      select l.id into v_list
      from public.shopping_lists l
      where l.household_id = r.household_id and not l.is_archived
      order by l.created_at
      limit 1;
      if v_list is null then
        continue;
      end if;
    end if;

    insert into public.recurring_runs (household_id, rule_id, scheduled_for)
    values (r.household_id, r.id, r.next_run_at)
    on conflict (rule_id, scheduled_for) do nothing
    returning id into v_run;

    if v_run is not null then
      if r.auto_add then
        insert into public.shopping_items (
          household_id, list_id, product_id, recurring_rule_id, name,
          category, quantity, unit, brand, store, estimated_price,
          requested_by
        ) values (
          r.household_id, v_list, r.product_id, r.id, r.name, r.category,
          r.quantity, r.unit, r.brand, r.store, r.estimated_cost,
          r.created_by
        )
        returning id into v_item;
        update public.recurring_runs set item_id = v_item where id = v_run;
      else
        -- Confirmation mode: remind every member who has not muted it.
        perform public.enqueue_notification(
          r.household_id, m.user_id, 'recurring_reminder',
          'تذكير طلب متكرر',
          'حان وقت شراء: ' || r.name,
          jsonb_build_object('rule_id', r.id),
          'recurring:' || r.id::text || ':' || r.next_run_at::text
        )
        from public.household_members m
        left join public.notification_preferences p
          on p.household_id = m.household_id and p.user_id = m.user_id
        where m.household_id = r.household_id
          and not ('recurring_reminder' = any (coalesce(p.muted_types, '{}')));
      end if;
      v_count := v_count + 1;
    end if;

    -- Always advance, even when the run row already existed (dedupe hit):
    -- a retried execution must not leave the rule due forever.
    update public.recurring_rules rr
    set next_run_at = public.compute_next_occurrence(rr, r.next_run_at),
        updated_at = now()
    where rr.id = r.id;
  end loop;
  return v_count;
end;
$$;

-- Member skips the current occurrence: recorded in history, schedule moves
-- on. Membership checked explicitly.
create or replace function public.skip_recurring_occurrence(p_rule uuid, p_scheduled_for timestamptz)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.recurring_rules;
begin
  -- FOR UPDATE: skip races the scheduler for the same row; the lock makes
  -- one of them win instead of both advancing the schedule.
  select * into r from public.recurring_rules where id = p_rule
  for update;
  if r.id is null or not public.is_household_member(r.household_id) then
    raise exception 'recurring rule not found' using errcode = '42501';
  end if;
  if p_scheduled_for is null or r.next_run_at is distinct from p_scheduled_for then
    return; -- stale/replayed request: never skip a different occurrence
  end if;
  insert into public.recurring_runs
    (household_id, rule_id, scheduled_for, status)
  values (r.household_id, r.id, r.next_run_at, 'skipped')
  on conflict (rule_id, scheduled_for) do nothing;
  update public.recurring_rules rr
  set next_run_at = public.compute_next_occurrence(rr, r.next_run_at),
      updated_at = now()
  where rr.id = r.id;
end;
$$;

-- Shopping Mode: finalize a session. Items are already marked purchased by
-- the app during shopping; this closes the session. Expense/receipt/
-- inventory/budget effects land with Phases 5-6 (receipt_id placeholder
-- above). Double-counting guard: only an active/paused session can be
-- finalized, exactly once.
create or replace function public.finalize_shopping_session(
  p_session uuid,
  p_receipt_id uuid default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  s public.shopping_sessions;
begin
  -- FOR UPDATE: a concurrent finalize waits for the first one instead of
  -- racing it.
  select * into s from public.shopping_sessions where id = p_session
  for update;
  if s.id is null or not public.is_household_member(s.household_id) then
    raise exception 'shopping session not found' using errcode = '42501';
  end if;
  if s.status = 'completed' then
    return; -- idempotent: a repeated finalize never double-records
  end if;
  update public.shopping_sessions
  set status = 'completed',
      ended_at = now(),
      receipt_id = coalesce(p_receipt_id, receipt_id),
      updated_at = now()
  where id = p_session;
end;
$$;

-- ---------------------------------------------------------------------------
-- Member notification on item add (spec: notify other members per their
-- preferences). SECURITY DEFINER so it can call the service-only enqueue.
-- ---------------------------------------------------------------------------
create or replace function public.notify_item_added()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
begin
  select p.display_name into v_name
  from public.profiles p where p.id = NEW.requested_by;
  perform public.enqueue_notification(
    NEW.household_id, m.user_id, 'shopping_item_added',
    'طلب جديد في السوق',
    coalesce(nullif(v_name, ''), 'حد') || ' ضاف: ' || NEW.name,
    jsonb_build_object('item_id', NEW.id, 'list_id', NEW.list_id),
    'item:' || NEW.id::text
  )
  from public.household_members m
  left join public.notification_preferences p
    on p.household_id = m.household_id and p.user_id = m.user_id
  where m.household_id = NEW.household_id
    and m.user_id <> NEW.requested_by
    and not ('shopping_item_added' = any (coalesce(p.muted_types, '{}')));
  return NEW;
end;
$$;

create trigger shopping_items_notify_added
  after insert on public.shopping_items
  for each row execute function public.notify_item_added();

-- ---------------------------------------------------------------------------
-- Row Level Security: household members only; writers must belong to the
-- household they write into and attribute rows to themselves.
-- ---------------------------------------------------------------------------
alter table public.products enable row level security;
alter table public.shopping_lists enable row level security;
alter table public.shopping_items enable row level security;
alter table public.recurring_rules enable row level security;
alter table public.recurring_runs enable row level security;
alter table public.shopping_sessions enable row level security;

-- Separate policies per action. Reads and edits are household-wide: any
-- member buys, edits or deletes items any other member added. Attribution
-- is fixed at insert (self) and protected afterwards by the immutability
-- triggers below, never by blocking other members' edits.
create policy products_select on public.products
  for select to authenticated
  using (public.is_household_member(household_id));
create policy products_insert on public.products
  for insert to authenticated
  with check (
    household_id = public.current_user_household_id()
    and created_by = auth.uid()
  );
create policy products_update on public.products
  for update to authenticated
  using (public.is_household_member(household_id))
  with check (household_id = public.current_user_household_id());
create policy products_delete on public.products
  for delete to authenticated
  using (public.is_household_member(household_id));

create policy shopping_lists_select on public.shopping_lists
  for select to authenticated
  using (public.is_household_member(household_id));
create policy shopping_lists_insert on public.shopping_lists
  for insert to authenticated
  with check (
    household_id = public.current_user_household_id()
    and created_by = auth.uid()
  );
create policy shopping_lists_update on public.shopping_lists
  for update to authenticated
  using (public.is_household_member(household_id))
  with check (household_id = public.current_user_household_id());
create policy shopping_lists_delete on public.shopping_lists
  for delete to authenticated
  using (public.is_household_member(household_id));

create policy shopping_items_select on public.shopping_items
  for select to authenticated
  using (public.is_household_member(household_id));
create policy shopping_items_insert on public.shopping_items
  for insert to authenticated
  with check (
    household_id = public.current_user_household_id()
    and requested_by = auth.uid()
  );
create policy shopping_items_update on public.shopping_items
  for update to authenticated
  using (public.is_household_member(household_id))
  with check (household_id = public.current_user_household_id());
create policy shopping_items_delete on public.shopping_items
  for delete to authenticated
  using (public.is_household_member(household_id));

create policy recurring_rules_select on public.recurring_rules
  for select to authenticated
  using (public.is_household_member(household_id));
create policy recurring_rules_insert on public.recurring_rules
  for insert to authenticated
  with check (
    household_id = public.current_user_household_id()
    and created_by = auth.uid()
  );
create policy recurring_rules_update on public.recurring_rules
  for update to authenticated
  using (public.is_household_member(household_id))
  with check (household_id = public.current_user_household_id());
create policy recurring_rules_delete on public.recurring_rules
  for delete to authenticated
  using (public.is_household_member(household_id));

-- History is read-only for members; written by the scheduler/skip RPC.
create policy recurring_runs_select on public.recurring_runs
  for select to authenticated
  using (public.is_household_member(household_id));

-- Clients create and manage only unfinished sessions. The completed state
-- is terminal: it is reached only through finalize_shopping_session
-- (security definer, bypasses RLS) and no client policy can touch a
-- completed row, so a finished trip can never be reopened.
create policy shopping_sessions_select on public.shopping_sessions
  for select to authenticated
  using (public.is_household_member(household_id));
create policy shopping_sessions_insert on public.shopping_sessions
  for insert to authenticated
  with check (
    household_id = public.current_user_household_id()
    and started_by = auth.uid()
    and status in ('active', 'paused')
    and ended_at is null
    and receipt_id is null
  );
create policy shopping_sessions_update on public.shopping_sessions
  for update to authenticated
  using (
    public.is_household_member(household_id)
    and status in ('active', 'paused')
  )
  with check (
    household_id = public.current_user_household_id()
    and status in ('active', 'paused')
  );
-- No client delete policy: sessions are history once created.

-- ---------------------------------------------------------------------------
-- Immutable fields. Attribution and ownership columns are set at insert and
-- never change; the RLS policies above deliberately allow cross-member
-- edits, so this trigger is the enforcement layer.
-- ---------------------------------------------------------------------------
create or replace function public.block_shopping_field_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.id is distinct from old.id then
    raise exception 'id is immutable';
  end if;
  if new.household_id is distinct from old.household_id then
    raise exception 'household_id is immutable';
  end if;
  if new.created_by is distinct from old.created_by then
    raise exception 'created_by is immutable';
  end if;
  return new;
end;
$$;

-- shopping_items attributes with requested_by instead of created_by.
create or replace function public.block_shopping_items_field_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.id is distinct from old.id then
    raise exception 'id is immutable';
  end if;
  if new.household_id is distinct from old.household_id then
    raise exception 'household_id is immutable';
  end if;
  if new.requested_by is distinct from old.requested_by then
    raise exception 'requested_by is immutable';
  end if;
  return new;
end;
$$;

-- shopping_sessions attributes with started_by instead of created_by.
create or replace function public.block_shopping_sessions_field_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.id is distinct from old.id then
    raise exception 'id is immutable';
  end if;
  if new.household_id is distinct from old.household_id then
    raise exception 'household_id is immutable';
  end if;
  if new.started_by is distinct from old.started_by then
    raise exception 'started_by is immutable';
  end if;
  return new;
end;
$$;

create trigger products_no_field_change
  before update on public.products
  for each row execute function public.block_shopping_field_change();
create trigger shopping_lists_no_field_change
  before update on public.shopping_lists
  for each row execute function public.block_shopping_field_change();
create trigger shopping_items_no_field_change
  before update on public.shopping_items
  for each row execute function public.block_shopping_items_field_change();
create trigger recurring_rules_no_field_change
  before update on public.recurring_rules
  for each row execute function public.block_shopping_field_change();
create trigger shopping_sessions_no_field_change
  before update on public.shopping_sessions
  for each row execute function public.block_shopping_sessions_field_change();

-- Capture the monthly anchor day from the first next_run_at (in the
-- household's clock) when the app did not send one.
create or replace function public.recurring_rules_set_month_day()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_tz text;
begin
  if new.frequency = 'monthly' and new.month_day is null
     and new.next_run_at is not null then
    select coalesce(h.timezone, 'UTC') into v_tz
    from public.households h where h.id = new.household_id;
    new.month_day := extract(
      day from (new.next_run_at at time zone coalesce(v_tz, 'UTC'))
    )::smallint;
  end if;
  return new;
end;
$$;

create trigger recurring_rules_set_month_day
  before insert on public.recurring_rules
  for each row execute function public.recurring_rules_set_month_day();

-- ---------------------------------------------------------------------------
-- Grants
-- ---------------------------------------------------------------------------
revoke all on function public.process_recurring_due(int) from public, anon, authenticated;
revoke all on function public.skip_recurring_occurrence(uuid, timestamptz) from public, anon;
revoke all on function public.finalize_shopping_session(uuid, uuid) from public, anon;

grant execute on function public.process_recurring_due(int) to service_role;
grant execute on function public.skip_recurring_occurrence(uuid, timestamptz) to authenticated;
grant execute on function public.finalize_shopping_session(uuid, uuid) to authenticated;

-- Explicit table grants for the Data API (RLS still governs rows).
grant select, insert, update, delete on public.products to authenticated;
grant select, insert, update, delete on public.shopping_lists to authenticated;
grant select, insert, update, delete on public.shopping_items to authenticated;
grant select, insert, update, delete on public.recurring_rules to authenticated;
grant select on public.recurring_runs to authenticated;
grant select, insert, update on public.shopping_sessions to authenticated;

-- Realtime: list/item/session changes push to the other member's app. The
-- publication exists on Supabase projects but not on the local test stack,
-- so guard by existence.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    begin
      alter publication supabase_realtime add table public.shopping_lists;
    exception when duplicate_object then null;
    end;
    begin
      alter publication supabase_realtime add table public.shopping_items;
    exception when duplicate_object then null;
    end;
    begin
      alter publication supabase_realtime add table public.shopping_sessions;
    exception when duplicate_object then null;
    end;
    begin
      alter publication supabase_realtime add table public.products;
    exception when duplicate_object then null;
    end;
    begin
      alter publication supabase_realtime add table public.recurring_rules;
    exception when duplicate_object then null;
    end;
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- Review hardening (round 2): DB-level household integrity + buyer checks.
-- Single-column FKs plus these validation triggers are the Postgres-14
-- equivalent of composite FKs with targeted ON DELETE SET NULL (targeted
-- SET NULL column lists need Postgres 15): a referenced list, product or
-- recurring rule must belong to the row's own household, enforced by the
-- database regardless of RLS.
create or replace function public.validate_shopping_item_refs()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.list_id is not null and not exists (
    select 1 from public.shopping_lists l
    where l.id = new.list_id and l.household_id = new.household_id
  ) then
    raise exception 'shopping list belongs to another household';
  end if;
  if new.product_id is not null and not exists (
    select 1 from public.products p
    where p.id = new.product_id and p.household_id = new.household_id
  ) then
    raise exception 'product belongs to another household';
  end if;
  if new.recurring_rule_id is not null and not exists (
    select 1 from public.recurring_rules r
    where r.id = new.recurring_rule_id and r.household_id = new.household_id
  ) then
    raise exception 'recurring rule belongs to another household';
  end if;
  return new;
end;
$$;

create trigger shopping_items_refs_same_household
  before insert or update on public.shopping_items
  for each row execute function public.validate_shopping_item_refs();

create or replace function public.validate_shopping_session_refs()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.list_id is not null and not exists (
    select 1 from public.shopping_lists l
    where l.id = new.list_id and l.household_id = new.household_id
  ) then
    raise exception 'shopping list belongs to another household';
  end if;
  return new;
end;
$$;

create trigger shopping_sessions_refs_same_household
  before insert or update on public.shopping_sessions
  for each row execute function public.validate_shopping_session_refs();

-- Buyer attribution: marking an item purchased always attributes the
-- caller (INSERT and UPDATE); an already-purchased item may be edited
-- freely as long as purchased_by is untouched, so correcting a price or
-- quantity never steals the original buyer's attribution.
create or replace function public.enforce_shopping_item_buyer()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.status = 'pending' then
    if new.purchased_by is not null or new.purchased_at is not null then
      raise exception 'pending item cannot carry buyer attribution';
    end if;
  else
    if new.purchased_by is null then
      raise exception 'purchased item requires purchased_by';
    end if;
    if tg_op = 'INSERT' then
      if new.purchased_by is distinct from auth.uid() then
        raise exception 'purchased_by must be the caller';
      end if;
    elsif old.status = 'purchased' then
      if new.purchased_by is distinct from old.purchased_by then
        raise exception 'original buyer is immutable until purchase is undone';
      end if;
    elsif new.purchased_by is distinct from auth.uid() then
      raise exception 'purchased_by must be the caller';
    end if;
  end if;
  return new;
end;
$$;

create trigger shopping_items_buyer_check
  before insert or update on public.shopping_items
  for each row execute function public.enforce_shopping_item_buyer();

-- Complete the household integrity checks for nullable references.
create or replace function public.validate_recurring_rule_refs()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.product_id is not null and not exists (
    select 1 from public.products p
    where p.id = new.product_id and p.household_id = new.household_id
  ) then
    raise exception 'product belongs to another household';
  end if;
  return new;
end;
$$;

create trigger recurring_rules_refs_same_household
  before insert or update on public.recurring_rules
  for each row execute function public.validate_recurring_rule_refs();

create or replace function public.validate_recurring_run_refs()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.item_id is not null and not exists (
    select 1 from public.shopping_items i
    where i.id = new.item_id and i.household_id = new.household_id
  ) then
    raise exception 'shopping item belongs to another household';
  end if;
  return new;
end;
$$;

create trigger recurring_runs_refs_same_household
  before insert or update on public.recurring_runs
  for each row execute function public.validate_recurring_run_refs();

-- Occurrence identities use whole seconds to match Drift DateTime storage.
create or replace function public.normalize_recurring_occurrence()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.next_run_at := date_trunc('second', new.next_run_at);
  return new;
end;
$$;

create trigger recurring_rules_normalize_occurrence
  before insert or update on public.recurring_rules
  for each row execute function public.normalize_recurring_occurrence();

-- Deduplicate acknowledged or ambiguous item-edit retries on the server.
-- The caller can only patch an item visible in their own household. The
-- ledger is private, and the patch/ledger commit or roll back together.
create table public.market_item_operations (
  household_id uuid not null references public.households (id) on delete cascade,
  actor_id uuid not null references auth.users (id) on delete cascade,
  operation_id text not null check (char_length(operation_id) between 1 and 200),
  applied_at timestamptz not null default now(),
  primary key (household_id, actor_id, operation_id)
);
alter table public.market_item_operations enable row level security;
revoke all on public.market_item_operations from public, anon, authenticated;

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
end;
$$;
revoke all on function public.apply_shopping_item_patch(uuid, text, jsonb)
  from public, anon;
grant execute on function public.apply_shopping_item_patch(uuid, text, jsonb)
  to authenticated;
