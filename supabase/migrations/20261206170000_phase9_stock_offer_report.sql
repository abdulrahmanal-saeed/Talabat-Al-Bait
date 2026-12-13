-- Each scan reads current confirmed state, not historical movement events.
-- Expiry uses the saved date and the same household-local calendar as the app.
create function public.household_summary_reminder_candidates(p_now timestamptz)
returns table(home uuid, recipient uuid, kind text, event_key text)
language sql stable set search_path='' as $$
  with homes as (
    select h.id, h.created_at at time zone coalesce(tz.name,'UTC') as created_local,
      p_now at time zone coalesce(tz.name,'UTC') as local_now
    from public.households h left join pg_catalog.pg_timezone_names tz on tz.name=h.timezone
  ), days as (
    select h.id,h.local_now::date as today,h.created_local::date as created_day,
      date_trunc('month',h.local_now)::date as this_month,
      date_trunc('week',h.local_now)::date as this_week
    from homes h where h.local_now::time >= time '09:00'
  ), events as (
    -- At most one generic pantry notice per household/week. Compare only
    -- usable stock with explicitly configured positive item thresholds.
    select d.id as household, 'stock_low'::text as kind, d.this_week::text as key
    from days d where exists(
      select 1 from public.inventory_items i where i.household_id=d.id and i.low_stock_threshold is not null
        and i.low_stock_threshold >= coalesce((select sum(b.quantity) from public.inventory_batches b
          where (b.household_id,b.item_id)=(i.household_id,i.id) and b.depleted_at is null
            and (b.expires_on is null or b.expires_on>=d.today)),0)
    )
    union all
    select d.id,'stock_expiring',d.today::text from days d where exists(
      select 1 from public.inventory_batches b where b.household_id=d.id
        and b.depleted_at is null and b.expires_on=d.today
    )
    union all
    select d.id,'offer_expiring',d.today::text from days d where exists(
      select 1 from public.household_offers o where o.household_id=d.id and o.expires_on=d.today
        and (o.starts_on is null or o.starts_on<=d.today)
    )
    union all
    -- The existing report renders from live confirmed records. The event
    -- points users to it; this does not create or freeze a finance snapshot.
    select d.id,'month_report',(d.this_month-interval '1 month')::date::text from days d
    where d.today<d.this_month+7 and d.created_day<d.this_month
  )
  select e.household,m.user_id,e.kind,e.kind||':'||e.household::text||':'||e.key
  from events e join public.household_members m on m.household_id=e.household
  left join public.notification_preferences p on p.household_id=m.household_id and p.user_id=m.user_id
  where not(e.kind=any(coalesce(p.muted_types,'{}')))
$$;

create function public.process_household_summary_reminders(p_batch int default 100) returns integer
language plpgsql security definer set search_path='' as $$
declare candidate record; processed integer:=0;
begin
  if p_batch is null or p_batch not between 1 and 100 then
    raise exception 'invalid household reminder batch' using errcode='22023';
  end if;
  if not pg_try_advisory_xact_lock(hashtextextended('process-household-summary-reminders',0)) then return 0; end if;
  for candidate in select c.* from public.household_summary_reminder_candidates(statement_timestamp()) c
    where not exists(select 1 from public.notifications n where n.user_id=c.recipient and n.dedupe_key=c.event_key)
    order by c.home,c.kind,c.event_key,c.recipient limit p_batch
  loop
    perform public.enqueue_notification(candidate.home,candidate.recipient,candidate.kind,
      'طلبات البيت','تحديث في البيت','{}'::jsonb,candidate.event_key);
    processed:=processed+1;
  end loop;
  return processed;
end;
$$;
revoke all on function public.household_summary_reminder_candidates(timestamptz),public.process_household_summary_reminders(int)
  from public,anon,authenticated,service_role;
grant execute on function public.process_household_summary_reminders(int) to service_role;
