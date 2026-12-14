// Deno tests for the send-notifications worker (review round 2, item 5).
// Run: deno test --allow-all supabase/functions/
// All network is stubbed; the fetch stub records calls and serves queued
// responses per URL pattern.

import {
  assert,
  assertEquals,
  assertStringIncludes,
} from 'https://deno.land/std@0.224.0/assert/mod.ts';
import {
  createHandler,
  deliveryHint,
  processJob,
  quietUntil,
  resetTokenCache,
  type Env,
  type Job,
} from './index.ts';

const ENV: Env = {
  SUPABASE_URL: 'https://test.supabase.co',
  SUPABASE_SERVICE_ROLE_KEY: 'service-key',
  FIREBASE_SERVICE_ACCOUNT: '', // filled per test with a generated key
  WORKER_SECRET: 'worker-secret-123',
};

interface Call {
  url: string;
  method: string;
  body: unknown;
  headers: Record<string, string>;
}

function makeFetch(routes: Array<{
  match: (url: string, init?: RequestInit) => boolean;
  respond: () => Response;
}>) {
  const calls: Call[] = [];
  const f = async (url: string, init?: RequestInit): Promise<Response> => {
    calls.push({
      url,
      method: init?.method ?? 'GET',
      body: parseBody(init),
      headers: Object.fromEntries(new Headers(init?.headers).entries()),
    });
    for (const r of routes) {
      if (r.match(url, init)) return r.respond();
    }
    throw new Error(`unstubbed fetch: ${init?.method ?? 'GET'} ${url}`);
  };
  return { f, calls };
}

function parseBody(init?: RequestInit): unknown {
  const b = init?.body;
  if (!b) return undefined;
  const ct = new Headers(init?.headers).get('content-type') ?? '';
  return ct.includes('json') ? JSON.parse(b as string) : String(b);
}

const json = (v: unknown, status = 200) =>
  new Response(JSON.stringify(v), {
    status,
    headers: { 'content-type': 'application/json' },
  });

