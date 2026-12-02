-- Phase 5 finance ledger. Only confirmed purchase amounts enter the ledger.
create table public.receipts (
  id uuid primary key,
  household_id uuid not null references public.households(id) on delete cascade,
  store text check (char_length(store) between 1 and 120),
  purchased_on date not null,
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  total numeric(14,2) not null check (total > 0),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (household_id, id)
);

-- The Phase 3 column was a placeholder. Validate future links immediately
-- while preserving any legacy rows until their existing data is reviewed.
alter table public.shopping_sessions add constraint shopping_sessions_receipt_household
  foreign key (household_id, receipt_id) references public.receipts(household_id, id) not valid;

create table public.receipt_items (
  household_id uuid not null,
  receipt_id uuid not null,
  line_number int not null check (line_number between 1 and 100),
  name text not null check (char_length(name) between 1 and 120),
  quantity numeric(12,3) not null check (quantity > 0),
  line_total numeric(14,2) check (line_total >= 0),
  primary key (household_id, receipt_id, line_number),
  foreign key (household_id, receipt_id)
    references public.receipts(household_id, id) on delete cascade
);

create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  purchase_key uuid not null,
  receipt_id uuid,
  shopping_session_id uuid,
  label text not null check (char_length(label) between 1 and 120),
  category text check (char_length(category) between 1 and 60),
  purchased_on date not null,
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  amount numeric(14,2) not null check (amount > 0),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (household_id, id),
  unique (household_id, purchase_key),
  foreign key (household_id, receipt_id) references public.receipts(household_id, id),
  foreign key (household_id, shopping_session_id) references public.shopping_sessions(household_id, id)
);
create unique index expenses_one_per_receipt on public.expenses(receipt_id) where receipt_id is not null;
create unique index expenses_one_per_session on public.expenses(shopping_session_id) where shopping_session_id is not null;
create index expenses_month on public.expenses(household_id, currency, purchased_on);

create table public.expense_adjustments (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null,
  expense_id uuid not null,
  kind text not null check (kind in ('refund','partial_refund','return','correction')),
  delta numeric(14,2) not null check (delta <> 0 and (kind = 'correction' or delta < 0)),
  reason text not null check (char_length(reason) between 1 and 300),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  foreign key (household_id, expense_id) references public.expenses(household_id, id) on delete cascade
);
create index expense_adjustments_expense on public.expense_adjustments(household_id, expense_id);

create table public.budgets (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  month_start date not null check (extract(day from month_start) = 1),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  category text not null default '' check (char_length(category) <= 60),
  amount_limit numeric(14,2) not null check (amount_limit > 0),
  created_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now(),
  unique (household_id, currency, month_start, category)
);

create table public.finance_operations (
  household_id uuid not null references public.households(id) on delete cascade,
  actor_id uuid not null references auth.users(id) on delete cascade,
  operation_id uuid not null,
  kind text not null,
  request jsonb not null,
  result_id uuid not null,
  primary key (household_id, actor_id, operation_id)
);

create table public.finance_changes (
  id bigint generated always as identity primary key,
  household_id uuid not null references public.households(id) on delete cascade,
  entity text not null check (entity in ('expense','adjustment','receipt','budget')),
  record_id uuid not null,
  payload jsonb not null
);
create index finance_changes_household_cursor on public.finance_changes(household_id,id);

alter table public.receipts enable row level security;
alter table public.receipt_items enable row level security;
alter table public.expenses enable row level security;
alter table public.expense_adjustments enable row level security;
alter table public.budgets enable row level security;
alter table public.finance_operations enable row level security;
alter table public.finance_changes enable row level security;
revoke all on public.receipts, public.receipt_items, public.expenses,
  public.expense_adjustments, public.budgets, public.finance_operations,
  public.finance_changes from public, anon, authenticated;
grant select on public.finance_changes to authenticated;
create policy finance_changes_household on public.finance_changes for select to authenticated
  using (household_id = (select public.current_user_household_id()));

-- Internal helpers run inside the checked RPCs. The household lock serializes
-- purchase identity, adjustment bounds and feed allocation through commit.
create function public.finance_replay(
  p_household uuid, p_operation uuid, p_kind text, p_request jsonb
) returns uuid language plpgsql set search_path = '' as $$
declare
  actor uuid := auth.uid();
  prior public.finance_operations;
