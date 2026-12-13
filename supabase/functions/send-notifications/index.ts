// Push notification worker (Phase 2). Claims due jobs from
// public.notification_queue (FOR UPDATE SKIP LOCKED server-side), applies the
// PHASE0_AMENDMENTS.md section 4 checks in order: active membership, muted
// types, quiet hours in the household timezone, then sends via FCM HTTP v1.
// Invalid tokens are deleted; outcomes go back through
// complete_notification_job / defer_notification_job. In-app history
// (notifications) was already written by enqueue_notification and is the
// fallback channel, so no notification is ever silently lost.
//
// Invocation: the caller must send `Authorization: Bearer <WORKER_SECRET>` -
// a dedicated secret shared by the pg_net trigger (worker_config table) and
// the GitHub Actions recovery cron. The powerful service-role key never
// leaves Supabase: SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are injected
// by the Edge runtime, and the only manual secrets are FIREBASE_SERVICE_ACCOUNT
// (service account JSON, one line) and WORKER_SECRET.

export interface Env {
  SUPABASE_URL: string;
  SUPABASE_SERVICE_ROLE_KEY: string;
  FIREBASE_SERVICE_ACCOUNT: string;
  WORKER_SECRET: string;
}

type FetchFn = (input: string, init?: RequestInit) => Promise<Response>;

interface ServiceAccount {
  client_email: string;
  private_key: string;
  project_id: string;
}

function loadEnv(): Env {
  const env = {
    SUPABASE_URL: Deno.env.get('SUPABASE_URL'),
    SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'),
    FIREBASE_SERVICE_ACCOUNT: Deno.env.get('FIREBASE_SERVICE_ACCOUNT'),
    WORKER_SECRET: Deno.env.get('WORKER_SECRET'),
  };
  for (const [k, v] of Object.entries(env)) {
    if (!v) throw new Error(`missing env ${k}`);
  }
  return env as Env;
}

// ---------- Supabase helpers (service role, inside Supabase only) ----------

