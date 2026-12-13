begin;
set local search_path=public,extensions,pg_catalog;
select plan(9);
insert into auth.users(id,email) values
 ('72000000-0000-4000-8000-000000000001','confirm-price@test.talabat.local');
create temp table ap_fixture (home uuid);
grant select, insert on ap_fixture to authenticated;
create function pg_temp.buy(op uuid, receipt uuid, items jsonb) returns uuid language sql as $$
 select public.reconcile_purchase(home,op,receipt,
  '{"amount":"20","currency":"AED","label":"Groceries","purchased_on":"2026-12-01"}',
  jsonb_build_object('id',receipt,'store','Test Shop','items',items)) from ap_fixture
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"72000000-0000-4000-8000-000000000001"}';
insert into ap_fixture select public.create_household('Confirm price test');
insert into public.products(household_id,id,name,estimated_price,created_by)
 select home,'72000000-0000-4000-8000-000000000003','Test flour',99,auth.uid() from ap_fixture;
create function pg_temp.paid_items() returns jsonb language sql as $$
 select '[{"name":"Flour 500g","quantity":"2","line_total":"12.50","price_product":"72000000-0000-4000-8000-000000000003","price_package_size":"500","price_package_unit":"g"},{"name":"Unmatched flour","quantity":"1","line_total":"7.50"}]'::jsonb
$$;
select throws_ok($$select pg_temp.buy('72000000-0000-4000-8000-000000000004','72000000-0000-4000-8000-000000000005',jsonb_build_array((pg_temp.paid_items()->0)-'line_total'))$$,'22023',null,'no price without a paid line');
select throws_ok($$select pg_temp.buy('72000000-0000-4000-8000-000000000004','72000000-0000-4000-8000-000000000005',jsonb_build_array((pg_temp.paid_items()->0)-'quantity'))$$,'22023',null,'explicit quantity required for automatic capture');
select throws_ok($$select pg_temp.buy('72000000-0000-4000-8000-000000000004','72000000-0000-4000-8000-000000000005',jsonb_build_array(pg_temp.paid_items()->0||'{"price_product":"72000000-0000-4000-8000-000000000006"}'))$$,'22023',null,'cannot match an unavailable product');
select is((select count(*) from public.finance_changes),0::bigint,'rejected price does not partly confirm receipt or expense');
select lives_ok($$select pg_temp.buy('72000000-0000-4000-8000-000000000004','72000000-0000-4000-8000-000000000005',pg_temp.paid_items())$$, 'confirmed purchase automatically records qualified line');
select lives_ok($$select pg_temp.buy('72000000-0000-4000-8000-000000000004','72000000-0000-4000-8000-000000000005',pg_temp.paid_items())$$, 'identical retry is safe');
select results_eq($$select h.line_number,h.paid_minor,h.normalized_minor from ap_fixture f, lateral public.read_product_price_history(f.home,'72000000-0000-4000-8000-000000000003','AED','kg') h$$,$$values (1,1250::bigint,'1250'::text)$$,'one rate from the matched paid line only, not estimated price or full total');
select is((select payload->'items'->0->>'price_recorded' from public.finance_changes where entity='receipt'),'true','receipt sync shows confirmed price capture');
select is((select payload->>'amount_minor' from public.finance_changes where entity='expense'),'2000','confirmed expense amount unchanged');
reset role;
select * from finish();
rollback;
