-- In-app history is scoped to the current household and authenticated recipient.
create index notifications_recipient_history on public.notifications
  (household_id,user_id,created_at desc,id desc);
create index notifications_recipient_unread on public.notifications
  (household_id,user_id) where read_at is null;

drop policy notifications_select on public.notifications;
create policy notifications_select on public.notifications for select to authenticated
  using (user_id=(select auth.uid()) and household_id=(select public.current_user_household_id()));
drop policy notifications_update_read on public.notifications;
revoke insert,update,delete on public.notifications from anon,authenticated;
revoke update(read_at) on public.notifications from anon,authenticated;

create function public.notification_inbox(p_household uuid, p_before_time timestamptz default null,
  p_before_id uuid default null, p_limit int default 30)
returns table(id uuid,kind text,created_at timestamptz,read_at timestamptz)
language plpgsql stable security definer set search_path='' as $$
begin
  if auth.uid() is null or p_household is null or not public.is_household_member(p_household) then
    raise exception 'notification household access denied' using errcode='42501';
  end if;
  if (p_limit between 1 and 50 and num_nonnulls(p_before_time,p_before_id) in (0,2)) is not true then
    raise exception 'invalid notification page' using errcode='22023';
  end if;
  return query select n.id,n.type,n.created_at,n.read_at from public.notifications n
  where n.household_id=p_household and n.user_id=auth.uid()
    and (p_before_time is null or (n.created_at,n.id)<(p_before_time,p_before_id))
  order by n.created_at desc,n.id desc limit p_limit;
end;
$$;

create function public.notification_unread_count(p_household uuid) returns bigint
language plpgsql stable security definer set search_path='' as $$
begin
  if auth.uid() is null or p_household is null or not public.is_household_member(p_household) then
    raise exception 'notification household access denied' using errcode='42501';
  end if;
  return (select count(*) from public.notifications n where n.household_id=p_household
    and n.user_id=auth.uid() and n.read_at is null);
end;
$$;

create function public.mark_notification_inbox_read(p_household uuid,p_id uuid default null) returns bigint
language plpgsql security definer set search_path='' as $$
declare
  v_count bigint;
begin
  if auth.uid() is null then
    raise exception 'notification household access denied' using errcode='42501';
  end if;
  perform 1 from public.household_members where household_id=p_household and user_id=auth.uid() for key share;
  if not found then raise exception 'notification household access denied' using errcode='42501'; end if;
  update public.notifications n set read_at=statement_timestamp()
  where n.household_id=p_household and n.user_id=auth.uid() and n.read_at is null
    and (p_id is null or n.id=p_id);
  get diagnostics v_count=row_count;
  return v_count;
end;
$$;

-- Preserve the old RPC name while binding it to the current household.
create or replace function public.mark_notification_read(p_id uuid) returns void
language plpgsql security definer set search_path='' as $$
begin
  if p_id is not null and public.current_user_household_id() is not null then
    perform public.mark_notification_inbox_read(public.current_user_household_id(),p_id);
  end if;
end;
$$;
revoke all on function public.notification_inbox(uuid,timestamptz,uuid,int),
  public.notification_unread_count(uuid),public.mark_notification_inbox_read(uuid,uuid) from public,anon;
grant execute on function public.notification_inbox(uuid,timestamptz,uuid,int),
  public.notification_unread_count(uuid),public.mark_notification_inbox_read(uuid,uuid) to authenticated;
