#!/usr/bin/env bash
# Requires the isolated PostgreSQL container from the repository's db-tests job.
set -euo pipefail

psql() { docker exec -i pg psql -XAtq -v ON_ERROR_STOP=1 -U postgres -d talabat_test "$@"; }
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

psql <<'SQL'
insert into auth.users(id,email) values
  ('51000000-0000-4000-8000-000000000001','concurrent-owner@test.talabat.local'),
  ('51000000-0000-4000-8000-000000000002','concurrent-member@test.talabat.local');
set role authenticated;
set request.jwt.claims = '{"sub":"51000000-0000-4000-8000-000000000001"}';
select public.create_household('Concurrent finance test');
select public.create_invitation(public.current_user_household_id()) as invite \gset
insert into public.shopping_sessions(id, household_id, started_by)
  values ('51000000-0000-4000-8000-000000000010',public.current_user_household_id(),auth.uid());
set request.jwt.claims = '{"sub":"51000000-0000-4000-8000-000000000002"}';
select public.accept_invitation(:'invite');
SQL

psql > "$scratch/first" 2>&1 <<'SQL' &
set application_name = 'phase5_first_settlement';
set role authenticated;
set request.jwt.claims = '{"sub":"51000000-0000-4000-8000-000000000001"}';
begin;
select public.reconcile_purchase(public.current_user_household_id(),
  '51000000-0000-4000-8000-000000000011','51000000-0000-4000-8000-000000000010',
  '{"amount":"42.37","currency":"AED","label":"Concurrent purchase","purchased_on":"2026-12-03"}',
  null,'51000000-0000-4000-8000-000000000010',true);
select pg_sleep(8);
commit;
SQL
first_pid=$!

ready=0
for attempt in {1..30}; do
  if [[ $(psql -c "select count(*) from pg_stat_activity where application_name='phase5_first_settlement' and wait_event='PgSleep'") == 1 ]]; then
    ready=1
    break
  fi
  sleep .1
done
if [[ "$ready" != 1 ]]; then
  cat "$scratch/first"
  echo 'The first transaction did not reach the held-lock barrier' >&2
  exit 1
fi

psql > "$scratch/second" 2>&1 <<'SQL' &
set application_name = 'phase5_second_settlement';
set role authenticated;
set request.jwt.claims = '{"sub":"51000000-0000-4000-8000-000000000002"}';
select public.reconcile_purchase(public.current_user_household_id(),
  '51000000-0000-4000-8000-000000000012','51000000-0000-4000-8000-000000000010',
  '{"amount":"42.37","currency":"AED","label":"Concurrent purchase","purchased_on":"2026-12-03"}',
  '{"id":"51000000-0000-4000-8000-000000000013"}','51000000-0000-4000-8000-000000000010',true);
SQL
second_pid=$!

blocked=0
for attempt in {1..30}; do
  if [[ $(psql -c "select count(*) from pg_stat_activity where application_name='phase5_second_settlement' and wait_event_type='Lock' and cardinality(pg_blocking_pids(pid)) > 0") == 1 ]]; then
    blocked=1
    break
  fi
  sleep .1
done
if ! wait "$first_pid"; then cat "$scratch/first"; exit 1; fi
if ! wait "$second_pid"; then cat "$scratch/second"; exit 1; fi
if [[ "$blocked" != 1 ]]; then
  echo 'The two settlement requests were not observed contending' >&2
  exit 1
fi

first_id=$(sed -n '1p' "$scratch/first")
second_id=$(sed -n '1p' "$scratch/second")
if [[ -z "$first_id" || "$first_id" != "$second_id" ]]; then
  echo 'The settlement requests did not resolve to the same expense' >&2
  exit 1
fi
result=$(psql <<'SQL'
select count(*), count(e.receipt_id), min(s.status::text), min(s.actual_total)
  from public.expenses e
  join public.shopping_sessions s on s.id = e.shopping_session_id and s.household_id = e.household_id
  where e.shopping_session_id = '51000000-0000-4000-8000-000000000010';
SQL
)
if [[ "$result" != '1|1|completed|42.37' ]]; then
  echo "Unexpected concurrent settlement result: $result" >&2
  exit 1
fi
echo 'Two overlapping settlement requests returned one expense and one linked receipt.'
