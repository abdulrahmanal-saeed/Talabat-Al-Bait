-- A calendar day and optional wall-clock time, in the household timezone.
-- This migration does not schedule reminders or emit notifications.
alter table public.household_tasks
  add column due_on date check (due_on between date '1900-01-01' and date '2200-12-31'),
  add column due_time time check (due_time < time '24:00'),
  add check (due_time is null or due_on is not null);

create or replace function public.edit_household_task(
  p_household uuid, p_operation uuid, p_task uuid, p_revision int, p_details jsonb
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  title_value text;
  description_value text;
  notes_value text;
  category_value text;
  priority_value text;
  assignees_value uuid[];
  due_date_value date;
  due_time_value time;
  date_text text := p_details->>'due_on';
  time_text text := p_details->>'due_time';
  member_count int;
  request_value jsonb;
  prior jsonb;
  row_value public.household_tasks;
begin
  if actor is null or p_household is null or not public.is_household_member(p_household) then
    raise exception 'task household access denied' using errcode = '42501';
  end if;
  if p_operation is null or p_task is null or coalesce(p_revision,0) < 1
      or jsonb_typeof(p_details) is distinct from 'object' or octet_length(p_details::text) > 8000
      or jsonb_typeof(p_details->'assignees') is distinct from 'array' then
    raise exception 'invalid task details' using errcode = '22023';
  end if;
  title_value := regexp_replace(p_details->>'title', '^[[:space:]]+|[[:space:]]+$', '', 'g');
  description_value := nullif(btrim(p_details->>'description'), '');
  notes_value := nullif(btrim(p_details->>'notes'), '');
  category_value := nullif(btrim(p_details->>'category'), '');
  priority_value := nullif(btrim(p_details->>'priority'), '');
  if (char_length(title_value) between 1 and 120) is not true or char_length(description_value) > 500
      or char_length(notes_value) > 500 or char_length(category_value) > 60
      or (priority_value is not null and priority_value not in ('normal','high'))
      or jsonb_array_length(p_details->'assignees') > 50 then
    raise exception 'invalid task details' using errcode = '22023';
  end if;
  select coalesce(array_agg(distinct id order by id), '{}'::uuid[]) into assignees_value
    from (select value::uuid id from jsonb_array_elements_text(p_details->'assignees')) ids;
  request_value := jsonb_build_object('task',p_task,'action','edit','revision',p_revision,'details',p_details);
  perform pg_advisory_xact_lock(hashtextextended('household-tasks:' || p_household::text, 0));
  perform 1 from public.household_members where household_id=p_household and user_id=actor for key share;
  if not found then raise exception 'task household access denied' using errcode = '42501'; end if;
  select request into prior from public.household_task_operations
    where household_id=p_household and actor_id=actor and operation_id=p_operation;
  if found then
    if prior <> request_value then raise exception 'task operation already used for a different request' using errcode = '22023'; end if;
    return p_task;
  end if;
  perform 1 from public.household_members where household_id=p_household and user_id=any(assignees_value)
    order by user_id for key share;
  get diagnostics member_count = row_count;
  if member_count <> cardinality(assignees_value) then
    raise exception 'assigned member is not in this household' using errcode = '22023';
  end if;
  if p_details ? 'due_time' and not p_details ? 'due_on' then
    raise exception 'due time requires explicitly selecting a date' using errcode = '22023';
  end if;
  if date_text is not null and date_text !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' then
    raise exception 'invalid task due date' using errcode = '22023';
  end if;
  if time_text is not null and (date_text is null or time_text !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$') then
    raise exception 'invalid task due time' using errcode = '22023';
  end if;
  due_date_value := date_text::date;
  due_time_value := time_text::time;
  update public.household_tasks t set title=title_value, description=description_value, notes=notes_value,
    category=category_value, priority=priority_value, assignees=assignees_value,
    due_on=case when p_details ? 'due_on' then due_date_value else t.due_on end,
    due_time=case when p_details ? 'due_on' then due_time_value else t.due_time end,
    updated_at=now(), revision=t.revision+1
    where t.household_id=p_household and t.id=p_task and t.revision=p_revision returning * into row_value;
  if not found then raise exception 'task changed; review its current state' using errcode = '40001'; end if;
  insert into public.household_task_changes(household_id,task_id,actor_id,kind,payload)
    values(p_household,p_task,actor,'edit',to_jsonb(row_value));
  insert into public.household_task_operations values(p_household,actor,p_operation,request_value);
  return p_task;
end;
$$;
