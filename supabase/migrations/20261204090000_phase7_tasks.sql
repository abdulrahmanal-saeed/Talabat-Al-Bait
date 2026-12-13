-- Shared task base. RPC retries use the same operation ID and exact request.
create table public.household_tasks (
  household_id uuid not null references public.households(id) on delete cascade,
  id uuid not null,
  title text not null check (char_length(title) between 1 and 120),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  completed_by uuid references auth.users(id) on delete set null,
  completed_at timestamptz,
  revision int not null default 1 check (revision > 0),
  primary key (household_id, id)
);
create table public.household_task_changes (
  id bigint generated always as identity primary key,
  household_id uuid not null references public.households(id) on delete cascade,
  task_id uuid not null,
  actor_id uuid references auth.users(id) on delete set null,
  kind text not null check (kind in ('create','complete','reopen')),
  recorded_at timestamptz not null default now(),
  payload jsonb not null,
  foreign key (household_id, task_id) references public.household_tasks(household_id, id) on delete cascade
);
create index household_task_changes_cursor on public.household_task_changes(household_id,id);
create table public.household_task_operations (
  household_id uuid not null references public.households(id) on delete cascade,
  actor_id uuid not null references auth.users(id) on delete cascade,
  operation_id uuid not null,
  request jsonb not null,
  primary key (household_id, actor_id, operation_id)
);

alter table public.household_tasks enable row level security;
alter table public.household_task_changes enable row level security;
alter table public.household_task_operations enable row level security;
revoke all on public.household_tasks, public.household_task_changes, public.household_task_operations from public, anon, authenticated;
grant select on public.household_task_changes to authenticated;
create policy household_task_changes_member on public.household_task_changes for select to authenticated
  using (household_id = (select public.current_user_household_id()));

create function public.apply_household_task(
  p_household uuid, p_operation uuid, p_task uuid, p_action text,
  p_title text default null, p_revision int default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  title_value text := regexp_replace(p_title, '^[[:space:]]+|[[:space:]]+$', '', 'g');
  op_request jsonb;
  prior jsonb;
  row_value public.household_tasks;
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
  insert into public.household_task_operations values(p_household,actor,p_operation,op_request);
  return p_task;
end;
$$;
revoke all on function public.apply_household_task(uuid,uuid,uuid,text,text,int) from public, anon;
grant execute on function public.apply_household_task(uuid,uuid,uuid,text,text,int) to authenticated;

do $$ begin
  if exists (select 1 from pg_publication where pubname='supabase_realtime') and not exists (
    select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='household_task_changes'
  ) then alter publication supabase_realtime add table public.household_task_changes; end if;
end $$;
