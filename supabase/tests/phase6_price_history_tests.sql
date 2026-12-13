begin;
set local search_path = public, extensions, pg_catalog;
select plan(15);
insert into auth.users(id,email) values
 ('58000000-0000-4000-8000-000000000001','price-owner@test.talabat.local'),
 ('58000000-0000-4000-8000-000000000002','price-outsider@test.talabat.local');
create temp table price_fixture(key text primary key, id uuid);
grant select, insert on price_fixture to authenticated;
create function pg_temp.fixture(k text) returns uuid language sql as $$
 select id from pg_temp.price_fixture where key=k
$$;
create function pg_temp.record(op uuid, line int, size text, unit text default 'g', product uuid default null)
returns uuid language sql as $$
 select public.record_receipt_line_price(pg_temp.fixture('home'),op,pg_temp.fixture('receipt'),line,
   coalesce(product,pg_temp.fixture('product')),size,unit)
$$;
set local role authenticated;
set local request.jwt.claims = '{"sub":"58000000-0000-4000-8000-000000000002"}';
insert into price_fixture values ('other_home',public.create_household('Other price home'));
insert into public.products(household_id,id,name,created_by)
 values (pg_temp.fixture('other_home'),'58000000-0000-4000-8000-000000000003','Outside product',auth.uid());
set local request.jwt.claims = '{"sub":"58000000-0000-4000-8000-000000000001"}';
insert into price_fixture values
 ('home',public.create_household('Price home')),
 ('product','58000000-0000-4000-8000-000000000004'),
 ('receipt','58000000-0000-4000-8000-000000000005');
insert into public.products(household_id,id,name,brand,estimated_price,created_by)
 values (pg_temp.fixture('home'),pg_temp.fixture('product'),'Test flour','Sample',99,auth.uid());
select public.reconcile_purchase(pg_temp.fixture('home'),'58000000-0000-4000-8000-000000000006',
 '58000000-0000-4000-8000-000000000006',
 '{"amount":"18.75","currency":"AED","label":"Groceries","purchased_on":"2026-12-01"}',
 jsonb_build_object('id',pg_temp.fixture('receipt'),'store','Test shop','items',
 '[{"name":"Flour 500g","quantity":"2","line_total":"12.50"},{"name":"Flour 500g","line_total":"6.25"},{"name":"No line amount"}]'::jsonb));
select throws_ok($$select pg_temp.record('58000000-0000-4000-8000-000000000007',3,'500')$$,
 '22023',null,'no price from a receipt line without a confirmed amount');
select throws_ok($$select pg_temp.record('58000000-0000-4000-8000-000000000008',1,'500','g','58000000-0000-4000-8000-000000000003')$$,
 '22023',null,'a product from another household cannot be linked');
select throws_ok($$select pg_temp.record('58000000-0000-4000-8000-000000000009',1,'0.5','piece')$$,
 '22023',null,'fractional package counts are rejected');
select throws_ok($$select pg_temp.record('58000000-0000-4000-8000-000000000010',1,'0','g')$$,
 '22023',null,'empty packages would not produce a rate');
select lives_ok($$select pg_temp.record('58000000-0000-4000-8000-000000000011',1,'500')$$,'a confirmed paid line links explicitly');
select is(pg_temp.record('58000000-0000-4000-8000-000000000011',1,'500'),pg_temp.fixture('receipt'),'stable operation replay returns the original result');
select throws_ok($$select pg_temp.record('58000000-0000-4000-8000-000000000012',1,'750')$$,
 '23505',null,'a second link cannot silently change the package');
select lives_ok($$select pg_temp.record('58000000-0000-4000-8000-000000000013',2,'0.5','kg')$$,'equivalent kilogram package can be linked');
select results_eq($$select paid_minor, normalized_minor from public.read_product_price_history(pg_temp.fixture('home'),pg_temp.fixture('product'),'AED','kg')$$,
 $$values (625::bigint,'1250'::text),(1250::bigint,'1250'::text)$$,'grams and kilograms produce the same rate, keeping actual line totals');
select is((select count(*) from public.read_product_price_history(pg_temp.fixture('home'),pg_temp.fixture('product'),'USD','kg')),0::bigint,'currency stays separate');
select is((select count(*) from public.read_product_price_history(pg_temp.fixture('home'),pg_temp.fixture('product'),'AED','l')),0::bigint,'volume and mass stay separate');
select is((select line_number from public.read_product_price_history(pg_temp.fixture('home'),pg_temp.fixture('product'),'AED','kg',1,'2026-12-01',pg_temp.fixture('receipt'),2)),1,'pagination can resume within a receipt');
select public.correct_receipt_metadata(pg_temp.fixture('home'),'58000000-0000-4000-8000-000000000014',pg_temp.fixture('receipt'),0,'Updated test shop','2026-12-02','Match printed receipt');
select results_eq($$select store,purchased_on,paid_minor from public.read_product_price_history(pg_temp.fixture('home'),pg_temp.fixture('product'),'AED','kg',1)$$,
 $$values ('Updated test shop'::text,'2026-12-02'::date,625::bigint)$$,'audited receipt correction affects label/date but not paid price');
select throws_ok($$select count(*) from public.product_price_history$$,'42501',null,'only the guarded API can read the history table');
set local request.jwt.claims = '{"sub":"58000000-0000-4000-8000-000000000002"}';
select throws_ok($$select * from public.read_product_price_history(pg_temp.fixture('home'),pg_temp.fixture('product'),'AED','kg')$$,
 '42501',null,'another household cannot read the records');
reset role;
select finish();
rollback;
