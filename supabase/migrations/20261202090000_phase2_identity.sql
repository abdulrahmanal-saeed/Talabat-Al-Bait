-- Phase 2: identity, households, invitations, roles, device tokens,
-- notification history + queue. Design: DATABASE_SCHEMA.md and
-- docs/PHASE0_AMENDMENTS.md section 2 (database security).
--
-- Conventions enforced here:
--   * UUID PKs; every private table carries household_id with
--     UNIQUE (household_id, id) so children can use composite FKs later.
--   * UTC timestamps (timestamptz, default now()).
--   * RLS enabled on every table; no public tables.
--   * One household per user, enforced by a unique index.
--   * System tables (notification_queue, invitation_attempts) have no client
--     write policies; access is RPC-only.
--   * Privileged functions: SECURITY DEFINER, SET search_path = '',
--     schema-qualified names (pgcrypto lives in the extensions schema),
--     membership/role checked first.
--
-- Apply with `supabase db push` or the SQL editor (see supabase/README.md).

create extension if not exists pgcrypto with schema extensions;

-- ---------------------------------------------------------------------------
-- Roles
-- ---------------------------------------------------------------------------
create type public.household_role as enum ('owner', 'admin', 'member');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.households (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 80),
  currency text not null default 'AED',
  timezone text not null default 'Asia/Dubai',
  created_by uuid not null references auth.users (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.household_members (
  household_id uuid not null references public.households (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role public.household_role not null default 'member',
  joined_at timestamptz not null default now(),
  primary key (household_id, user_id)
);

-- One household per user (owner decision), enforced at the database level so
-- concurrent RPC calls cannot bypass it.
create unique index household_members_one_per_user
  on public.household_members (user_id);

create table public.household_invitations (
  household_id uuid not null references public.households (id) on delete cascade,
  id uuid not null default gen_random_uuid(),
  -- sha256 hex of the plaintext code; the code itself is shown once at
  -- creation and never stored.
  code_hash text not null unique,
  created_by uuid not null references auth.users (id),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  revoked_at timestamptz,
  accepted_at timestamptz,
  accepted_by uuid references auth.users (id),
  primary key (id),
  unique (household_id, id)
);

-- Rate limiting for code guesses. System table: no client policies.
create table public.invitation_attempts (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id),
  attempted_at timestamptz not null default now(),
  success boolean not null
);

create table public.device_tokens (
  household_id uuid not null references public.households (id) on delete cascade,
  id uuid not null default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  platform text not null check (platform in ('android', 'ios')),
  token text not null unique,
  created_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  primary key (id),
  unique (household_id, id)
);

-- In-app history. Written before any push attempt (fallback channel).
-- dedupe_key makes enqueue_notification idempotent per recipient for BOTH
-- the history row and the queue job.
create table public.notifications (
  household_id uuid not null references public.households (id) on delete cascade,
  id uuid not null default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  type text not null,
  title text not null,
  body text not null default '',
  data jsonb not null default '{}'::jsonb,
  dedupe_key text,
  created_at timestamptz not null default now(),
  read_at timestamptz,
  primary key (id),
  unique (household_id, id)
);

-- NULL dedupe_keys never conflict, so unkeyed events always record history.
create unique index notifications_dedupe_per_recipient
  on public.notifications (user_id, dedupe_key);

-- Push delivery queue. System table: RPC only, no client write policies.
-- Worker contract (docs/PHASE0_AMENDMENTS.md section 4): claim with
-- FOR UPDATE SKIP LOCKED, expired locks return to pending, exponential
-- backoff with jitter, dead-letter after max attempts.
create type public.notification_status as enum
  ('pending', 'processing', 'sent', 'failed', 'dead');

create table public.notification_queue (
  household_id uuid not null references public.households (id) on delete cascade,
  id uuid not null default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  notification_id uuid,
  -- Unique per recipient so a repeated event queues at most one job.
  dedupe_key text not null,
  type text not null,
  title text not null,
  body text not null default '',
  data jsonb not null default '{}'::jsonb,
  status public.notification_status not null default 'pending',
  attempts int not null default 0,
  max_attempts int not null default 5,
  next_attempt_at timestamptz not null default now(),
  locked_until timestamptz,
  last_error text,
  created_at timestamptz not null default now(),
  sent_at timestamptz,
  primary key (id),
  unique (household_id, id),
  unique (user_id, dedupe_key),
  foreign key (household_id, notification_id)
    references public.notifications (household_id, id) on delete set null
);

create table public.notification_preferences (
  household_id uuid not null references public.households (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  muted_types text[] not null default '{}',
  quiet_start time,
  quiet_end time,
  updated_at timestamptz not null default now(),
  primary key (household_id, user_id)
);

-- ---------------------------------------------------------------------------
-- Ownership immutability (PHASE0_AMENDMENTS.md section 2)
-- ---------------------------------------------------------------------------
create or replace function public.block_ownership_change()
returns trigger
language plpgsql
as $$
begin
  if new.household_id is distinct from old.household_id then
    raise exception 'household_id is immutable';
  end if;
  if new.user_id is distinct from old.user_id then
    raise exception 'user_id is immutable';
  end if;
  return new;
end;
$$;

create trigger household_members_no_ownership_change
  before update on public.household_members
  for each row execute function public.block_ownership_change();
create trigger device_tokens_no_ownership_change
  before update on public.device_tokens
  for each row execute function public.block_ownership_change();
create trigger notifications_no_ownership_change
  before update on public.notifications
  for each row execute function public.block_ownership_change();
create trigger notification_queue_no_ownership_change
  before update on public.notification_queue
  for each row execute function public.block_ownership_change();

-- Invitation fields that must never change after creation. accepted_at and
-- accepted_by are NOT here: accept_invitation sets them exactly once, and
-- client updates are impossible (no update policy), so this trigger is
-- defense-in-depth for the creation-time fields only.
create or replace function public.block_invitation_ownership_change()
returns trigger
language plpgsql
as $$
begin
  if new.household_id is distinct from old.household_id
     or new.code_hash is distinct from old.code_hash
     or new.created_by is distinct from old.created_by then
    raise exception 'invitation ownership fields are immutable';
  end if;
  return new;
end;
$$;

create trigger invitations_no_ownership_change
  before update on public.household_invitations
  for each row execute function public.block_invitation_ownership_change();

-- ---------------------------------------------------------------------------
-- Profile bootstrap
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', ''))
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Membership helpers. SECURITY DEFINER so RLS policies can query membership
-- without recursing into household_members' own policies.
-- ---------------------------------------------------------------------------
create or replace function public.household_member_role(p_household uuid)
returns public.household_role
language sql
stable
security definer
set search_path = ''
as $$
  select m.role
  from public.household_members m
  where m.household_id = p_household
    and m.user_id = auth.uid()
$$;

create or replace function public.is_household_member(p_household uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.household_member_role(p_household) is not null
$$;

-- A user belongs to at most one household (unique index above).
create or replace function public.current_user_household_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select m.household_id
  from public.household_members m
  where m.user_id = auth.uid()
  limit 1
$$;

-- Explicit permission matrix (PHASE0_AMENDMENTS.md section 2).
create or replace function public.has_household_permission(
  p_household uuid,
  p_permission text
)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_role public.household_role := public.household_member_role(p_household);
begin
  if v_role is null then
    return false;
  end if;
  if v_role = 'owner' then
    return true; -- owner holds every permission
  end if;
  if v_role = 'admin' then
    return p_permission in (
      'use_app', 'update_household', 'invite', 'manage_invitations',
      'manage_members'
    );
  end if;
  -- member
  return p_permission = 'use_app';
end;
$$;

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.households enable row level security;
alter table public.household_members enable row level security;
alter table public.household_invitations enable row level security;
alter table public.invitation_attempts enable row level security;
alter table public.device_tokens enable row level security;
alter table public.notifications enable row level security;
alter table public.notification_queue enable row level security;
alter table public.notification_preferences enable row level security;

-- profiles: own row plus profiles of household co-members.
create policy profiles_select on public.profiles
  for select to authenticated
  using (
    id = auth.uid()
    or exists (
      select 1 from public.household_members m
      where m.user_id = profiles.id
        and public.is_household_member(m.household_id)
    )
  );
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- households: members read; owner/admin update. Insert/delete via RPC only.
create policy households_select on public.households
  for select to authenticated
  using (public.is_household_member(id));
create policy households_update on public.households
  for update to authenticated
  using (public.has_household_permission(id, 'update_household'))
  with check (public.has_household_permission(id, 'update_household'));

-- household_members: members read. Writes via RPC only (join, leave, role
-- changes, removals) so role rules live in one audited place.
create policy household_members_select on public.household_members
  for select to authenticated
  using (public.is_household_member(household_id));

-- household_invitations: owner/admin read. Create/revoke/accept via RPC only.
create policy household_invitations_select on public.household_invitations
  for select to authenticated
  using (public.has_household_permission(household_id, 'manage_invitations'));

-- invitation_attempts: no client policies (system table).

-- device_tokens: each user manages their own tokens, inside their household.
create policy device_tokens_select on public.device_tokens
  for select to authenticated
  using (user_id = auth.uid());
create policy device_tokens_insert on public.device_tokens
  for insert to authenticated
  with check (
    user_id = auth.uid()
    and household_id = public.current_user_household_id()
  );
create policy device_tokens_update on public.device_tokens
  for update to authenticated
  using (user_id = auth.uid())
  with check (
    user_id = auth.uid()
    and household_id = public.current_user_household_id()
  );
create policy device_tokens_delete on public.device_tokens
  for delete to authenticated
  using (user_id = auth.uid());

-- notifications: recipient reads; recipient may update ONLY read_at (column
-- privilege below); written by RPC only.
create policy notifications_select on public.notifications
  for select to authenticated
  using (user_id = auth.uid());
create policy notifications_update_read on public.notifications
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

revoke update on public.notifications from authenticated;
grant update (read_at) on public.notifications to authenticated;

-- notification_queue: no client policies (system table).

-- notification_preferences: each user manages their own.
create policy notification_preferences_select on public.notification_preferences
  for select to authenticated
  using (user_id = auth.uid() and household_id = public.current_user_household_id());
create policy notification_preferences_insert on public.notification_preferences
  for insert to authenticated
  with check (user_id = auth.uid() and household_id = public.current_user_household_id());
create policy notification_preferences_update on public.notification_preferences
  for update to authenticated
  using (user_id = auth.uid() and household_id = public.current_user_household_id())
  with check (user_id = auth.uid() and household_id = public.current_user_household_id());
create policy notification_preferences_delete on public.notification_preferences
  for delete to authenticated
  using (user_id = auth.uid() and household_id = public.current_user_household_id());

-- ---------------------------------------------------------------------------
-- RPCs. All SECURITY DEFINER with empty search_path and schema-qualified
-- names; the first statement checks membership/role where relevant.
-- ---------------------------------------------------------------------------

-- Create a household and become its owner. One household per user.
create or replace function public.create_household(
  p_name text,
  p_currency text default 'AED',
  p_timezone text default 'Asia/Dubai'
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;
  if public.current_user_household_id() is not null then
    raise exception 'already_in_household';
  end if;
  insert into public.households (name, currency, timezone, created_by)
  values (p_name, p_currency, p_timezone, auth.uid())
  returning id into v_id;
  insert into public.household_members (household_id, user_id, role)
  values (v_id, auth.uid(), 'owner');
  return v_id;
end;
$$;

-- Create an invitation; returns the plaintext code once. Only its sha256
-- hash is stored. Owner/admin only.
create or replace function public.create_invitation(
  p_household uuid,
  p_ttl_hours int default 72
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  v_bytes bytea := extensions.gen_random_bytes(8);
  v_code text := '';
  v_i int;
begin
  if not public.has_household_permission(p_household, 'invite') then
    raise exception 'forbidden';
  end if;
  for v_i in 0..7 loop
    v_code := v_code
      || substr(v_alphabet, 1 + (get_byte(v_bytes, v_i) % 31), 1);
  end loop;
  insert into public.household_invitations
    (household_id, code_hash, created_by, expires_at)
  values (
    p_household,
    pg_catalog.encode(extensions.digest(v_code, 'sha256'), 'hex'),
    auth.uid(),
    now() + make_interval(hours => p_ttl_hours)
  );
  return v_code;
end;
$$;

-- Accept an invitation by code. Returns one row: (household_id, null) on
-- success or (null, 'invalid_or_expired_code') for a wrong/expired/revoked/
-- already-used code. The invalid path RETURNS instead of raising so the
-- failed-attempt row (rate limiting) is actually committed; genuine abuse
-- controls (rate_limited, already_in_household) still raise.
-- The invitation row is locked FOR UPDATE so two concurrent accepts of the
-- same code cannot both succeed.
create or replace function public.accept_invitation(p_code text)
returns table(household_id uuid, error text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hash text := pg_catalog.encode(
    extensions.digest(upper(btrim(p_code)), 'sha256'), 'hex');
  v_inv public.household_invitations;
  v_recent_failures int;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;

  select count(*) into v_recent_failures
  from public.invitation_attempts a
  where a.user_id = auth.uid()
    and not a.success
    and a.attempted_at > now() - interval '1 hour';
  if v_recent_failures >= 20 then
    raise exception 'rate_limited';
  end if;

  if public.current_user_household_id() is not null then
    raise exception 'already_in_household';
  end if;

  select * into v_inv
  from public.household_invitations i
  where i.code_hash = v_hash
    and i.revoked_at is null
    and i.accepted_at is null
    and i.expires_at > now()
  for update;

  if not found then
    insert into public.invitation_attempts (user_id, success)
    values (auth.uid(), false);
    return query select null::uuid, 'invalid_or_expired_code'::text;
    return;
  end if;

  insert into public.household_members (household_id, user_id, role)
  values (v_inv.household_id, auth.uid(), 'member');
  update public.household_invitations i
  set accepted_at = now(), accepted_by = auth.uid()
  where i.id = v_inv.id;
  insert into public.invitation_attempts (user_id, success)
  values (auth.uid(), true);
  return query select v_inv.household_id, null::text;
end;
$$;

create or replace function public.revoke_invitation(
  p_household uuid,
  p_invitation uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.has_household_permission(p_household, 'manage_invitations') then
    raise exception 'forbidden';
  end if;
  update public.household_invitations i
  set revoked_at = now()
  where i.id = p_invitation
    and i.household_id = p_household
    and i.revoked_at is null
    and i.accepted_at is null;
end;
$$;

-- Owner/admin removes a member. The owner can never be removed.
create or replace function public.remove_member(p_household uuid, p_user uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.has_household_permission(p_household, 'manage_members') then
    raise exception 'forbidden';
  end if;
  if p_user = auth.uid() then
    raise exception 'use_leave_household';
  end if;
  if (select m.role from public.household_members m
      where m.household_id = p_household and m.user_id = p_user) = 'owner' then
    raise exception 'owner_not_removable';
  end if;
  delete from public.household_members m
  where m.household_id = p_household
    and m.user_id = p_user;
end;
$$;

-- Owner changes a member's role. The owner role itself is not transferable
-- yet (Phase 2 keeps exactly one owner).
create or replace function public.set_member_role(
  p_household uuid,
  p_user uuid,
  p_role public.household_role
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'forbidden';
  end if;
  if p_role = 'owner' or p_user = auth.uid() then
    raise exception 'forbidden';
  end if;
  update public.household_members m
  set role = p_role
  where m.household_id = p_household
    and m.user_id = p_user
    and m.role <> 'owner';
end;
$$;

-- Leave your household. The owner cannot leave while other members remain.
create or replace function public.leave_household()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_household uuid := public.current_user_household_id();
  v_role public.household_role;
  v_others int;
begin
  if v_household is null then
    raise exception 'not_in_household';
  end if;
  v_role := public.household_member_role(v_household);
  select count(*) into v_others
  from public.household_members m
  where m.household_id = v_household and m.user_id <> auth.uid();
  if v_role = 'owner' and v_others > 0 then
    raise exception 'owner_must_remove_members_first';
  end if;
  delete from public.household_members m
  where m.household_id = v_household and m.user_id = auth.uid();
  -- An owner leaving an empty household removes the household row too.
  if v_role = 'owner' then
    delete from public.households h where h.id = v_household;
  end if;
end;
$$;

-- Upsert this device's FCM token for the signed-in user's household. A token
-- previously registered by another account (same device, account switch) is
-- deleted first: the ON CONFLICT update then only touches last_seen_at and
-- never trips the ownership-immutability trigger.
create or replace function public.register_device_token(
  p_token text,
  p_platform text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_household uuid := public.current_user_household_id();
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;
  if v_household is null then
    raise exception 'not_in_household';
  end if;
  delete from public.device_tokens t
  where t.token = p_token
    and (t.user_id <> auth.uid() or t.household_id <> v_household);
  insert into public.device_tokens
    (household_id, user_id, platform, token, last_seen_at)
  values (v_household, auth.uid(), p_platform, p_token, now())
  on conflict (token) do update
  set last_seen_at = now();
end;
$$;

create or replace function public.mark_notification_read(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.notifications n
  set read_at = now()
  where n.id = p_id
    and n.user_id = auth.uid()
    and n.read_at is null;
end;
$$;

-- Enqueue a notification: in-app history row first (fallback channel), then
-- one queue job per recipient. Idempotent on dedupe_key for BOTH: a repeated
-- call with the same dedupe_key adds neither a second history row nor a
-- second queue job.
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
  insert into public.notification_queue
    (household_id, user_id, notification_id, dedupe_key,
     type, title, body, data)
  values (
    p_household, p_user, v_notification,
    coalesce(p_dedupe_key, v_notification::text),
    p_type, p_title, p_body, p_data
  )
  on conflict (user_id, dedupe_key) do nothing;
  return v_notification;
end;
$$;

-- Worker: claim a batch of due jobs. FOR UPDATE SKIP LOCKED so concurrent
-- workers never take the same job; expired locks come back automatically.
create or replace function public.claim_notification_batch(p_batch int default 10)
returns setof public.notification_queue
language plpgsql
security definer
set search_path = ''
as $$
begin
  return query
  with due as (
    select q.id
    from public.notification_queue q
    where q.status in ('pending', 'processing')
      and q.next_attempt_at <= now()
      and (q.locked_until is null or q.locked_until < now())
    order by q.next_attempt_at
    limit p_batch
    for update skip locked
  )
  update public.notification_queue q
  set status = 'processing',
      attempts = q.attempts + 1,
      locked_until = now() + interval '5 minutes'
  from due
  where q.id = due.id
  returning q.*;
end;
$$;

-- Worker: report the outcome of a claimed job. Failures back off
-- exponentially with jitter; after max_attempts the job is dead-lettered.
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
    set status = 'sent', sent_at = now(), locked_until = null, last_error = null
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

-- ---------------------------------------------------------------------------
-- Grants. Tables stay behind RLS; privileged functions are granted only to
-- the roles that may call them. Server-only functions (enqueue + the two
-- worker functions) are revoked from PUBLIC, anon AND authenticated
-- explicitly; the Edge worker calls them as service_role.
-- ---------------------------------------------------------------------------
revoke all on function public.create_household(text, text, text) from public, anon;
revoke all on function public.create_invitation(uuid, int) from public, anon;
revoke all on function public.accept_invitation(text) from public, anon;
revoke all on function public.revoke_invitation(uuid, uuid) from public, anon;
revoke all on function public.remove_member(uuid, uuid) from public, anon;
revoke all on function public.set_member_role(uuid, uuid, public.household_role) from public, anon;
revoke all on function public.leave_household() from public, anon;
revoke all on function public.register_device_token(text, text) from public, anon;
revoke all on function public.mark_notification_read(uuid) from public, anon;
revoke all on function public.enqueue_notification(uuid, uuid, text, text, text, jsonb, text) from public, anon, authenticated;
revoke all on function public.claim_notification_batch(int) from public, anon, authenticated;
revoke all on function public.complete_notification_job(uuid, boolean, text) from public, anon, authenticated;

grant execute on function public.create_household(text, text, text) to authenticated;
grant execute on function public.create_invitation(uuid, int) to authenticated;
grant execute on function public.accept_invitation(text) to authenticated;
grant execute on function public.revoke_invitation(uuid, uuid) to authenticated;
grant execute on function public.remove_member(uuid, uuid) to authenticated;
grant execute on function public.set_member_role(uuid, uuid, public.household_role) to authenticated;
grant execute on function public.leave_household() to authenticated;
grant execute on function public.register_device_token(text, text) to authenticated;
grant execute on function public.mark_notification_read(uuid) to authenticated;
grant execute on function public.enqueue_notification(uuid, uuid, text, text, text, jsonb, text) to service_role;
grant execute on function public.claim_notification_batch(int) to service_role;
grant execute on function public.complete_notification_job(uuid, boolean, text) to service_role;