begin
  if actor is null or p_household is null or not public.is_household_member(p_household) then
    raise exception 'finance household access denied' using errcode = '42501';
  end if;
  if p_operation is null or p_request is null or octet_length(p_request::text) > 48000 then
    raise exception 'invalid finance operation' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('finance:' || p_household::text, 0));
  perform 1 from public.household_members
    where household_id = p_household and user_id = actor for key share;
  if not found then raise exception 'finance household access denied' using errcode = '42501'; end if;

  select * into prior from public.finance_operations
    where household_id = p_household and actor_id = actor and operation_id = p_operation;
  if not found then return null; end if;
  if prior.kind <> p_kind or prior.request <> p_request then
    raise exception 'operation ID already used for a different request' using errcode = '22023';
  end if;
  return prior.result_id;
end;
$$;

create function public.finance_amount(p_amount text)
returns numeric language plpgsql immutable set search_path = '' as $$
begin
  if p_amount is null or p_amount !~ '^-?[0-9]{1,12}([.][0-9]{1,2})?$' then
    raise exception 'amount must have at most two decimal places' using errcode = '22023';
  end if;
  return p_amount::numeric;
end;
$$;

create function public.finance_emit(p_household uuid, p_entity text, p_id uuid, p_data jsonb)
returns void language sql set search_path = '' as $$
  insert into public.finance_changes(household_id, entity, record_id, payload)
  values (p_household, p_entity, p_id, p_data)
$$;

