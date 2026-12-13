begin;
set local search_path=public,extensions,pg_catalog;
select plan(9);
insert into auth.users(id,email) values
 ('88000000-0000-4000-8000-000000000001','trip-analytics-owner@test.talabat.local'),
 ('88000000-0000-4000-8000-000000000002','trip-analytics-other@test.talabat.local');
create temp table trip_analysis_home(id uuid);
grant select,insert on trip_analysis_home to authenticated;
set local role authenticated;
set local request.jwt.claims='{"sub":"88000000-0000-4000-8000-000000000001"}';
insert into trip_analysis_home select public.create_household('Trip analytics test');
reset role;
insert into public.shopping_sessions(household_id,id,started_by,status,store,ended_at,actual_total)
select h.id, v.id::uuid, '88000000-0000-4000-8000-000000000001', v.status::public.session_status,
 v.store, v.ended::timestamptz, v.amount::numeric
from trip_analysis_home h cross join (values
 ('88000000-0000-4000-8000-000000000010','completed',' Corner ','2026-11-30T20:00Z',99),
 ('88000000-0000-4000-8000-000000000011','completed','Corner','2026-12-01T00:00Z',0),
 ('88000000-0000-4000-8000-000000000012','completed',null,'2026-12-15T00:00Z',45),
 ('88000000-0000-4000-8000-000000000013','completed','Other','2026-12-31T20:00Z',70),
 ('88000000-0000-4000-8000-000000000014','active','Never','2026-12-06T00:00Z',95)
) v(id,status,store,ended,amount);
insert into public.expenses(id,household_id,purchase_key,shopping_session_id,label,purchased_on,currency,amount)
select v.expense::uuid,h.id,v.expense::uuid,v.trip::uuid,'Test expense',date '2026-11-10',v.currency,v.amount
from trip_analysis_home h cross join (values
 ('88000000-0000-4000-8000-000000000020','88000000-0000-4000-8000-000000000010','AED',21.50),
 ('88000000-0000-4000-8000-000000000021','88000000-0000-4000-8000-000000000012','USD',45.00),
 ('88000000-0000-4000-8000-000000000022','88000000-0000-4000-8000-000000000013','AED',70.00)
) v(expense,trip,currency,amount);
insert into public.expense_adjustments(household_id,expense_id,kind,delta,reason)
select id,'88000000-0000-4000-8000-000000000020','partial_refund',-1.25,'Test partial refund' from trip_analysis_home;
create function pg_temp.report(p_currency text default 'AED') returns jsonb language sql as $$
 select public.monthly_shopping_trip_analysis(id, date '2026-12-01', p_currency) from trip_analysis_home
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"88000000-0000-4000-8000-000000000001"}';
select is(pg_temp.report()->>'completed','3','includes both exact local edges correctly and excludes active');
select is(pg_temp.report()->>'unnamed','1','reports trips lacking a store');
select is(pg_temp.report()->'stores','[{"name":"Corner","trips":2}]'::jsonb,'groups trimmed trip names, not receipts');
select is(pg_temp.report()->>'priced','1','only counts linked confirmed costs in the selected currency');
select is(pg_temp.report()->>'average_minor','2025','uses linked net expense, not checkout estimate or expense date');
select is(pg_temp.report('EUR')->'average_minor','null'::jsonb,'missing selected currency does not produce zero');
select throws_ok($$select pg_temp.report('aed')$$,'22023',null,'invalid currency rejected');
set local request.jwt.claims='{"sub":"88000000-0000-4000-8000-000000000002"}';
select throws_ok($$select pg_temp.report()$$,'42501',null,'nonmember denied access');
reset role;
select ok(not has_function_privilege('anon','public.monthly_shopping_trip_analysis(uuid,date,text)','EXECUTE'),'no anonymous execute');
select finish();
rollback;
