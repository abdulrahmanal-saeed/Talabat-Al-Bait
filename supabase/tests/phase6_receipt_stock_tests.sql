begin;
set local search_path=public,extensions,pg_catalog;
select plan(11);
insert into auth.users(id,email) values
 ('60000000-0000-4000-8000-000000000001','stock-receipt-owner@test.talabat.local'),
 ('60000000-0000-4000-8000-000000000002','stock-receipt-member@test.talabat.local'),
 ('60000000-0000-4000-8000-000000000003','stock-receipt-outsider@test.talabat.local');
create temp table stock_fixture(key text primary key,id uuid);
grant select,insert on stock_fixture to authenticated;
create function pg_temp.stock_id(k text) returns uuid language sql as $$
 select id from pg_temp.stock_fixture where key=k
$$;
create function pg_temp.import_line(op uuid, line int default 1, unit text default 'kg', qty text default '1.25')
returns uuid language sql as $$
 select public.import_receipt_line_stock(pg_temp.stock_id('home'),op,pg_temp.stock_id('receipt'),line,
   pg_temp.stock_id('rice'),unit,qty,'2027-01-01')
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"60000000-0000-4000-8000-000000000001"}';
insert into stock_fixture values ('home',public.create_household('Receipt stock test')),
 ('receipt','60000000-0000-4000-8000-000000000005');
insert into stock_fixture values ('rice',public.upsert_inventory_item(pg_temp.stock_id('home'),
 '60000000-0000-4000-8000-000000000007','{"name":"Rice","unit":"kg"}'));
select public.reconcile_purchase(pg_temp.stock_id('home'),'60000000-0000-4000-8000-000000000008',
 '60000000-0000-4000-8000-000000000008',
 '{"amount":"35","currency":"AED","label":"Groceries","purchased_on":"2026-12-01"}',
 jsonb_build_object('id',pg_temp.stock_id('receipt'),'items',
 '[{"name":"Rice","quantity":"2","line_total":"10"},{"name":"Rice refill","line_total":"20"}]'::jsonb));
select throws_ok($$select pg_temp.import_line('60000000-0000-4000-8000-000000000010',3)$$,'22023',null,'missing receipt line denied');
select throws_ok($$select pg_temp.import_line('60000000-0000-4000-8000-000000000011',1,'l')$$,'22023',null,'wrong unit denied');
select throws_ok($$select pg_temp.import_line('60000000-0000-4000-8000-000000000012',1,'kg','1.2345')$$,'22023',null,'inexact quantity denied');
select lives_ok($$insert into stock_fixture values('batch',pg_temp.import_line('60000000-0000-4000-8000-000000000013'))$$,'confirmed line explicitly adds stock');
select is(pg_temp.import_line('60000000-0000-4000-8000-000000000013'),pg_temp.stock_id('batch'),'identical retry returns the same batch');
select throws_ok($$select pg_temp.import_line('60000000-0000-4000-8000-000000000013',1,'kg','2')$$,'22023',null,'retry cannot change quantity');
select ok((select total_quantity=1.25 from public.inventory_stock(pg_temp.stock_id('home')) where item_id=pg_temp.stock_id('rice')),'explicit kg quantity, not receipt quantity, is in stock');
reset role;
insert into public.household_members(household_id,user_id,role) values
 (pg_temp.stock_id('home'),'60000000-0000-4000-8000-000000000002','member');
select ok((select count(*)=1 and sum(quantity_delta)=1.25 from public.inventory_transactions where batch_id=pg_temp.stock_id('batch')),'one movement for the import');
select ok((select count(*)=1 and sum(amount)=35 from public.expenses where receipt_id=pg_temp.stock_id('receipt')),'only the original expense exists, unchanged');
set local role authenticated;
set local request.jwt.claims='{"sub":"60000000-0000-4000-8000-000000000002"}';
select throws_ok($$select pg_temp.import_line('60000000-0000-4000-8000-000000000014')$$,'23505','receipt_inventory_already_imported','second household member cannot repeat an imported line');
set local request.jwt.claims='{"sub":"60000000-0000-4000-8000-000000000003"}';
select throws_ok($$select pg_temp.import_line('60000000-0000-4000-8000-000000000015',2)$$,'42501',null,'nonmember cannot import a receipt line');
reset role;
select finish();
rollback;
