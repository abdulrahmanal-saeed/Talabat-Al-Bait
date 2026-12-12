begin;
set local search_path = public, extensions, pg_catalog;
select plan(41);

create schema tests;
grant usage on schema tests to authenticated, anon;
create function tests.denied(p_sql text, p_state text)
returns boolean language plpgsql as $$
begin
  execute p_sql;
  return false;
exception when others then
  return sqlstate = p_state;
end;
$$;

create temporary table fixture (key text primary key, value text not null);
grant select, insert, update on fixture to authenticated;
create function tests.id(p_key text) returns uuid language sql as $$
  select value::uuid from fixture where key = p_key
$$;

insert into auth.users (id, email) values
  ('50000000-0000-4000-8000-000000000001', 'finance-owner@test.talabat.local'),
  ('50000000-0000-4000-8000-000000000002', 'finance-member@test.talabat.local'),
  ('50000000-0000-4000-8000-000000000003', 'finance-outsider@test.talabat.local');

set local role authenticated;
set local request.jwt.claims = '{"sub":"50000000-0000-4000-8000-000000000001"}';
insert into fixture values ('household', public.create_household('Finance test')::text);
insert into fixture values ('invite', public.create_invitation(tests.id('household')));
set local request.jwt.claims = '{"sub":"50000000-0000-4000-8000-000000000002"}';
select public.accept_invitation((select value from fixture where key = 'invite'));
set local request.jwt.claims = '{"sub":"50000000-0000-4000-8000-000000000003"}';
insert into fixture values ('other_home', public.create_household('Other finances')::text);
insert into public.shopping_sessions(id, household_id, started_by)
 values ('50000000-0000-4000-8000-000000000008', tests.id('other_home'), auth.uid());

set local request.jwt.claims = '{"sub":"50000000-0000-4000-8000-000000000001"}';
insert into public.shopping_sessions(id, household_id, started_by)
  values ('50000000-0000-4000-8000-000000000010', tests.id('household'), auth.uid());

insert into fixture values ('receipt_first', public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000011','50000000-0000-4000-8000-000000000009',
  '{"amount":"100.10","currency":"AED","label":"Weekly groceries","purchased_on":"2026-12-01","category":"Groceries"}',
  '{"id":"50000000-0000-4000-8000-000000000012","store":"Test market","items":[{"name":"Rice","quantity":"2.25","line_total":"11.02"}]}')::text);

select is(public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000013','50000000-0000-4000-8000-000000000009',
  '{"amount":"100.10","currency":"AED","label":"Weekly groceries","purchased_on":"2026-12-01","category":"groceries"}',
  null, '50000000-0000-4000-8000-000000000010', true),
  tests.id('receipt_first'), 'receipt-first settlement attaches the session to one expense');
select is((select payload #>> '{items,0,total_minor}' from public.finance_changes where entity = 'receipt'),
  '1102', 'receipt items use integer minor units in the feed');
select is((select actual_total from public.shopping_sessions where id = '50000000-0000-4000-8000-000000000010'),
  100.10::numeric, 'settlement stores only the confirmed exact session amount');
select is((select status::text from public.shopping_sessions where id = '50000000-0000-4000-8000-000000000010'),
  'completed', 'settlement closes the session in the same request');
select is((select receipt_id::text from public.shopping_sessions where id = '50000000-0000-4000-8000-000000000010'),
  '50000000-0000-4000-8000-000000000012', 'session keeps its linked receipt');

insert into public.shopping_sessions(id, household_id, started_by)
  values ('50000000-0000-4000-8000-000000000020', tests.id('household'), auth.uid());
select ok(tests.denied($q$update public.shopping_sessions
  set receipt_id='50000000-0000-4000-8000-000000000099'
  where id='50000000-0000-4000-8000-000000000020'$q$, '23503'),
  'a client cannot set a session receipt to an unverified source');
insert into fixture values ('session_first', public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000021','50000000-0000-4000-8000-000000000020',
  '{"amount":"200.50","currency":"AED","label":"Second shop","purchased_on":"2026-12-31","category":"groceries"}',
  null, '50000000-0000-4000-8000-000000000020', true)::text);

select is(public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000022','50000000-0000-4000-8000-000000000025',
  '{"amount":"200.50","currency":"AED","label":"Second shop","purchased_on":"2026-12-31"}',
  '{"id":"50000000-0000-4000-8000-000000000023"}',
  '50000000-0000-4000-8000-000000000020'), tests.id('session_first'),
  'session-first reconciliation uses the actual link even with another proposed purchase key');
select is(public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000022','50000000-0000-4000-8000-000000000025',
  '{"amount":"200.50","currency":"AED","label":"Second shop","purchased_on":"2026-12-31"}',
  '{"id":"50000000-0000-4000-8000-000000000023"}',
  '50000000-0000-4000-8000-000000000020'), tests.id('session_first'), 'a lost ack returns the same expense');
