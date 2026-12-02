-- Phase 2 follow-up: event-driven worker wake + dedicated worker secret
-- (owner review round 2, 2026-12-02).
--
-- 1. worker_config: server-only key/value table holding the Edge Function
--    URL and the dedicated WORKER_SECRET. No client grants, RLS enabled with
--    no policies: only SECURITY DEFINER functions (and the SQL editor /
--    service role) can read it. The secret never goes to GitHub with the
--    powerful service-role key; the cron workflow and this trigger use only
--    WORKER_SECRET, and the Edge Function rejects anything else.
-- 2. pg_net trigger: every new queue row immediately POSTs to the
--    send-notifications Edge Function (event-driven delivery). The 5-minute
--    GitHub Actions cron stays as the recovery path only.
-- 3. complete_notification_job keeps an informational p_error note even on
--    success, so partial delivery failures across multiple device tokens
--    are recorded instead of silently dropped.

create extension if not exists pg_net;

create table public.worker_config (
  key text primary key,
  value text not null
);

alter table public.worker_config enable row level security;
-- No policies and no grants: clients (anon/authenticated) cannot read it.
revoke all on public.worker_config from public, anon, authenticated;

-- Wake the worker for each newly queued job. Best effort: if the config
-- rows are missing the job simply waits for the cron recovery pass.
create or replace function public.trigger_notification_worker()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_secret text;
begin
  select c.value into v_url from public.worker_config c where c.key = 'function_url';
  select c.value into v_secret from public.worker_config c where c.key = 'worker_secret';
  if v_url is null or v_secret is null then
    return new;
  end if;
  perform net.http_post(
    url := v_url,
    headers := jsonb_build_object(
      'content-type', 'application/json',
      'authorization', 'Bearer ' || v_secret
    ),
    body := '{}'::jsonb
  );
  return new;
end;
$$;

create trigger notification_queue_wake_worker
  after insert on public.notification_queue
  for each row execute function public.trigger_notification_worker();

revoke all on function public.trigger_notification_worker() from public, anon, authenticated;

-- complete_notification_job: a success may still carry an informational
-- note (e.g. "delivered to 1/2 devices; one token deleted"). Failures are
-- unchanged: exponential backoff with jitter, dead-letter at max_attempts.
create or replace function public.complete_notification_job(
  p_id uuid,
  p_success boolean,
  p_error text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_success then
    update public.notification_queue q
    set status = 'sent', sent_at = now(), locked_until = null,
        last_error = p_error
    where q.id = p_id;
  else
    update public.notification_queue q
    set status = case when q.attempts >= q.max_attempts
                      then 'dead'::public.notification_status
                      else 'pending'::public.notification_status end,
        locked_until = null,
        last_error = p_error,
        next_attempt_at = now()
          + (interval '1 minute' * power(2, q.attempts))
          + (interval '1 second' * floor(random() * 30))
    where q.id = p_id;
  end if;
end;
$$;

revoke all on function public.complete_notification_job(uuid, boolean, text) from public, anon, authenticated;
grant execute on function public.complete_notification_job(uuid, boolean, text) to service_role;

-- After applying, the owner inserts the two config rows (supabase/README.md):
--   insert into public.worker_config (key, value) values
--     ('function_url', 'https://<project-ref>.supabase.co/functions/v1/send-notifications'),
--     ('worker_secret', '<his own generated secret>');
-- Until both exist the trigger is a no-op and the cron recovery delivers.
