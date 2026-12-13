alter table public.notification_preferences add column group_shopping boolean not null default false;

create function public.save_notification_delivery_preferences(p_household uuid,p_actor uuid,
  p_expected timestamptz,p_muted text[],p_start time,p_end time,p_group_shopping boolean) returns void
language plpgsql security definer set search_path='' as $$
begin
  if p_group_shopping is null then raise exception 'shopping delivery mode required' using errcode='22023'; end if;
  perform public.save_notification_preferences(p_household,p_actor,p_expected,p_muted,p_start,p_end);
  update public.notification_preferences set group_shopping=p_group_shopping
    where household_id=p_household and user_id=p_actor;
end;
$$;
revoke all on function public.save_notification_delivery_preferences(uuid,uuid,timestamptz,text[],time,time,boolean) from public,anon;
grant execute on function public.save_notification_delivery_preferences(uuid,uuid,timestamptz,text[],time,time,boolean) to authenticated;

create or replace function public.enqueue_notification(
  p_household uuid,
  p_user uuid,
  p_type text,
  p_title text,
  p_body text,
  p_data jsonb default '{}'::jsonb,
  p_dedupe_key text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_notification uuid;
  v_queue_key text;
  v_ready timestamptz := now();
  v_bucket timestamptz;
begin
  insert into public.notifications
    (household_id, user_id, type, title, body, data, dedupe_key)
  values (p_household, p_user, p_type, p_title, p_body, p_data, p_dedupe_key)
  on conflict (user_id, dedupe_key) do nothing
  returning id into v_notification;
  if v_notification is null then
    select n.id into v_notification
    from public.notifications n
    where n.user_id = p_user and n.dedupe_key = p_dedupe_key;
    return v_notification;
  end if;
  v_queue_key := coalesce(p_dedupe_key,v_notification::text);
  -- Keep individual history rows but queue at most one push per recipient,
  -- household and five-minute window for routine shopping additions.
  if p_type='shopping_item_added' and exists(select 1 from public.notification_preferences p
    where p.household_id=p_household and p.user_id=p_user and p.group_shopping) then
    v_bucket := date_bin(interval '5 minutes',statement_timestamp(),timestamptz '2000-01-01 00:00:00+00');
    v_ready := v_bucket + interval '5 minutes';
    v_queue_key := 'shopping-group:'||p_household::text||':'||extract(epoch from v_bucket)::bigint::text;
  end if;
  insert into public.notification_queue
    (household_id, user_id, notification_id, dedupe_key,
     type, title, body, data, next_attempt_at)
  values (
    p_household, p_user, v_notification,
    v_queue_key,
    p_type, p_title, p_body, p_data, v_ready
  )
  on conflict (user_id, dedupe_key) do nothing;
  return v_notification;
end;
$$;