select is((select count(distinct record_id)::int from public.finance_changes where entity = 'expense'),
  2, 'receipt and session never create duplicate canonical expenses');
select ok(tests.denied($q$select public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000022','50000000-0000-4000-8000-000000000025',
  '{"amount":"10","currency":"AED","label":"Different request","purchased_on":"2026-12-31"}')$q$, '22023'),
  'reusing an operation ID for a different payload is rejected');
select ok(tests.denied($q$select public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000024','50000000-0000-4000-8000-000000000009',
  '{"amount":"100.10","currency":"AED","label":"Conflicting links","purchased_on":"2026-12-31"}',
  null,'50000000-0000-4000-8000-000000000020')$q$, '23505'),
  'an attempt to join two different existing spends needs explicit review');
select ok(tests.denied($q$select public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000026','50000000-0000-4000-8000-000000000020',
  '{"amount":"200.49","currency":"AED","label":"Different amount","purchased_on":"2026-12-31"}')$q$, '22023'),
  'a conflicting amount does not overwrite canonical spending');
select ok(tests.denied($q$select public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000027','50000000-0000-4000-8000-000000000020',
  '{"amount":"200.501","currency":"AED","label":"Invalid precision","purchased_on":"2026-12-31"}')$q$, '22023'),
  'canonical amounts reject additional decimal places instead of rounding');

insert into fixture values ('refund', public.record_expense_adjustment(tests.id('household'),
  '50000000-0000-4000-8000-000000000031',tests.id('receipt_first'),'partial_refund','20.25','Part of purchase refunded')::text);
select is(public.record_expense_adjustment(tests.id('household'),
  '50000000-0000-4000-8000-000000000031',tests.id('receipt_first'),'partial_refund','20.25','Part of purchase refunded'),
  tests.id('refund'), 'an adjustment retry returns the original event');
select public.record_expense_adjustment(tests.id('household'),
  '50000000-0000-4000-8000-000000000032',tests.id('receipt_first'),'correction','0.15','Correct confirmed total');
select public.record_expense_adjustment(tests.id('household'),
  '50000000-0000-4000-8000-000000000033',tests.id('receipt_first'),'return','30','Returned item');
select ok(tests.denied($q$select public.record_expense_adjustment(tests.id('household'),
  '50000000-0000-4000-8000-000000000034',tests.id('receipt_first'),'return','50.01','Too much')$q$, '22023'),
  'refunds and returns cannot drive net spend below zero');
select public.record_expense_adjustment(tests.id('household'),
  '50000000-0000-4000-8000-000000000035',tests.id('session_first'),'refund','200.50','Full refund');
select is((select count(*)::int from public.finance_changes where entity='adjustment'), 4,
  'each confirmed adjustment has one append-only event');
select is((select payload->>'amount_minor' from public.finance_changes where record_id=tests.id('receipt_first')
  order by id desc limit 1), '10010', 'audit operations leave the original amount intact');

select public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000041','50000000-0000-4000-8000-000000000042',
  '{"amount":"9.50","currency":"AED","label":"January purchase","purchased_on":"2027-01-01","category":"groceries"}');
select public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000043','50000000-0000-4000-8000-000000000044',
  '{"amount":"5.08","currency":"USD","label":"Other currency","purchased_on":"2026-12-01"}');
select public.set_finance_budget(tests.id('household'),
  '50000000-0000-4000-8000-000000000045','2026-12-01','AED','300.10');
select public.set_finance_budget(tests.id('household'),
  '50000000-0000-4000-8000-000000000046','2026-12-01','AED','100.25','Groceries');
select is((select spend_minor from public.finance_month_summary(tests.id('household'),'2026-12-01','AED') where category=''),
  5000::numeric, 'monthly spend uses effective amounts, excluding January and other currencies');
select is((select remaining_minor from public.finance_month_summary(tests.id('household'),'2026-12-01','AED') where category=''),
  25010::numeric, 'monthly balance is exact in minor units');
select is((select remaining_minor from public.finance_month_summary(tests.id('household'),'2026-12-01','AED') where category='groceries'),
  5025::numeric, 'category limit and net spend reconcile independently');
select is((select spend_minor from public.finance_month_summary(tests.id('household'),'2026-12-01','USD') where category=''),
  508::numeric, 'a different currency keeps its own ledger total');

set local request.jwt.claims = '{"sub":"50000000-0000-4000-8000-000000000002"}';
select is((select spend_minor from public.finance_month_summary(tests.id('household'),'2026-12-01','AED') where category=''),
  5000::numeric, 'a household member can read the exact summary');
select ok(tests.denied($q$select public.set_finance_budget(tests.id('household'),
  '50000000-0000-4000-8000-000000000047','2026-12-01','AED','500')$q$, '42501'),
  'members cannot change household budget limits');