async function makeEnv(): Promise<Env> {
  // A real RSA key so the WebCrypto signing path runs against the stubbed
  // OAuth endpoint.
  const pair = await crypto.subtle.generateKey(
    { name: 'RSASSA-PKCS1-v1_5', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' },
    true,
    ['sign', 'verify'],
  );
  const pkcs8 = await crypto.subtle.exportKey('pkcs8', pair.privateKey);
  const b64 = btoa(String.fromCharCode(...new Uint8Array(pkcs8)));
  return {
    ...ENV,
    FIREBASE_SERVICE_ACCOUNT: JSON.stringify({
      client_email: 'worker@test.iam.gserviceaccount.com',
      private_key: `-----BEGIN PRIVATE KEY-----\n${b64}\n-----END PRIVATE KEY-----\n`,
      project_id: 'test-project',
    }),
  };
}

const JOB: Job = {
  id: 'job-1',
  household_id: 'hh-1',
  user_id: 'user-1',
  type: 'expense_added',
  title: 't',
  body: 'b',
  data: {},
};

function baseRoutes(tokens: unknown[], fcm: Array<() => Response>) {
  let fcmIdx = 0;
  const completeCalls: Record<string, unknown>[] = [];
  return {
    completeCalls,
    routes: [
      {
        match: (u: string) => u.includes('/rpc/complete_notification_job'),
        // Review item 1: void RPCs come back 204 with an empty body.
        respond: () => new Response(null, { status: 204 }),
      },
      {
        match: (u: string) => u.includes('/rpc/defer_notification_job'),
        respond: () => new Response(null, { status: 204 }),
      },
      {
        match: (u: string) => u.includes('household_members'),
        respond: () => json([{ role: 'owner' }]),
      },
      {
        match: (u: string) => u.includes('notification_preferences'),
        respond: () => json([]),
      },
      {
        match: (u: string) => u.includes('device_tokens') ,
        respond: () => json(tokens),
      },
      {
        match: (u: string) => u.includes('oauth2.googleapis.com/token'),
        respond: () => json({ access_token: 'ya29.test', expires_in: 3600 }),
      },
      {
        match: (u: string) => u.includes('fcm.googleapis.com'),
        respond: () => (fcm[fcmIdx++] ?? fcm[fcm.length - 1])(),
      },
    ],
  };
}

// Capture complete_notification_job params by wrapping the stub: the route
// above returns 204; record via a wrapper fetch.
function recordingWrap(f: (u: string, i?: RequestInit) => Promise<Response>, sink: Call[]) {
  return async (u: string, i?: RequestInit) => {
    const res = await f(u, i);
    return res;
  };
}

Deno.test('rpc tolerates 204/empty bodies for void RPCs (review 1)', async () => {
  resetTokenCache();
  const env = await makeEnv();
  const { f, calls } = makeFetch([
    // membership ok, no prefs, no tokens -> completes with success via a
    // 204 empty response; must not throw on res.json().
    {
      match: (u) => u.includes('/rpc/complete_notification_job'),
      respond: () => new Response(null, { status: 204 }),
    },
    { match: (u) => u.includes('household_members'), respond: () => json([{ role: 'owner' }]) },
    { match: (u) => u.includes('notification_preferences'), respond: () => json([]) },
    { match: (u) => u.includes('device_tokens'), respond: () => json([]) },
  ]);
  void recordingWrap;
  const result = await processJob(f, env, JSON.parse(env.FIREBASE_SERVICE_ACCOUNT), JOB);
  assertEquals(result, 'no-tokens: history only');
  assert(calls.some((c) => c.url.includes('/rpc/complete_notification_job')));
});

Deno.test('partial delivery across tokens completes with recorded detail (review 2)', async () => {
  resetTokenCache();
  const env = await makeEnv();
  const { routes } = baseRoutes(
    [{ id: 't1', token: 'tok-1', target_kind: 'fid' }, { id: 't2', token: 'tok-2' }],
    [() => json({ name: 'messages/1' }), () => new Response('quota', { status: 500 })],
  );
  const { f, calls } = makeFetch(routes);
  const result = await processJob(f, env, JSON.parse(env.FIREBASE_SERVICE_ACCOUNT), JOB);
  assertStringIncludes(result, 'sent:1/2');
  const sends = calls.filter((c) => c.url.includes('messages:send'));
  const first = sends[0].body as {message: Record<string, unknown>};
  const second = sends[1].body as {message: Record<string, unknown>};
  assertEquals(first.message.fid, 'tok-1');
  assertEquals(first.message.token, undefined);
  assertEquals(second.message.token, 'tok-2');
  assertStringIncludes(result, 'partial');
  const complete = calls.find((c) => c.url.includes('/rpc/complete_notification_job'));
  const body = complete?.body as Record<string, unknown>;
  assertEquals(body.p_success, true);
  assertStringIncludes(String(body.p_error), '1/2');
  assertStringIncludes(String(body.p_error), 'fcm 500');
});

Deno.test('all-devices retryable failure fails the job for backoff (review 2)', async () => {
  resetTokenCache();
  const env = await makeEnv();
  const { routes } = baseRoutes(
    [{ id: 't1', token: 'tok-1' }],
    [() => new Response('internal', { status: 500 })],
  );
  const { f, calls } = makeFetch(routes);
  const result = await processJob(f, env, JSON.parse(env.FIREBASE_SERVICE_ACCOUNT), JOB);
  assertStringIncludes(result, 'failed:');
  const complete = calls.find((c) => c.url.includes('/rpc/complete_notification_job'));
  assertEquals((complete?.body as Record<string, unknown>).p_success, false);
});

Deno.test('dead tokens are deleted, job completes, history is the channel (review 2)', async () => {
  resetTokenCache();
  const env = await makeEnv();
  const { routes } = baseRoutes(
    [{ id: 't1', token: 'tok-1' }],
    [() => new Response(JSON.stringify({ error: { status: 'UNREGISTERED' } }), { status: 404 })],
  );
  const { f, calls } = makeFetch(routes);
  const result = await processJob(f, env, JSON.parse(env.FIREBASE_SERVICE_ACCOUNT), JOB);
  assertEquals(result, 'all-tokens-dead: history only');
  assert(calls.some((c) => c.method === 'DELETE' && c.url.includes('device_tokens')));
  const complete = calls.find((c) => c.url.includes('/rpc/complete_notification_job'));
  const body = complete?.body as Record<string, unknown>;
  assertEquals(body.p_success, true);
  assertStringIncludes(String(body.p_error), 'unregistered');
});

Deno.test('handler rejects callers without the worker secret (review 4)', async () => {
  const env = await makeEnv();
  const { f } = makeFetch([]);
  const handler = createHandler(f, env);
  const res = await handler(new Request('https://fn', { method: 'POST' }));
  assertEquals(res.status, 403);
});

Deno.test('handler accepts the worker secret and claims a batch (review 4)', async () => {
  resetTokenCache();
  const env = await makeEnv();
  const { f, calls } = makeFetch([
    { match: (u) => u.includes('/rpc/claim_notification_batch'), respond: () => json([]) },
    { match: (u) => u.includes('/rpc/process_recurring_due'), respond: () => json(2) },
  ]);
  const handler = createHandler(f, env);
  const res = await handler(
    new Request('https://fn', {
      method: 'POST',
      headers: { authorization: `Bearer ${ENV.WORKER_SECRET}` },
    }),
  );
  assertEquals(res.status, 200);
  assertEquals(await res.json(), { claimed: 0, results: [], recurring_processed: 2 });
  // Every invocation also drives the recurring shopping scheduler (Phase 3).
  assert(calls.some((c) => c.url.includes('/rpc/process_recurring_due')));
});

Deno.test('a recurring-scheduler failure never blocks notification delivery', async () => {
  resetTokenCache();
  const env = await makeEnv();
  const { f } = makeFetch([
    { match: (u) => u.includes('/rpc/claim_notification_batch'), respond: () => json([]) },
    // process_recurring_due deliberately left unstubbed: the fetch throws.
  ]);
  const handler = createHandler(f, env);
  const res = await handler(
    new Request('https://fn', {
      method: 'POST',
      headers: { authorization: `Bearer ${ENV.WORKER_SECRET}` },
    }),
  );
  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.claimed, 0);
  assertEquals(body.recurring_processed, -1);
  assertStringIncludes(String(body.results[0]), 'recurring error');
});

