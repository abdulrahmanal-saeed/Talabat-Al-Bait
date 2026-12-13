begin;
set local search_path=public,extensions,pg_catalog;
select plan(13);
insert into auth.users(id,email) values
 ('70000000-0000-4000-8000-000000000001','lowstock-owner@test.talabat.local'),
 ('70000000-0000-4000-8000-000000000003','lowstock-outsider@test.talabat.local');
create temp table lowstock_fixture(key text primary key,id uuid);
grant select,insert on lowstock_fixture to authenticated;
create function pg_temp.low_id(k text) returns uuid language sql as $$
 select id from pg_temp.lowstock_fixture where key=k
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"70000000-0000-4000-8000-000000000001"}';
insert into lowstock_fixture values ('home',public.create_household('Low stock test'));
select lives_ok($$insert into lowstock_fixture values('rice',public.upsert_inventory_item(pg_temp.low_id('home'),
 '70000000-0000-4000-8000-000000000007','{"name":"Rice","unit":"kg","low_stock_threshold":"0.5"}'))$$,'item created with threshold');
select throws_ok($$select public.upsert_inventory_item(pg_temp.low_id('home'),
 '70000000-0000-4000-8000-000000000008','{"name":"Oil","unit":"l","low_stock_threshold":"1.2345"}')$$,'22023',null,'inexact threshold denied');
select throws_ok($$select public.upsert_inventory_item(pg_temp.low_id('home'),
 '70000000-0000-4000-8000-000000000009','{"name":"Oil","unit":"l","low_stock_threshold":"0"}')$$,'22023',null,'zero threshold denied');
select lives_ok($$select public.upsert_inventory_item(pg_temp.low_id('home'),
 '70000000-0000-4000-8000-000000000010',jsonb_build_object('id',pg_temp.low_id('rice'),'name','Rice','unit','kg','low_stock_threshold','1'))$$,'threshold updated');
reset role;
select is((select low_stock_threshold from public.inventory_items where id=pg_temp.low_id('rice') and household_id=pg_temp.low_id('home')),
 1::numeric,'stored threshold is one kg');
set local role authenticated;
set local request.jwt.claims='{"sub":"70000000-0000-4000-8000-000000000001"}';
select lives_ok($$select public.upsert_inventory_item(pg_temp.low_id('home'),
 '70000000-0000-4000-8000-000000000011',jsonb_build_object('id',pg_temp.low_id('rice'),'name','Rice','unit','kg','low_stock_threshold',null))$$,'explicit null clears threshold');
reset role;
select ok((select low_stock_threshold is null from public.inventory_items where id=pg_temp.low_id('rice') and household_id=pg_temp.low_id('home')),'threshold cleared');
set local role authenticated;
set local request.jwt.claims='{"sub":"70000000-0000-4000-8000-000000000001"}';
select lives_ok($$select public.upsert_inventory_item(pg_temp.low_id('home'),
 '70000000-0000-4000-8000-000000000012',jsonb_build_object('id',pg_temp.low_id('rice'),'name','Rice','unit','kg','low_stock_threshold','1.5'))$$,'threshold restored for stock checks');
select lives_ok($$select public.add_inventory_batch(pg_temp.low_id('home'),'70000000-0000-4000-8000-000000000013',
 jsonb_build_object('item_id',pg_temp.low_id('rice'),'quantity','1'))$$,'one kg batch added');
reset role;
select is((select payload->>'low_stock_threshold' from public.inventory_changes where household_id=pg_temp.low_id('home') and record_id=pg_temp.low_id('rice') order by id desc limit 1)::numeric,1.5::numeric,'threshold emitted to household sync feed');
set local role authenticated;
set local request.jwt.claims='{"sub":"70000000-0000-4000-8000-000000000001"}';
select lives_ok($$select public.consume_inventory(pg_temp.low_id('home'),'70000000-0000-4000-8000-000000000014',pg_temp.low_id('rice'),'0.75')$$,'consumption recorded');
select ok((select count(*)=2 and (select quantity_delta::numeric from public.inventory_item_movements(pg_temp.low_id('home'),pg_temp.low_id('rice')) limit 1) = -0.75 and (select kind from public.inventory_item_movements(pg_temp.low_id('home'),pg_temp.low_id('rice')) limit 1)='consume'
  from public.inventory_item_movements(pg_temp.low_id('home'),pg_temp.low_id('rice'))),'movement history newest first');
set local role authenticated;
set local request.jwt.claims='{"sub":"70000000-0000-4000-8000-000000000003"}';
select throws_ok($$select * from public.inventory_item_movements(pg_temp.low_id('home'),pg_temp.low_id('rice'))$$,'42501',null,'nonmember cannot read movement history');
reset role;
select finish();
rollback;