select ok(tests.denied('update public.expenses set amount=1', '42501'),
  'members cannot rewrite canonical expenses directly');
select ok(tests.denied($q$select public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000048','50000000-0000-4000-8000-000000000049',
  '{"amount":"1","currency":"AED","label":"Wrong session","purchased_on":"2026-12-31"}',
  null,'50000000-0000-4000-8000-000000000008',true)$q$, '22023'),
  'a valid member cannot reconcile a different household session');

-- Checkout client shape: session ID doubles as purchase key; phones derive
-- the same new receipt ID but use distinct actor-scoped operation IDs.
set local request.jwt.claims = '{"sub":"50000000-0000-4000-8000-000000000001"}';
insert into public.shopping_sessions(id, household_id, started_by)
  values ('50000000-0000-4000-8000-000000000050', tests.id('household'), auth.uid());
insert into fixture values ('checkout', public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000051','50000000-0000-4000-8000-000000000050',
  '{"amount":"42.37","currency":"AED","label":"Checkout","purchased_on":"2026-12-13"}',
  '{"id":"50000000-0000-4000-8000-000000000052"}',
  '50000000-0000-4000-8000-000000000050',true)::text);
set local request.jwt.claims = '{"sub":"50000000-0000-4000-8000-000000000002"}';
select is(public.reconcile_purchase(tests.id('household'),
  '50000000-0000-4000-8000-000000000053','50000000-0000-4000-8000-000000000050',
  '{"amount":"42.37","currency":"AED","label":"Checkout","purchased_on":"2026-12-13"}',
  '{"id":"50000000-0000-4000-8000-000000000052"}',
  '50000000-0000-4000-8000-000000000050',true), tests.id('checkout'),
  'second household member checkout returns the same expense');
select is((select count(*)::int from public.finance_changes where entity='receipt' and record_id='50000000-0000-4000-8000-000000000052'),
  1, 'checkout writes one receipt event');
select is((select count(*)::int from public.finance_changes where entity='expense' and record_id=tests.id('checkout')),
  1, 'checkout writes one expense event');
select is((select actual_total from public.shopping_sessions where id='50000000-0000-4000-8000-000000000050'),
  42.37::numeric, 'checkout retains the confirmed total across devices');
select is((select receipt_id from public.shopping_sessions where id='50000000-0000-4000-8000-000000000050'),
  '50000000-0000-4000-8000-000000000052'::uuid, 'checkout retains one linked receipt across devices');

select is(public.correct_receipt_metadata(tests.id('household'),
  '50000000-0000-4000-8000-000000000055','50000000-0000-4000-8000-000000000052',0,
  'Correct store','2027-01-01','Date printed on receipt'),
  '50000000-0000-4000-8000-000000000052'::uuid,'receipt correction appends a revision');
select is(public.correct_receipt_metadata(tests.id('household'),
  '50000000-0000-4000-8000-000000000055','50000000-0000-4000-8000-000000000052',0,
  'Correct store','2027-01-01','Date printed on receipt'),
  '50000000-0000-4000-8000-000000000052'::uuid,'lost acknowledgement replays the original correction');
select is((select count(*)::int from public.finance_changes where entity='receipt' and record_id='50000000-0000-4000-8000-000000000052'),
  2,'only one new receipt event was added');
select is((select payload->>'receipt_date' from public.finance_changes where entity='receipt' and record_id='50000000-0000-4000-8000-000000000052' order by id desc limit 1),
  '2027-01-01','receipt date is displayed independently');
select is((select payload->>'reason' from (select jsonb_array_elements(payload->'corrections') as payload from public.finance_changes where entity='receipt' and record_id='50000000-0000-4000-8000-000000000052') c),
  'Date printed on receipt','reason is available in the audit history');
select is((select payload->>'purchased_on' from public.finance_changes where entity='expense' and record_id=tests.id('checkout')),
  '2026-12-13','spending month stays tied to original purchase date');
select is((select payload->>'amount_minor' from public.finance_changes where entity='expense' and record_id=tests.id('checkout')),
  '4237','committed spending remains unchanged');
select ok(tests.denied($q$select public.correct_receipt_metadata(tests.id('household'),
  '50000000-0000-4000-8000-000000000056','50000000-0000-4000-8000-000000000052',0,
  'Stale store','2027-01-01','Stale revision')$q$, '22023'), 'a stale edit cannot overwrite the new metadata');
select ok(tests.denied('update public.receipt_metadata_corrections set store = null', '42501'),
  'clients cannot rewrite the correction audit directly');

set local request.jwt.claims = '{"sub":"50000000-0000-4000-8000-000000000003"}';
select is((select count(*)::int from public.finance_changes), 0,
  'an outsider cannot read another household change feed');
select ok(tests.denied($q$select public.finance_month_summary(tests.id('household'),'2026-12-01','AED')$q$, '42501'),
  'an outsider cannot read another household budget summary');

select * from finish();
rollback;