create function public.reconcile_purchase(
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
      perform public.finance_emit(p_household, 'receipt', receipt_row.id,
        (to_jsonb(receipt_row) - 'total') || jsonb_build_object('total_minor', (receipt_row.total * 100)::bigint,
          'items', coalesce((select jsonb_agg((to_jsonb(i) - array['line_total','quantity']) ||
            jsonb_build_object('total_minor', (i.line_total * 100)::bigint, 'quantity', i.quantity::text)
            order by i.line_number) from public.receipt_items i
            where i.household_id = p_household and i.receipt_id = receipt_row.id), '[]'::jsonb)));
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

create function public.record_expense_adjustment(
  p_household uuid, p_operation uuid, p_expense uuid, p_kind text, p_amount text, p_reason text
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  request jsonb := jsonb_build_object('expense',p_expense,'kind',p_kind,'amount',p_amount,'reason',p_reason);
  replay uuid;
  expense_row public.expenses;
  adjustment public.expense_adjustments;
  effective numeric;
  delta numeric;
begin
  replay := public.finance_replay(p_household, p_operation, 'record_expense_adjustment', request);
  if replay is not null then return replay; end if;
  select * into expense_row from public.expenses where household_id = p_household and id = p_expense;
  if not found then raise exception 'expense unavailable' using errcode = '22023'; end if;
  delta := public.finance_amount(p_amount);
  if (p_kind in ('refund','partial_refund','return','correction')
      and char_length(btrim(p_reason)) between 1 and 300
      and delta <> 0 and (p_kind = 'correction' or delta > 0)) is not true then
    raise exception 'invalid adjustment' using errcode = '22023';
  end if;
  select expense_row.amount + coalesce(sum(a.delta), 0) into effective
    from public.expense_adjustments a where a.household_id = p_household and a.expense_id = p_expense;
  if (p_kind = 'refund' and delta <> effective) or (p_kind = 'partial_refund' and delta >= effective) then
    raise exception 'refund amount does not match its kind' using errcode = '22023';
  end if;
  if p_kind <> 'correction' then delta := -delta; end if;
  if effective + delta not between 0 and 999999999999.99 then
    raise exception 'adjustment would put spending outside the allowed amount' using errcode = '22023';
  end if;
  insert into public.expense_adjustments(household_id, expense_id, kind, delta, reason, created_by)
    values (p_household, p_expense, p_kind, delta, btrim(p_reason), auth.uid()) returning * into adjustment;
  perform public.finance_emit(p_household, 'adjustment', adjustment.id,
    (to_jsonb(adjustment) - 'delta') || jsonb_build_object('delta_minor', (adjustment.delta * 100)::bigint));
  insert into public.finance_operations values
    (p_household, auth.uid(), p_operation, 'record_expense_adjustment', request, adjustment.id);
  return adjustment.id;
end;
$$;

create function public.set_finance_budget(
  p_household uuid, p_operation uuid, p_month date, p_currency text, p_limit text,
  p_category text default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  request jsonb := jsonb_build_object('month',p_month,'currency',p_currency,'limit',p_limit,'category',p_category);
  replay uuid;
  row public.budgets;
  amount numeric;
  category_key text := coalesce(lower(btrim(p_category)), '');
begin
  replay := public.finance_replay(p_household, p_operation, 'set_finance_budget', request);
  if not public.has_household_permission(p_household, 'update_household') then
    raise exception 'only owners and admins can set budgets' using errcode = '42501';
  end if;
  if replay is not null then return replay; end if;
  amount := public.finance_amount(p_limit);
  if (extract(day from p_month) = 1 and isfinite(p_month)
    and upper(btrim(p_currency)) ~ '^[A-Z]{3}$' and amount > 0 and char_length(category_key) <= 60) is not true then
    raise exception 'invalid budget month, currency or limit' using errcode = '22023';
  end if;
  insert into public.budgets(household_id, month_start, currency, category, amount_limit, created_by)
    values (p_household, p_month, upper(btrim(p_currency)), category_key, amount, auth.uid())
    on conflict (household_id, currency, month_start, category) do update
      set amount_limit = excluded.amount_limit, updated_at = now()
    returning * into row;
  perform public.finance_emit(p_household, 'budget', row.id,
    (to_jsonb(row) - 'amount_limit') || jsonb_build_object('limit_minor', (row.amount_limit * 100)::bigint));
  insert into public.finance_operations values
    (p_household, auth.uid(), p_operation, 'set_finance_budget', request, row.id);
  return row.id;
end;
$$;

create function public.finance_month_summary(p_household uuid, p_month date, p_currency text)
returns table(category text, spend_minor numeric, limit_minor bigint, remaining_minor numeric)
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null or not public.is_household_member(p_household) then
    raise exception 'finance household access denied' using errcode = '42501';
  end if;
  if (extract(day from p_month) = 1 and isfinite(p_month) and p_currency ~ '^[A-Z]{3}$') is not true then
    raise exception 'invalid month or currency' using errcode = '22023';
  end if;
  return query
    with purchases as (
      select e.category, e.amount + coalesce(sum(a.delta),0) as effective
      from public.expenses e
      left join public.expense_adjustments a on a.household_id = e.household_id and a.expense_id = e.id
      where e.household_id = p_household and e.currency = p_currency
        and e.purchased_on >= p_month and e.purchased_on < (p_month + interval '1 month')::date
      group by e.id
    ), totals as (
      select ''::text as key, coalesce(sum(effective),0) as spend from purchases
      union all
      select p.category, sum(effective) from purchases p where p.category is not null group by p.category
    ), limits as (
      select b.category, b.amount_limit from public.budgets b
        where b.household_id = p_household and b.currency = p_currency and b.month_start = p_month
    )
    select coalesce(t.key,l.category), trunc(coalesce(t.spend,0)*100),
      (l.amount_limit*100)::bigint, trunc((l.amount_limit-coalesce(t.spend,0))*100)
    from totals t full join limits l on l.category = t.key
    order by 1;
end;
$$;

revoke all on function public.finance_replay(uuid,uuid,text,jsonb),
  public.finance_amount(text), public.finance_emit(uuid,text,uuid,jsonb) from public, anon, authenticated;
revoke all on function public.reconcile_purchase(uuid,uuid,uuid,jsonb,jsonb,uuid,boolean),
  public.record_expense_adjustment(uuid,uuid,uuid,text,text,text),
  public.set_finance_budget(uuid,uuid,date,text,text,text),
  public.finance_month_summary(uuid,date,text) from public, anon;
grant execute on function public.reconcile_purchase(uuid,uuid,uuid,jsonb,jsonb,uuid,boolean),
  public.record_expense_adjustment(uuid,uuid,uuid,text,text,text),
  public.set_finance_budget(uuid,uuid,date,text,text,text),
  public.finance_month_summary(uuid,date,text) to authenticated;

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') and
     not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime'
       and schemaname = 'public' and tablename = 'finance_changes') then
    alter publication supabase_realtime add table public.finance_changes;
  end if;
end;
$$;
