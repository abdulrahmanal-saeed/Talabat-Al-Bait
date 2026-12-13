-- Optional recurrence only advances on confirmed completion, never on a timer.
alter table public.household_tasks
  add column repeat_rule text check (repeat_rule in ('daily','weekly','monthly','custom')),
  add column repeat_days int check (repeat_days between 1 and 365),
  add column repeat_anchor_day int check (repeat_anchor_day between 1 and 31),
  add column previous_occurrence uuid,
  add unique (household_id,previous_occurrence),
  add check (repeat_rule is null or due_on is not null),
  add check ((repeat_rule is not distinct from 'custom') = (repeat_days is not null)),
  add check ((repeat_rule is not distinct from 'monthly') = (repeat_anchor_day is not null));
alter table public.household_task_changes drop constraint household_task_changes_kind_check;
alter table public.household_task_changes add check (kind in ('create','complete','reopen','edit','repeat'));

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
  repeat_text text := p_details->>'repeat_rule';
  days_text text := p_details->>'repeat_days';
  repeat_days_value int;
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
  if p_details ? 'repeat_rule' then
    if repeat_text is not null and repeat_text not in ('daily','weekly','monthly','custom') then
      raise exception 'invalid task repeat rule' using errcode = '22023';
    end if;
    if repeat_text = 'custom' then
      if (days_text ~ '^[0-9]{1,3}$') is not true then
        raise exception 'enter a repeat interval in days' using errcode = '22023';
      end if;
      repeat_days_value := days_text::int;
      if repeat_days_value not between 1 and 365 then
        raise exception 'repeat interval must be 1 to 365 days' using errcode = '22023';
      end if;
    elsif days_text is not null then
      raise exception 'custom days require custom repeat' using errcode = '22023';
    end if;
  elsif p_details ? 'repeat_days' then
    raise exception 'repeat days require a repeat rule' using errcode = '22023';
  end if;
  update public.household_tasks t set title=title_value, description=description_value, notes=notes_value,
    category=category_value, priority=priority_value, assignees=assignees_value,
    due_on=case when p_details ? 'due_on' then due_date_value else t.due_on end,
    due_time=case when p_details ? 'due_on' then due_time_value else t.due_time end,
    repeat_rule=case when p_details ? 'repeat_rule' then repeat_text
      when p_details ? 'due_on' and due_date_value is null then null else t.repeat_rule end,
    repeat_days=case when p_details ? 'repeat_rule' then repeat_days_value
      when p_details ? 'due_on' and due_date_value is null then null else t.repeat_days end,
    repeat_anchor_day=case
      when (case when p_details ? 'repeat_rule' then repeat_text else t.repeat_rule end) = 'monthly'
        and (case when p_details ? 'due_on' then due_date_value else t.due_on end) is not null then
        case when t.repeat_rule = 'monthly' and not (p_details ? 'due_on' and due_date_value is distinct from t.due_on)
          then t.repeat_anchor_day else extract(day from coalesce(due_date_value,t.due_on))::int end
      else null end,
    updated_at=now(), revision=t.revision+1
    where t.household_id=p_household and t.id=p_task and t.revision=p_revision returning * into row_value;
  if not found then raise exception 'task changed; review its current state' using errcode = '40001'; end if;
  insert into public.household_task_changes(household_id,task_id,actor_id,kind,payload)
    values(p_household,p_task,actor,'edit',to_jsonb(row_value));
  insert into public.household_task_operations values(p_household,actor,p_operation,request_value);
  return p_task;
end;
$$;

create or replace function public.apply_household_task(
  p_household uuid, p_operation uuid, p_task uuid, p_action text,
  p_title text default null, p_revision int default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  title_value text := regexp_replace(p_title, '^[[:space:]]+|[[:space:]]+$', '', 'g');
  op_request jsonb;
  prior jsonb;
  row_value public.household_tasks;
  successor public.household_tasks;
  next_due date;
  month_start date;
begin
  if actor is null or p_household is null or not public.is_household_member(p_household) then
    raise exception 'task household access denied' using errcode = '42501';
  end if;
  if p_operation is null or p_task is null or p_action is null or p_action not in ('create','complete','reopen')
     or (p_action = 'create' and ((char_length(title_value) between 1 and 120) is not true or p_revision is not null))
     or (p_action <> 'create' and (p_title is not null or coalesce(p_revision,0) <= 0)) then
    raise exception 'invalid task request' using errcode = '22023';
  end if;
  op_request := jsonb_build_object('task',p_task,'action',p_action,'title',title_value,'revision',p_revision);
  perform pg_advisory_xact_lock(hashtextextended('household-tasks:' || p_household::text, 0));
  perform 1 from public.household_members where household_id=p_household and user_id=actor for key share;
  if not found then raise exception 'task household access denied' using errcode = '42501'; end if;

  select request into prior from public.household_task_operations
    where household_id=p_household and actor_id=actor and operation_id=p_operation;
  if found then
    if prior <> op_request then
      raise exception 'task operation already used for a different request' using errcode = '22023';
    end if;
    return p_task;
  end if;

  if p_action = 'create' then
    insert into public.household_tasks(household_id,id,title,created_by)
      values(p_household,p_task,title_value,actor) returning * into row_value;
  else
    update public.household_tasks t set
      completed_by = case when p_action = 'complete' then actor end,
      completed_at = case when p_action = 'complete' then now() end,
      updated_at = now(), revision = revision + 1
    where t.household_id = p_household and t.id = p_task and t.revision = p_revision
      and ((p_action = 'complete' and t.completed_at is null) or (p_action = 'reopen' and t.completed_at is not null))
    returning * into row_value;
    if not found then
      raise exception 'task changed; review its current state' using errcode = '40001';
    end if;
  end if;
  insert into public.household_task_changes(household_id,task_id,actor_id,kind,payload)
    values(p_household,p_task,actor,p_action,to_jsonb(row_value));
  if p_action = 'complete' and row_value.repeat_rule is not null then
    if row_value.repeat_rule = 'monthly' then
      month_start := (date_trunc('month', row_value.due_on::timestamp) + interval '1 month')::date;
      next_due := month_start + least(row_value.repeat_anchor_day,
        extract(day from (month_start + interval '1 month - 1 day'))::int) - 1;
    else
      next_due := row_value.due_on + case row_value.repeat_rule
        when 'daily' then 1 when 'weekly' then 7 else row_value.repeat_days end;
    end if;
    if next_due <= date '2200-12-31' then
      insert into public.household_tasks(household_id,id,title,created_by,description,notes,category,
        priority,assignees,due_on,due_time,repeat_rule,repeat_days,repeat_anchor_day,previous_occurrence)
      values (p_household,gen_random_uuid(),row_value.title,actor,row_value.description,row_value.notes,
        row_value.category,row_value.priority,array(select user_id from public.household_members
          where household_id=p_household and user_id=any(row_value.assignees) order by user_id),
        next_due,row_value.due_time,row_value.repeat_rule,row_value.repeat_days,row_value.repeat_anchor_day,p_task)
      on conflict (household_id,previous_occurrence) do nothing returning * into successor;
      if successor.id is not null then
        insert into public.household_task_changes(household_id,task_id,actor_id,kind,payload)
          values(p_household,successor.id,actor,'repeat',to_jsonb(successor));
      end if;
    end if;
  end if;
  insert into public.household_task_operations values(p_household,actor,p_operation,op_request);
  return p_task;
end;
$$;
