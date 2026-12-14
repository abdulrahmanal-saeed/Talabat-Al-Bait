-- New Supabase projects do not expose new tables automatically. Match the
-- direct app and Edge Worker calls while leaving write RPCs and RLS intact.
grant select on public.households, public.household_members, public.profiles,
  public.notification_preferences to authenticated;
-- Invitation cards do not read the hash or creator. created_at is used for sorting.
grant select (id, household_id, expires_at, revoked_at, accepted_at, created_at)
  on public.household_invitations to authenticated;

-- The worker polls via locked, service-only RPCs. The only direct write is
-- discarding an invalid device target by ID. Never grant queue or secret data.
grant select (household_id, user_id, role) on public.household_members to service_role;
grant select (household_id, user_id, muted_types, quiet_start, quiet_end)
  on public.notification_preferences to service_role;
grant select (id, timezone) on public.households to service_role;
grant select (id, household_id, user_id, token, target_kind), delete
  on public.device_tokens to service_role;
