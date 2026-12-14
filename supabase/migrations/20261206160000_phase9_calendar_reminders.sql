create index food_meals_uncooked_calendar_idx on public.food_meals(household_id,meal_day)
  where cooked_at is null;
create index household_tasks_open_calendar_idx on public.household_tasks(household_id,due_on)
  where completed_at is null and due_on is not null;

-- Look only at live unfinished records in current household-local windows.
-- A retry never emits again and a worker outage never replays older days.
create function public.calendar_reminder_candidates(p_now timestamptz)
returns table(home uuid, recipient uuid, kind text, event_key text)
language sql stable set search_path='' as $$
  with homes as (
    select h.id, coalesce(tz.name,'UTC') as zone, p_now at time zone coalesce(tz.name,'UTC') as local_now
    from public.households h left join pg_catalog.pg_timezone_names tz on tz.name=h.timezone
  ), task_dates as (
    select t.household_id, t.id, t.assignees, t.due_on, t.due_time, h.local_now,h.zone,
      case when t.due_time is null then (t.due_on+1)::timestamp else t.due_on+t.due_time end as deadline
    from public.household_tasks t join homes h on h.id=t.household_id
    where t.completed_at is null and t.due_on between h.local_now::date-1 and h.local_now::date+1
  ), events as (
    select m.household_id, 'meal_upcoming'::text as kind,
      m.id::text||':'||m.meal_day::text as event_key, null::uuid[] as recipients
    from public.food_meals m join homes h on h.id=m.household_id
    where m.cooked_at is null and m.meal_day=h.local_now::date+1
    union all
    select t.household_id, k.kind, t.id::text||':'||t.due_on::text||':'||coalesce(t.due_time::text,'date'),
      nullif(t.assignees,'{}'::uuid[])
    from task_dates t
    cross join lateral (select case
      when (t.due_time is null and t.due_on=t.local_now::date)
        or (t.due_time is not null and t.deadline>t.local_now and t.deadline<=t.local_now+interval '24 hours')
        then 'task_due'
      when t.deadline<=t.local_now and t.deadline>t.local_now-interval '24 hours' then 'task_overdue'
      else null end as kind) k
    where k.kind is not null and not(k.kind='task_overdue' and exists(
      select 1 from public.household_task_changes c
      where c.household_id=t.household_id and c.task_id=t.id and c.kind='restore'
        and (c.recorded_at at time zone t.zone)>=t.deadline
        and not exists(select 1 from public.household_task_changes edit where edit.household_id=c.household_id
          and edit.task_id=c.task_id and edit.id>c.id and edit.kind='edit'
          and (edit.payload->>'due_on' is distinct from c.payload->>'due_on'
            or edit.payload->>'due_time' is distinct from c.payload->>'due_time'))
    ))
  )
  select e.household_id,m.user_id,e.kind,e.kind||':'||e.household_id::text||':'||e.event_key
  from events e join public.household_members m on m.household_id=e.household_id
    and (e.recipients is null or m.user_id=any(e.recipients))
  left join public.notification_preferences p on p.household_id=m.household_id and p.user_id=m.user_id
  where not(e.kind=any(coalesce(p.muted_types,'{}')))
$$;

create function public.process_calendar_reminders(p_batch int default 100) returns integer
language plpgsql security definer set search_path='' as $$
declare candidate record; processed integer:=0;
begin
  if p_batch is null or p_batch not between 1 and 100 then
    raise exception 'invalid calendar reminder batch' using errcode='22023';
  end if;
  if not pg_try_advisory_xact_lock(hashtextextended('process-calendar-reminders',0)) then return 0; end if;
  for candidate in select c.* from public.calendar_reminder_candidates(statement_timestamp()) c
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
revoke all on function public.calendar_reminder_candidates(timestamptz),public.process_calendar_reminders(int)
  from public,anon,authenticated,service_role;
grant execute on function public.process_calendar_reminders(int) to service_role;
