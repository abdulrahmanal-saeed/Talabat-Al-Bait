-- Preference changes are scoped, versioned, and never rewrite inbox history.
create function public.save_notification_preferences(p_household uuid,p_actor uuid,
  p_expected timestamptz,p_muted text[],p_start time,p_end time) returns void
language plpgsql security definer set search_path='' as $$
declare
  v_live timestamptz;
begin
  if auth.uid() is null or auth.uid() is distinct from p_actor then
    raise exception 'notification preferences account changed' using errcode='42501';
  end if;
  perform 1 from public.household_members where household_id=p_household and user_id=p_actor for key share;
  if not found then raise exception 'notification preferences household changed' using errcode='42501'; end if;
  if p_muted is null or cardinality(p_muted)>32 or exists(
    select 1 from unnest(p_muted) as t(kind) where kind is null or kind !~ '^[a-z][a-z0-9_]{0,59}$'
  ) or ((p_start is null) <> (p_end is null)) or p_start=p_end
    or p_start=time '24:00' or p_end=time '24:00'
    or extract(second from p_start)<>0 or extract(second from p_end)<>0 then
    raise exception 'invalid notification preferences' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('notification-preferences:'||p_household::text||':'||p_actor::text,0));
  select updated_at into v_live from public.notification_preferences where household_id=p_household and user_id=p_actor;
  if v_live is distinct from p_expected then raise exception 'notification preferences changed' using errcode='40001'; end if;
  insert into public.notification_preferences(household_id,user_id,muted_types,quiet_start,quiet_end,updated_at)
    values(p_household,p_actor,p_muted,p_start,p_end,clock_timestamp())
  on conflict(household_id,user_id) do update set muted_types=excluded.muted_types,
    quiet_start=excluded.quiet_start,quiet_end=excluded.quiet_end,
    updated_at=greatest(excluded.updated_at,notification_preferences.updated_at+interval '1 microsecond');
end;
$$;
revoke all on function public.save_notification_preferences(uuid,uuid,timestamptz,text[],time,time) from public,anon;
grant execute on function public.save_notification_preferences(uuid,uuid,timestamptz,text[],time,time) to authenticated;
revoke insert,update,delete on public.notification_preferences from public,anon,authenticated;