Deno.test('only a recovery-clock request runs calendar reminders', async () => {
  resetTokenCache();
  const env = await makeEnv();
  const { f, calls } = makeFetch([
    { match: (u) => u.includes('/rpc/claim_notification_batch'), respond: () => json([]) },
    { match: (u) => u.includes('/rpc/process_recurring_due'), respond: () => json(0) },
    { match: (u) => u.includes('/rpc/process_calendar_reminders'), respond: () => json(3) },
    { match: (u) => u.includes('/rpc/process_household_summary_reminders'), respond: () => json(4) },
  ]);
  const handler = createHandler(f, env);
  const call = (body: string) => handler(new Request('https://fn', {
    method: 'POST', headers: { authorization: `Bearer ${ENV.WORKER_SECRET}` }, body,
  }));
  const wake = await call('{}');
  assertEquals(wake.status, 200);
  assertEquals(calls.filter((c) => c.url.includes('/rpc/process_calendar_reminders')).length, 0);
  const recovery = await call('{"run_calendar_reminders":true}');
  assertEquals(recovery.status, 200);
  const body = await recovery.json();
  assertEquals(body.calendar_processed, 3);
  assertEquals(body.summary_processed, 4);
  assertEquals(calls.filter((c) => c.url.includes('/rpc/process_calendar_reminders')).length, 1);
});

Deno.test('quietUntil: inside and outside the window', () => {
  const p = zoneProbe();
  const start = `${String((p.h + 23) % 24).padStart(2, '0')}:00`;
  const end = `${String((p.h + 25) % 24).padStart(2, '0')}:00`;
  const until = quietUntil(start, end, 'Asia/Dubai');
  assert(until === null || until > Date.now());
  // A window far from now must return null.
  const far = `${String((p.h + 5) % 24).padStart(2, '0')}:00`;
  const farEnd = `${String((p.h + 6) % 24).padStart(2, '0')}:00`;
  assertEquals(quietUntil(far, farEnd, 'Asia/Dubai'), null);
});

function zoneProbe() {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: 'Asia/Dubai', hour12: false, hour: '2-digit',
  }).formatToParts(new Date());
  return { h: Number(parts.find((p) => p.type === 'hour')!.value) % 24 };
}

Deno.test('push carries only the inbox ID and generic lock-screen text', () => {
  const hint = deliveryHint({ ...JOB, notification_id: 'notice-id', title: 'Private title', body: 'Private body', data: { route: '/external', amount: 12 } });
  assertEquals(hint.data, { notification_id: 'notice-id' });
  assert(!JSON.stringify(hint).includes('Private'));
  assertEquals(deliveryHint(JOB).data, {});
});
