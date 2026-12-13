begin;
set local search_path=public,extensions,pg_catalog;
select plan(14);
insert into auth.users(id,email) values
 ('8b000000-0000-4000-8000-000000000001','discount-owner@test.talabat.local'),
 ('8b000000-0000-4000-8000-000000000002','discount-other@test.talabat.local');
create temp table discount_home(id uuid);
grant select,insert on discount_home to authenticated;
set local role authenticated;
set local request.jwt.claims='{"sub":"8b000000-0000-4000-8000-000000000001"}';
insert into discount_home select public.create_household('Discount test');
reset role;
-- Two confirmed receipts this month, one last month; one receipt unconfirmed.
insert into public.receipts(id,household_id,store,purchased_on,currency,total) select
 r,h.id,'Corner',d,'AED',100 from discount_home h,
 (values ('8b000000-0000-4000-8000-000000000010'::uuid,date '2026-12-03'),
         ('8b000000-0000-4000-8000-000000000011'::uuid,date '2026-12-05'),
         ('8b000000-0000-4000-8000-000000000012'::uuid,date '2026-11-20'),
         ('8b000000-0000-4000-8000-000000000013'::uuid,date '2026-12-06')) as x(r,d);
insert into public.expenses(household_id,purchase_key,receipt_id,label,purchased_on,currency,amount)
select h.id,r.id,r.id,'Test purchase',r.purchased_on,'AED',100 from discount_home h
 join public.receipts r on r.household_id=h.id where r.id<>'8b000000-0000-4000-8000-000000000013';
create function pg_temp.record(p_receipt uuid,p_rev int,p_amount text) returns void language sql as $$
 select public.record_receipt_discount(id,p_receipt,p_rev,p_amount) from discount_home
$$;
create function pg_temp.current(p_receipt uuid) returns jsonb language sql as $$
 select public.read_receipt_discount(id,p_receipt) from discount_home
$$;
create function pg_temp.month(p_month date default date '2026-12-01', p_currency text default 'AED') returns jsonb language sql as $$
 select public.monthly_recorded_receipt_discounts(id,p_month,p_currency) from discount_home
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"8b000000-0000-4000-8000-000000000001"}';
select is(pg_temp.current('8b000000-0000-4000-8000-000000000010'),'{"revision": 0, "amount_minor": null}'::jsonb,'unrecorded receipt starts at revision 0 with no amount');
select lives_ok($$select pg_temp.record('8b000000-0000-4000-8000-000000000010',0,'12.50')$$,'record an explicit discount');
select is(pg_temp.current('8b000000-0000-4000-8000-000000000010')->>'amount_minor','1250','amount stored in minor units');
select lives_ok($$select pg_temp.record('8b000000-0000-4000-8000-000000000010',1,'12.50')$$,'same amount is a no-op');
select is((pg_temp.current('8b000000-0000-4000-8000-000000000010')->>'revision')::int,1,'no-op does not append history');
select throws_ok($$select pg_temp.record('8b000000-0000-4000-8000-000000000010',0,'9.00')$$,'40001',null,'stale revision rejected');
select lives_ok($$select pg_temp.record('8b000000-0000-4000-8000-000000000010',1,null)$$,'clearing the record appends a revision');
select is(pg_temp.current('8b000000-0000-4000-8000-000000000010')->>'amount_minor',null,'cleared record has no amount');
select throws_ok($$select pg_temp.record('8b000000-0000-4000-8000-000000000013',0,'5.00')$$,'22023',null,'discount requires a confirmed receipt');
select throws_ok($$select pg_temp.record('8b000000-0000-4000-8000-000000000010',2,'-1')$$,'22023',null,'negative discount rejected');
select lives_ok($$select pg_temp.record('8b000000-0000-4000-8000-000000000011',0,'3.00')$$,'second receipt records independently');
select is(pg_temp.month(),'{"receipts": 2, "recorded": 1, "total_minor": "300"}'::jsonb,'monthly total covers confirmed receipts in month and currency with coverage count');
set local request.jwt.claims='{"sub":"8b000000-0000-4000-8000-000000000002"}';
select throws_ok($$select pg_temp.month()$$,'42501',null,'outsider cannot read discount totals');
reset role;
select ok(not has_function_privilege('anon','public.record_receipt_discount(uuid,uuid,int,text)','EXECUTE'),'no anonymous record');
select finish();
rollback;
