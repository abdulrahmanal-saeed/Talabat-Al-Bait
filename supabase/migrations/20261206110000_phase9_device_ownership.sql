alter table public.device_tokens add column target_kind text not null default 'token'
  check(target_kind in ('token','fid'));

-- Explicit scope prevents an in-flight write from binding to a new session.
create function public.bind_notification_installation(p_household uuid,p_actor uuid,
  p_fid text,p_platform text,p_previous text default null) returns void
language plpgsql security definer set search_path='' as $$
begin
  if auth.uid() is null or auth.uid() is distinct from p_actor then
    raise exception 'notification installation account changed' using errcode='42501';
  end if;
  if (char_length(p_fid) between 1 and 512 and p_fid=btrim(p_fid)
      and p_platform in ('android','ios')) is not true then
    raise exception 'invalid notification installation' using errcode='22023';
  end if;
  perform 1 from public.household_members where household_id=p_household and user_id=p_actor for key share;
  if not found then raise exception 'notification installation household changed' using errcode='42501'; end if;
  perform pg_advisory_xact_lock(hashtextextended('notification-installations',0));
  delete from public.device_tokens t where (t.token=p_fid and (t.household_id<>p_household or t.user_id<>p_actor))
    or (p_previous is distinct from p_fid and t.token=p_previous and t.household_id=p_household and t.user_id=p_actor);
  insert into public.device_tokens(household_id,user_id,token,platform,target_kind,last_seen_at)
    values(p_household,p_actor,p_fid,p_platform,'fid',now())
    on conflict(token) do update set last_seen_at=excluded.last_seen_at,target_kind='fid'
    where device_tokens.household_id=p_household and device_tokens.user_id=p_actor;
end;
$$;

create function public.release_notification_installation(p_actor uuid,p_fid text) returns void
language plpgsql security definer set search_path='' as $$
begin
  if auth.uid() is null or auth.uid() is distinct from p_actor then
    raise exception 'notification installation account changed' using errcode='42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('notification-installations',0));
  delete from public.device_tokens t where t.user_id=p_actor and t.token=p_fid;
end;
$$;
revoke all on function public.bind_notification_installation(uuid,uuid,text,text,text),
  public.release_notification_installation(uuid,text) from public,anon;
grant execute on function public.bind_notification_installation(uuid,uuid,text,text,text),
  public.release_notification_installation(uuid,text) to authenticated;
