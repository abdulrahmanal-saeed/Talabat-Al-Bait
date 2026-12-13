alter table public.household_tasks
  add column description text check (char_length(description) between 1 and 500),
  add column notes text check (char_length(notes) between 1 and 500),
  add column category text check (char_length(category) between 1 and 60),
  add column priority text check (priority in ('normal','high')),
  add column assignees uuid[] not null default '{}';

alter table public.household_task_changes drop constraint household_task_changes_kind_check;
alter table public.household_task_changes add check (kind in ('create','complete','reopen','edit'));

create function public.edit_household_task(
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
  update public.household_tasks t set title=title_value, description=description_value, notes=notes_value,
    category=category_value, priority=priority_value, assignees=assignees_value, updated_at=now(), revision=t.revision+1
    where t.household_id=p_household and t.id=p_task and t.revision=p_revision returning * into row_value;
  if not found then raise exception 'task changed; review its current state' using errcode = '40001'; end if;
  insert into public.household_task_changes(household_id,task_id,actor_id,kind,payload)
    values(p_household,p_task,actor,'edit',to_jsonb(row_value));
  insert into public.household_task_operations values(p_household,actor,p_operation,request_value);
  return p_task;
end;
$$;
revoke all on function public.edit_household_task(uuid,uuid,uuid,int,jsonb) from public, anon;
grant execute on function public.edit_household_task(uuid,uuid,uuid,int,jsonb) to authenticated;
