-- Phase 2 follow-up: quiet-hours deferral for the push worker.
-- The worker (supabase/functions/send-notifications) calls this when the
-- recipient is inside their quiet hours: the job goes back to pending at the
-- quiet-window end WITHOUT consuming a retry attempt (claim already counted
-- one, so it is given back here).

create or replace function public.defer_notification_job(
  p_id uuid,
  p_until timestamptz
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.notification_queue q
  set status = 'pending',
      next_attempt_at = p_until,
      locked_until = null,
      attempts = greatest(q.attempts - 1, 0)
  where q.id = p_id;
end;
$$;

revoke all on function public.defer_notification_job(uuid, timestamptz) from public, anon, authenticated;
grant execute on function public.defer_notification_job(uuid, timestamptz) to service_role;
