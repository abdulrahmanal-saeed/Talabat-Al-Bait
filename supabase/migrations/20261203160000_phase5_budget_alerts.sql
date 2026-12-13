create index finance_changes_expense_identity on public.finance_changes(household_id,record_id,id) where entity='expense';

-- Only published ledger changes can trigger alerts. The Finance RPC already
-- serializes writes per household; alert history and enqueue are transactional.
create function public.queue_finance_budget_alerts()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  v_month date;
  v_current_month date;
  v_currency text;
  v_day date;
  v_category text;
  v_budget record;
  v_level text;
  v_key text;
  v_member uuid;
  v_type constant text := 'budget_threshold';
begin
  if new.entity = 'receipt' then return new; end if;
  if new.entity = 'budget' then
    v_day := (new.payload->>'month_start')::date;
    v_currency := new.payload->>'currency';
  elsif new.entity = 'adjustment' then
    -- Refunds and downward corrections cannot newly cross a threshold.
    if (new.payload->>'delta_minor')::numeric <= 0 then return new; end if;
    select purchased_on, currency, category into v_day, v_currency, v_category
      from public.expenses where household_id=new.household_id
        and id=(new.payload->>'expense_id')::uuid;
  elsif new.entity = 'expense' then
    -- Linking an existing receipt/session does not add spending.
    if exists (select 1 from public.finance_changes c where c.household_id=new.household_id
        and c.entity='expense' and c.record_id=new.record_id and c.id<new.id) then return new; end if;
    v_day := (new.payload->>'purchased_on')::date;
    v_currency := new.payload->>'currency';
    v_category := new.payload->>'category';
  else
    return new;
  end if;
  v_month := date_trunc('month', v_day::timestamp)::date;
  select date_trunc('month', now() at time zone tz.name)::date into v_current_month
    from public.households h join pg_catalog.pg_timezone_names tz on tz.name=h.timezone
    where h.id=new.household_id;
  if v_month is null or v_month is distinct from v_current_month then return new; end if;

  for v_budget in
    with purchases as (
      select e.category, e.amount + coalesce(sum(a.delta),0) as effective
      from public.expenses e left join public.expense_adjustments a
        on a.household_id=e.household_id and a.expense_id=e.id
      where e.household_id=new.household_id and e.currency=v_currency
        and e.purchased_on>=v_month and e.purchased_on<(v_month+interval '1 month')::date
      group by e.id
    )
    select b.id,b.amount_limit,
      coalesce((select sum(p.effective) from purchases p where b.category='' or p.category=b.category),0) as spent
    from public.budgets b
    where b.household_id=new.household_id and b.month_start=v_month and b.currency=v_currency
      and (new.entity='budget' and b.id=new.record_id or new.entity<>'budget' and (b.category='' or b.category=v_category))
  loop
    v_level := case when v_budget.spent>v_budget.amount_limit then 'over'
      when v_budget.spent*5>=v_budget.amount_limit*4 then 'near' end;
    if v_level is null then continue; end if;
    v_key := 'budget-threshold:' || v_budget.id::text || ':';
    for v_member in
      select m.user_id from public.household_members m left join public.notification_preferences p
        on p.household_id=m.household_id and p.user_id=m.user_id
      where m.household_id=new.household_id and not (v_type=any(coalesce(p.muted_types,'{}')))
    loop
      if v_level='near' and exists (select 1 from public.notifications n
          where n.user_id=v_member and n.dedupe_key=v_key||'over') then continue; end if;
      -- Do not publish personal spending amounts, currency or categories
      -- to lock screens or the push provider.
      perform public.enqueue_notification(new.household_id,v_member,v_type,
        case when v_level='over' then 'الميزانية اتعدّت' else 'الميزانية قربت من الحد' end,
        'افتح الميزانية في طلبات البيت للتفاصيل.', jsonb_build_object('screen','budget'),
        v_key||v_level);
    end loop;
  end loop;
  return new;
end;
$$;
revoke all on function public.queue_finance_budget_alerts() from public, anon, authenticated;
create trigger finance_changes_budget_alerts after insert on public.finance_changes
  for each row execute function public.queue_finance_budget_alerts();
