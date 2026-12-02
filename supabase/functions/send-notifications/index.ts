// Push notification worker (Phase 2). Claims due jobs from
// public.notification_queue (FOR UPDATE SKIP LOCKED server-side), applies the
// PHASE0_AMENDMENTS.md section 4 checks in order: active membership, muted
// types, quiet hours in the household timezone, then sends via FCM HTTP v1.
// Invalid tokens are deleted; outcomes go back through
// complete_notification_job / defer_notification_job. In-app history
// (notifications) was already written by enqueue_notification and is the
// fallback channel.
//
// Invocation: scheduled caller must send `Authorization: Bearer
// <service-role-key>`; anything else is rejected. SUPABASE_URL and
// SUPABASE_SERVICE_ROLE_KEY are injected by the Edge runtime; the only manual
// secret is FIREBASE_SERVICE_ACCOUNT (service account JSON, one line).

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!;
const SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const SA = JSON.parse(Deno.env.get('FIREBASE_SERVICE_ACCOUNT') ?? '{}');

// ---------- Supabase helpers (service role) ----------

async function rpc(name: string, params: Record<string, unknown>) {
  const res = await fetch(`${SUPABASE_URL}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      apikey: SERVICE_KEY,
      authorization: `Bearer ${SERVICE_KEY}`,
      'content-type': 'application/json',
    },
    body: JSON.stringify(params),
  });
  if (!res.ok) throw new Error(`rpc ${name}: ${res.status} ${await res.text()}`);
  return res.json();
}

async function rest(path: string, init?: RequestInit) {
  const res = await fetch(`${SUPABASE_URL}/rest/v1/${path}`, {
    ...init,
    headers: {
      apikey: SERVICE_KEY,
      authorization: `Bearer ${SERVICE_KEY}`,
      ...(init?.headers ?? {}),
    },
  });
  if (!res.ok) throw new Error(`rest ${path}: ${res.status} ${await res.text()}`);
  return res.status === 204 ? null : res.json();
}

// ---------- FCM HTTP v1 auth (service account -> OAuth2 access token) ----------

let cachedToken: { token: string; exp: number } | null = null;

function b64url(data: Uint8Array | string): string {
  const bytes = typeof data === 'string' ? new TextEncoder().encode(data) : data;
  let bin = '';
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function fcmAccessToken(): Promise<string> {
  if (cachedToken && cachedToken.exp > Date.now() + 60_000) return cachedToken.token;
  const now = Math.floor(Date.now() / 1000);
  const unsigned = `${b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }))}.${
    b64url(JSON.stringify({
      iss: SA.client_email,
      scope: 'https://www.googleapis.com/auth/firebase.messaging',
      aud: 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    }))
  }`;
  const pem = (SA.private_key as string).replace(/-----[^-]+-----|\s/g, '');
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
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: `grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=${jwt}`,
  });
  if (!res.ok) throw new Error(`oauth token: ${res.status} ${await res.text()}`);
  const body = await res.json();
  cachedToken = { token: body.access_token, exp: Date.now() + body.expires_in * 1000 };
  return cachedToken.token;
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
function quietUntil(quietStart: string, quietEnd: string, tz: string): number | null {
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

interface Job {
  id: string;
  household_id: string;
  user_id: string;
  type: string;
  title: string;
  body: string;
  data: Record<string, unknown>;
}

async function processJob(job: Job): Promise<string> {
  // 1. Recipient must still be an active member.
  const membership = await rest(
    `household_members?household_id=eq.${job.household_id}&user_id=eq.${job.user_id}&select=role`,
  );
  if (!Array.isArray(membership) || membership.length === 0) {
    await rpc('complete_notification_job', { p_id: job.id, p_success: true });
    return 'not-a-member: dropped';
  }

  // 2. Preferences: muted types, then quiet hours.
  const prefs = await rest(
    `notification_preferences?household_id=eq.${job.household_id}&user_id=eq.${job.user_id}&select=muted_types,quiet_start,quiet_end`,
  );
  const pref = Array.isArray(prefs) ? prefs[0] : null;
  if (pref?.muted_types?.includes(job.type)) {
    await rpc('complete_notification_job', { p_id: job.id, p_success: true });
    return 'muted: dropped';
  }
  if (pref?.quiet_start && pref?.quiet_end) {
    const household = await rest(`households?id=eq.${job.household_id}&select=timezone`);
    const tz = household?.[0]?.timezone ?? 'Asia/Dubai';
    const until = quietUntil(pref.quiet_start, pref.quiet_end, tz);
    if (until !== null) {
      await rpc('defer_notification_job', {
        p_id: job.id,
        p_until: new Date(until).toISOString(),
      });
      return 'quiet-hours: deferred';
    }
  }

  // 3. Device tokens; without any, history alone carries the notification.
  const tokens = await rest(
    `device_tokens?household_id=eq.${job.household_id}&user_id=eq.${job.user_id}&select=id,token`,
  );
  if (!Array.isArray(tokens) || tokens.length === 0) {
    await rpc('complete_notification_job', { p_id: job.id, p_success: true });
    return 'no-tokens: history only';
  }

  // 4. Send to every device; invalid tokens are deleted.
  const accessToken = await fcmAccessToken();
  let sent = 0;
  let lastError: string | null = null;
  for (const t of tokens) {
    const res = await fetch(
      `https://fcm.googleapis.com/v1/projects/${SA.project_id}/messages:send`,
      {
        method: 'POST',
        headers: {
          authorization: `Bearer ${accessToken}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            token: t.token,
            notification: { title: job.title, body: job.body },
            data: Object.fromEntries(
              Object.entries(job.data ?? {}).map(([k, v]) => [k, String(v)]),
            ),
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
      await rest(`device_tokens?id=eq.${t.id}`, { method: 'DELETE' });
      continue;
    }
    lastError = `fcm ${res.status}: ${errText.slice(0, 200)}`;
  }

  if (sent > 0 || lastError === null) {
    await rpc('complete_notification_job', { p_id: job.id, p_success: true });
    return `sent:${sent}`;
  }
  await rpc('complete_notification_job', {
    p_id: job.id,
    p_success: false,
    p_error: lastError,
  });
  return `failed: ${lastError}`;
}

Deno.serve(async (req) => {
  if (req.headers.get('authorization') !== `Bearer ${SERVICE_KEY}`) {
    return new Response('forbidden', { status: 403 });
  }
  try {
    const jobs: Job[] = await rpc('claim_notification_batch', { p_batch: 20 });
    const results = [];
    for (const job of jobs) {
      try {
        results.push(await processJob(job));
      } catch (e) {
        await rpc('complete_notification_job', {
          p_id: job.id,
          p_success: false,
          p_error: String(e).slice(0, 200),
        });
        results.push(`error: ${e}`);
      }
    }
    return Response.json({ claimed: jobs.length, results });
  } catch (e) {
    return Response.json({ error: String(e) }, { status: 500 });
  }
});