/** PostgREST returns 204 / an empty body for void RPCs; never blind-parse. */
async function rpc(
  f: FetchFn,
  env: Env,
  name: string,
  params: Record<string, unknown>,
  // deno-lint-ignore no-explicit-any
): Promise<any> {
  const res = await f(`${env.SUPABASE_URL}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      apikey: env.SUPABASE_SERVICE_ROLE_KEY,
      authorization: `Bearer ${env.SUPABASE_SERVICE_ROLE_KEY}`,
      'content-type': 'application/json',
    },
    body: JSON.stringify(params),
  });
  if (!res.ok) {
    throw new Error(`rpc ${name}: ${res.status} ${await res.text()}`);
  }
  const text = await res.text();
  return text ? JSON.parse(text) : null;
}

async function rest(
  f: FetchFn,
  env: Env,
  path: string,
  init?: RequestInit,
  // deno-lint-ignore no-explicit-any
): Promise<any> {
  const res = await f(`${env.SUPABASE_URL}/rest/v1/${path}`, {
    ...init,
    headers: {
      apikey: env.SUPABASE_SERVICE_ROLE_KEY,
      authorization: `Bearer ${env.SUPABASE_SERVICE_ROLE_KEY}`,
      ...(init?.headers ?? {}),
    },
  });
  if (!res.ok) {
    throw new Error(`rest ${path}: ${res.status} ${await res.text()}`);
  }
  const text = await res.text();
  return text ? JSON.parse(text) : null;
}

// ---------- FCM HTTP v1 auth (service account -> OAuth2 access token) ----------

let cachedToken: { token: string; exp: number } | null = null;

function b64url(data: Uint8Array | string): string {
  const bytes = typeof data === 'string' ? new TextEncoder().encode(data) : data;
  let bin = '';
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function fcmAccessToken(f: FetchFn, sa: ServiceAccount): Promise<string> {
  if (cachedToken && cachedToken.exp > Date.now() + 60_000) return cachedToken.token;
  const now = Math.floor(Date.now() / 1000);
  const unsigned = `${b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }))}.${
    b64url(JSON.stringify({
      iss: sa.client_email,
      scope: 'https://www.googleapis.com/auth/firebase.messaging',
      aud: 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    }))
  }`;
  const pem = sa.private_key.replace(/-----[^-]+-----|\s/g, '');
  const key = await crypto.subtle.importKey(
    'pkcs8',
    Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const sig = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(unsigned),
  );
  const jwt = `${unsigned}.${b64url(new Uint8Array(sig))}`;
  const res = await f('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: `grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=${jwt}`,
  });
  if (!res.ok) throw new Error(`oauth token: ${res.status} ${await res.text()}`);
  const body = await res.json();
  cachedToken = { token: body.access_token, exp: Date.now() + body.expires_in * 1000 };
  return cachedToken.token;
}

/** Test hook: clear the cached OAuth token between test cases. */
export function resetTokenCache() {
  cachedToken = null;
}

// ---------- quiet hours in the household timezone ----------

function zoneParts(instant: number, tz: string) {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: tz, hour12: false, year: 'numeric', month: '2-digit',
    day: '2-digit', hour: '2-digit', minute: '2-digit',
  }).formatToParts(new Date(instant));
  const get = (t: string) => Number(parts.find((p) => p.type === t)!.value);
  return { y: get('year'), m: get('month'), d: get('day'), h: get('hour') % 24, min: get('minute') };
}

function zonedTimeToUtc(y: number, m: number, d: number, h: number, min: number, tz: string): number {
  const guess = Date.UTC(y, m - 1, d, h, min);
  const p = zoneParts(guess, tz);
  const asUtc = Date.UTC(p.y, p.m - 1, p.d, p.h, p.min);
  return guess + (guess - asUtc);
}

function parseHms(s: string): [number, number] {
  const [h, m] = s.split(':').map(Number);
  return [h, m];
}

/** Returns the UTC instant the quiet window ends, or null if not in it. */
export function quietUntil(quietStart: string, quietEnd: string, tz: string): number | null {
  const now = Date.now();
  const p = zoneParts(now, tz);
  const [sh, sm] = parseHms(quietStart);
  const [eh, em] = parseHms(quietEnd);
  const mins = p.h * 60 + p.min;
  const start = sh * 60 + sm;
  const end = eh * 60 + em;
  const inWindow = start <= end
    ? mins >= start && mins < end
    : mins >= start || mins < end; // overnight window
  if (!inWindow) return null;
  const endDay = start <= end || mins < end ? 0 : 1;
  return zonedTimeToUtc(p.y, p.m, p.d + endDay, eh, em, tz);
}

// ---------- job processing ----------

export interface Job {
  id: string;
  household_id: string;
  user_id: string;
  notification_id?: string | null;
  type: string;
  title: string;
  body: string;
  data: Record<string, unknown>;
}

// Lock-screen text is deliberately generic. Never copy job text or entity IDs
// from the queue into a transport payload.
export function deliveryHint(job: Job) {
  return {
    notification: { title: 'طلبات البيت', body: 'افتح التطبيق لعرض الإشعار.' },
    data: job.notification_id ? { notification_id: job.notification_id } : {},
  };
}

export async function processJob(f: FetchFn, env: Env, sa: ServiceAccount, job: Job): Promise<string> {
  // 1. Recipient must still be an active member.
  const membership = await rest(
    f, env,
    `household_members?household_id=eq.${job.household_id}&user_id=eq.${job.user_id}&select=role`,
  );
  if (!Array.isArray(membership) || membership.length === 0) {
    await rpc(f, env, 'complete_notification_job', { p_id: job.id, p_success: true });
    return 'not-a-member: dropped';
  }

  // 2. Preferences: muted types, then quiet hours.
  const prefs = await rest(
    f, env,
    `notification_preferences?household_id=eq.${job.household_id}&user_id=eq.${job.user_id}&select=muted_types,quiet_start,quiet_end`,
  );
  const pref = Array.isArray(prefs) ? prefs[0] : null;
  if (pref?.muted_types?.includes(job.type)) {
    await rpc(f, env, 'complete_notification_job', { p_id: job.id, p_success: true });
    return 'muted: dropped';
  }
  if (pref?.quiet_start && pref?.quiet_end) {
    const household = await rest(f, env, `households?id=eq.${job.household_id}&select=timezone`);
    const tz = household?.[0]?.timezone ?? 'Asia/Dubai';
    const until = quietUntil(pref.quiet_start, pref.quiet_end, tz);
    if (until !== null) {
      await rpc(f, env, 'defer_notification_job', {
        p_id: job.id,
        p_until: new Date(until).toISOString(),
      });
      return 'quiet-hours: deferred';
    }
  }

  // 3. Device tokens; without any, history alone carries the notification.
  const tokens = await rest(
    f, env,
    `device_tokens?household_id=eq.${job.household_id}&user_id=eq.${job.user_id}&select=id,token,target_kind`,
  );
  if (!Array.isArray(tokens) || tokens.length === 0) {
    await rpc(f, env, 'complete_notification_job', { p_id: job.id, p_success: true });
    return 'no-tokens: history only';
  }

  // 4. Send to every device independently. Invalid tokens are deleted.
  //    Partial failure is NOT silent: the job completes (at least one device
  //    received it and history exists) with the failure detail recorded in
  //    last_error. If EVERY device failed with a retryable error the job
  //    fails and backs off for a retry.
  const accessToken = await fcmAccessToken(f, sa);
  let sent = 0;
  const failures: string[] = [];
  for (const t of tokens) {
    const res = await f(
      `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
      {
        method: 'POST',
        headers: {
          authorization: `Bearer ${accessToken}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            ...(t.target_kind === 'fid' ? { fid: t.token } : { token: t.token }),
            ...deliveryHint(job),
            android: { priority: 'HIGH' },
          },
        }),
      },
    );
    if (res.ok) {
      sent++;
      continue;
    }
    const errText = await res.text();
    if (res.status === 404 || errText.includes('UNREGISTERED')) {
      await rest(f, env, `device_tokens?id=eq.${t.id}`, { method: 'DELETE' });
      failures.push(`token ${t.id}: unregistered, deleted`);
      continue;
    }
    failures.push(`registration ${t.id}: fcm ${res.status}`);
  }

  if (sent > 0) {
    // Delivered somewhere; record any per-device failure for visibility.
    const note = failures.length
      ? `partial: delivered ${sent}/${tokens.length}; ${failures.join(' | ')}`.slice(0, 400)
      : null;
    await rpc(f, env, 'complete_notification_job', {
      p_id: job.id,
      p_success: true,
      p_error: note,
    });
    return `sent:${sent}/${tokens.length}${note ? ' (partial, recorded)' : ''}`;
  }
  if (failures.every((x) => x.endsWith('deleted'))) {
    // Every device token was dead; history is the channel now.
    await rpc(f, env, 'complete_notification_job', {
      p_id: job.id,
      p_success: true,
      p_error: `all ${failures.length} tokens unregistered and deleted`.slice(0, 400),
    });
    return 'all-tokens-dead: history only';
  }
  const lastError = failures.join(' | ').slice(0, 400);
  await rpc(f, env, 'complete_notification_job', {
    p_id: job.id,
    p_success: false,
    p_error: lastError,
  });
  return `failed: ${lastError}`;
}

// ---------- request handler ----------

export function createHandler(f: FetchFn, env: Env) {
  const sa: ServiceAccount = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT);
  return async (req: Request): Promise<Response> => {
    if (req.headers.get('authorization') !== `Bearer ${env.WORKER_SECRET}`) {
      return new Response('forbidden', { status: 403 });
    }
    try {
      const jobs: Job[] = (await rpc(f, env, 'claim_notification_batch', { p_batch: 20 })) ?? [];
      const results = [];
      for (const job of jobs) {
        try {
          results.push(await processJob(f, env, sa, job));
        } catch (e) {
          await rpc(f, env, 'complete_notification_job', {
            p_id: job.id,
            p_success: false,
            p_error: String(e).slice(0, 200),
          });
          results.push(`error: ${e}`);
        }
      }
      // Phase 3: the same 5-minute invocation drives the recurring shopping
      // scheduler. Server-side the RPC claims due rules with FOR UPDATE SKIP
      // LOCKED and dedupes per (rule, occurrence), so overlapping invocations
      // are safe. A scheduler failure must never block notification delivery.
      let recurringProcessed = -1;
      try {
        recurringProcessed =
          (await rpc(f, env, 'process_recurring_due', { p_batch: 50 })) ?? 0;
      } catch (e) {
        results.push(`recurring error: ${e}`);
      }
      // Only the recovery clock runs the calendar scan. Queue-triggered
      // wake calls continue to deliver without starting another scan.
      let calendarProcessed: number | undefined;
      let summaryProcessed: number | undefined;
      const request = await req.json().catch(() => null);
      if (request?.run_calendar_reminders === true) {
        try {
          calendarProcessed = (await rpc(f, env, 'process_calendar_reminders', { p_batch: 100 })) ?? 0;
        } catch (e) {
          calendarProcessed = -1;
          results.push(`calendar reminder error: ${e}`);
        }
        try {
          summaryProcessed = (await rpc(f, env, 'process_household_summary_reminders', { p_batch: 100 })) ?? 0;
        } catch (e) {
          summaryProcessed = -1;
          results.push(`household reminder error: ${e}`);
        }
      }
      return Response.json({
        calendar_processed: calendarProcessed,
        summary_processed: summaryProcessed,
        claimed: jobs.length,
        results,
        recurring_processed: recurringProcessed,
      });
    } catch (e) {
      return Response.json({ error: String(e) }, { status: 500 });
    }
  };
}

if (import.meta.main) {
  const env = loadEnv();
  const handler = createHandler((input, init) => fetch(input, init), env);
  Deno.serve(handler);
}
