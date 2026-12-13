begin;
set local search_path=public,extensions,pg_catalog;
select plan(6);
insert into auth.users(id,email) values
 ('89000000-0000-4000-8000-000000000001','stock-activity-owner@test.talabat.local'),
 ('89000000-0000-4000-8000-000000000002','stock-activity-other@test.talabat.local');
create temp table stock_activity_home(id uuid);
grant select,insert on stock_activity_home to authenticated;
set local role authenticated;
set local request.jwt.claims='{"sub":"89000000-0000-4000-8000-000000000001"}';
insert into stock_activity_home select public.create_household('Inventory activity test');
reset role;
insert into public.inventory_items(id,household_id,name)
select '89000000-0000-4000-8000-000000000010',id,'Test pantry item' from stock_activity_home;
insert into public.inventory_batches(id,household_id,item_id,quantity,expires_on)
select v.batch::uuid,h.id,'89000000-0000-4000-8000-000000000010',1,date '2026-11-30'
from stock_activity_home h cross join (values ('89000000-0000-4000-8000-000000000011'),('89000000-0000-4000-8000-000000000012')) v(batch);
insert into public.inventory_transactions(household_id,batch_id,operation_id,kind,quantity_delta,previous_expiry,recorded_at,reason)
select h.id, v.batch::uuid, gen_random_uuid(), v.kind, v.qty, v.expiry::date, v.recorded::timestamptz,'Test reason not returned'
from stock_activity_home h cross join (values
 ('89000000-0000-4000-8000-000000000011','add',1,null,'2026-11-30T20:00Z'),
 ('89000000-0000-4000-8000-000000000011','consume',-1,'2026-12-01','2026-12-01T00:00Z'),
 ('89000000-0000-4000-8000-000000000011','discard',-1,'2026-11-30','2026-12-02T00:00Z'),
 ('89000000-0000-4000-8000-000000000012','discard',-1,null,'2026-12-02T00:00Z'),
 ('89000000-0000-4000-8000-000000000012','correct',1,'2026-11-30','2026-12-31T19:59Z'),
 ('89000000-0000-4000-8000-000000000012','discard',-1,'2026-11-30','2026-12-31T20:00Z')
) v(batch,kind,qty,expiry,recorded);
create function pg_temp.activity(p_month date default date '2026-12-01') returns jsonb language sql as $$
 select public.monthly_inventory_activity(id,p_month) from stock_activity_home
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"89000000-0000-4000-8000-000000000001"}';
select is(pg_temp.activity(),'{"added":1,"used":1,"corrected":1,"discarded":2,"past_date_discards":1,"discarded_products":1}'::jsonb,'counts only confirmed movement events, grouping discarded products separately');
select is(pg_temp.activity(date '2026-11-01')->>'discarded','0','a household month with no records returns zero');
select is(pg_temp.activity(date '2027-01-01')->>'discarded','1','exact next household midnight starts next month');
select throws_ok($$select pg_temp.activity(date '2026-12-02')$$,'22023',null,'invalid report month rejected');
set local request.jwt.claims='{"sub":"89000000-0000-4000-8000-000000000002"}';
select throws_ok($$select pg_temp.activity()$$,'42501',null,'nonmember denied access');
reset role;
select ok(not has_function_privilege('anon','public.monthly_inventory_activity(uuid,date)','EXECUTE'),'no anonymous execute');
select finish();
rollback;
