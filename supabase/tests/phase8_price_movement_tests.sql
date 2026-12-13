begin;
set local search_path=public,extensions,pg_catalog;
select plan(8);
insert into auth.users(id,email) values
 ('8a000000-0000-4000-8000-000000000001','price-move-owner@test.talabat.local'),
 ('8a000000-0000-4000-8000-000000000002','price-move-other@test.talabat.local');
create temp table price_move_home(id uuid);
grant select,insert on price_move_home to authenticated;
set local role authenticated;
set local request.jwt.claims='{"sub":"8a000000-0000-4000-8000-000000000001"}';
insert into price_move_home select public.create_household('Price movement test');
reset role;
create temp table price_move_points(receipt uuid, store text, purchased date, currency text,
 quantity numeric, paid numeric, size numeric, unit text, confirmed boolean);
insert into price_move_points values
 ('8a000000-0000-4000-8000-000000000010',' Corner ','2026-11-12','AED',1,10,500,'g',true),
 ('8a000000-0000-4000-8000-000000000011','Corner','2026-11-26','AED',2,18,0.5,'kg',true),
 ('8a000000-0000-4000-8000-000000000012','Corner','2026-12-02','AED',2,24,500,'g',true),
 ('8a000000-0000-4000-8000-000000000013','Corner','2026-12-03','AED',1,90,1000,'g',true),
 ('8a000000-0000-4000-8000-000000000014','Other','2026-12-04','AED',1,100,500,'g',true),
 ('8a000000-0000-4000-8000-000000000015','Corner','2026-12-04','USD',1,100,500,'g',true),
 ('8a000000-0000-4000-8000-000000000016','Corner','2026-12-04','AED',1,100,500,'g',false),
 ('8a000000-0000-4000-8000-000000000017','Corner','2026-11-04','AED',1,12,500,'g',true);
insert into public.receipts(id,household_id,store,purchased_on,currency,total)
select p.receipt,h.id,p.store,p.purchased,p.currency,p.paid from price_move_points p cross join price_move_home h;
insert into public.receipt_items(household_id,receipt_id,line_number,name,quantity,line_total)
select h.id,p.receipt,1,'Test rice',p.quantity,p.paid from price_move_points p cross join price_move_home h;
insert into public.expenses(household_id,purchase_key,receipt_id,label,purchased_on,currency,amount)
select h.id,p.receipt,p.receipt,'Test purchase',p.purchased,p.currency,p.paid
from price_move_points p cross join price_move_home h where p.confirmed;
insert into public.product_price_history(household_id,receipt_id,line_number,product_id,product_name,package_size,package_unit)
select h.id,p.receipt,1,'8a000000-0000-4000-8000-000000000020','Test rice',p.size,p.unit
from price_move_points p cross join price_move_home h;
insert into public.receipt_metadata_corrections(household_id,receipt_id,revision,store,receipt_date,reason,created_by)
select id,'8a000000-0000-4000-8000-000000000017',1,'Corner','2026-12-20','Test date correction','8a000000-0000-4000-8000-000000000001' from price_move_home;
create function pg_temp.movement(p_month date default date '2026-12-01', p_currency text default 'AED') returns jsonb language sql as $$
 select public.monthly_confirmed_price_movement(id,p_month,p_currency) from price_move_home
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"8a000000-0000-4000-8000-000000000001"}';
select is(pg_temp.movement()->>'comparable','1','compares only a matching store, product, package and currency');
select is(pg_temp.movement()#>>'{changes,0,before_minor}','933','previous rate weights by actual package counts');
select is(pg_temp.movement()#>>'{changes,0,after_minor}','1200','only confirmed lines after receipt-date correction');
select is(pg_temp.movement()#>>'{changes,0,percent}','29','change rounds only after calculation');
select is(pg_temp.movement(date '2026-12-01','USD')->'changes','[]'::jsonb,'missing comparison is an empty list, never 0 percent');
select throws_ok($$select pg_temp.movement(date '2026-12-02')$$,'22023',null,'invalid month rejected');
set local request.jwt.claims='{"sub":"8a000000-0000-4000-8000-000000000002"}';
select throws_ok($$select pg_temp.movement()$$,'42501',null,'outsider cannot read household comparisons');
reset role;
select ok(not has_function_privilege('anon','public.monthly_confirmed_price_movement(uuid,date,text)','EXECUTE'),'no anonymous execute');
select finish();
rollback;
