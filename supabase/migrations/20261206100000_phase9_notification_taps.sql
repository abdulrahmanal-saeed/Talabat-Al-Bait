-- A push delivery hint grants no access. Resolve only a current recipient row.
create function public.notification_inbox_entry(p_household uuid,p_id uuid)
returns table(id uuid,kind text,created_at timestamptz,read_at timestamptz)
language plpgsql stable security definer set search_path='' as $$
begin
  if auth.uid() is null or p_household is null or not public.is_household_member(p_household) then
    raise exception 'notification household access denied' using errcode='42501';
  end if;
  return query select n.id,n.type,n.created_at,n.read_at from public.notifications n
    where n.household_id=p_household and n.user_id=auth.uid() and n.id=p_id;
end;
$$;
revoke all on function public.notification_inbox_entry(uuid,uuid) from public,anon;
grant execute on function public.notification_inbox_entry(uuid,uuid) to authenticated;
