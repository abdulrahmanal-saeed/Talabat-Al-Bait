-- Task history exposes only explicit completion/reopen events for members.
create index household_task_history_lookup on public.household_task_changes(household_id,task_id,id desc)
  where kind in ('complete','reopen');

create function public.household_task_history(p_household uuid, p_task uuid)
returns table(kind text, recorded_at timestamptz, actor_id uuid)
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null or p_household is null or not public.is_household_member(p_household) then
    raise exception 'task household access denied' using errcode = '42501';
  end if;
  return query select c.kind, c.recorded_at, c.actor_id from public.household_task_changes c
    where c.household_id=p_household and c.task_id=p_task and c.kind in ('complete','reopen')
    order by c.id desc limit 50;
end;
$$;
revoke all on function public.household_task_history(uuid,uuid) from public, anon;
grant execute on function public.household_task_history(uuid,uuid) to authenticated;
