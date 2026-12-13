begin;
set local search_path=public,extensions,pg_catalog;
select plan(22);
insert into auth.users(id,email) values
 ('84000000-0000-4000-8000-000000000001','receipt-backup-owner@test.talabat.local'),
 ('84000000-0000-4000-8000-000000000002','receipt-backup-other@test.talabat.local');
create temp table receipt_backup_fixture(home uuid,other uuid,expense_id uuid,item_id uuid,receipt_id uuid,product_id uuid,backup jsonb,preview text);
insert into receipt_backup_fixture(receipt_id,product_id) values('84000000-0000-4000-8000-000000000021','84000000-0000-4000-8000-000000000022');
grant select,update on receipt_backup_fixture to authenticated;
create function pg_temp.preview() returns jsonb language sql as $$
 select public.restore_household_receipt_purchase_backup(home,backup) from receipt_backup_fixture
$$;
create function pg_temp.confirm() returns jsonb language sql as $$
 select public.restore_household_receipt_purchase_backup(home,backup,preview) from receipt_backup_fixture
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"84000000-0000-4000-8000-000000000002"}';
update receipt_backup_fixture set other=public.create_household('Other home');
set local request.jwt.claims='{"sub":"84000000-0000-4000-8000-000000000001"}';
update receipt_backup_fixture set home=public.create_household('Receipt backup');
insert into public.products(id,household_id,name,created_by) select product_id,home,'Flour',auth.uid() from receipt_backup_fixture;
update receipt_backup_fixture set expense_id=public.reconcile_purchase(home,'84000000-0000-4000-8000-000000000010',
 '84000000-0000-4000-8000-000000000010','{"amount":"23.50","label":"Flour","currency":"AED","purchased_on":"2026-12-01"}',
 jsonb_build_object('id',receipt_id,'store','Original market','items',jsonb_build_array(jsonb_build_object('name','Flour',
 'quantity','2.000','line_total','23.50','price_product',product_id,'price_package_size','450','price_package_unit','g'))));
select public.correct_receipt_metadata(home,'84000000-0000-4000-8000-000000000011',receipt_id,0,'Corrected market','2026-12-02','Test correction') from receipt_backup_fixture;
select public.record_expense_adjustment(home,'84000000-0000-4000-8000-000000000012',expense_id,'partial_refund','3.15','Test refund') from receipt_backup_fixture;
select ok((select not ((public.export_household_receipt_purchase_backup(home)#>'{purchases,0}') ? 'discounts') from receipt_backup_fixture),'no history preserves the old signed row shape');
select public.record_receipt_discount(home,receipt_id,0,'2.75') from receipt_backup_fixture;
update receipt_backup_fixture set backup=public.export_household_receipt_purchase_backup(home);
select is((select backup#>>'{purchases,0,discounts,0,amount}' from receipt_backup_fixture),'2.75','backup preserves exact recorded discount');
select is((select jsonb_array_length(backup->'purchases') from receipt_backup_fixture),1,'exports one receipt-backed purchase bundle');
select is((select backup#>'{purchases,0,receipt,total}' from receipt_backup_fixture),'"23.50"'::jsonb,'receipt total keeps exact scale');
select is((select backup#>'{purchases,0,lines,0,quantity}' from receipt_backup_fixture),'"2.000"'::jsonb,'receipt quantity keeps exact scale');
select is(pg_temp.preview()->>'unchanged','1','complete matching bundle skipped');
select throws_ok($$select public.restore_household_receipt_purchase_backup(home,jsonb_set(backup,'{purchases,0,receipt,total}','"0.05"')) from receipt_backup_fixture$$,'22023','receipt purchase backup integrity check failed','altered archive rejected');
set local request.jwt.claims='{"sub":"84000000-0000-4000-8000-000000000002"}';
select throws_ok($$select public.restore_household_receipt_purchase_backup(other,backup) from receipt_backup_fixture$$,'22023','invalid or wrong-household receipt purchase backup','other household denied');
select throws_ok($$select public.export_household_receipt_purchase_backup(home) from receipt_backup_fixture$$,'42501','receipt purchase backup owner required','unrelated owner cannot export');
reset role;
set local request.jwt.claims='{"sub":"84000000-0000-4000-8000-000000000001"}';
savepoint newer_discount;
set local role authenticated;
select public.record_receipt_discount(home,receipt_id,1,null) from receipt_backup_fixture;
reset role;
delete from public.expenses e using receipt_backup_fixture f where e.id=f.expense_id;
delete from public.receipts r using receipt_backup_fixture f where r.id=f.receipt_id;
set local role authenticated;
select is(pg_temp.preview()->>'unavailable','1','newer cleared discount blocks restoring an older amount even after receipt loss');
rollback to savepoint newer_discount;
savepoint newer_finance;
set local role authenticated;
select public.record_expense_adjustment(home,'84000000-0000-4000-8000-000000000013',expense_id,'correction','1.00','New adjustment') from receipt_backup_fixture;
reset role;
delete from public.expenses e using receipt_backup_fixture f where e.id=f.expense_id;
delete from public.receipts r using receipt_backup_fixture f where r.id=f.receipt_id;
set local role authenticated;
select is(pg_temp.preview()->>'unavailable','1','newer finance state blocks old restore');
rollback to savepoint newer_finance;
savepoint used_in_stock;
set local role authenticated;
update receipt_backup_fixture set item_id=public.upsert_inventory_item(home,'84000000-0000-4000-8000-000000000014','{"name":"Flour","unit":"kg"}');
select public.import_receipt_line_stock(home,'84000000-0000-4000-8000-000000000015',receipt_id,1,item_id,'kg','0.900') from receipt_backup_fixture;
reset role;
delete from public.expenses e using receipt_backup_fixture f where e.id=f.expense_id;
delete from public.receipts r using receipt_backup_fixture f where r.id=f.receipt_id;
set local role authenticated;
select is(pg_temp.preview()->>'unavailable','1','known historical stock import blocks duplicate stock');
rollback to savepoint used_in_stock;
delete from public.expenses e using receipt_backup_fixture f where e.id=f.expense_id;
set local role authenticated;
select is(pg_temp.preview()->>'conflicts','1','partial receipt graph is not overwritten or guessed');
reset role;
delete from public.receipts r using receipt_backup_fixture f where r.id=f.receipt_id;
set local role authenticated;
update receipt_backup_fixture set preview=pg_temp.preview()->>'preview';
select is(pg_temp.preview()->>'missing','1','complete missing purchase identified');
reset role;
select is((select count(*) from public.expenses e join receipt_backup_fixture f on f.expense_id=e.id),0::bigint,'preview never writes an expense');
set local role authenticated;
select is(pg_temp.confirm()->>'restored','1','restores missing receipt graph atomically');
select is(pg_temp.preview()->>'unchanged','1','entire graph matches original archive');
select is((select public.read_receipt_discount(home,receipt_id)->>'amount_minor' from receipt_backup_fixture),'275','restored standalone receipt retains recorded discount');
select throws_ok($$select pg_temp.confirm()$$,'40001','receipt purchase restore preview changed','stale preview blocked');
select is((select payload#>>'{items,0,price_recorded}' from public.finance_changes where entity='receipt' and origin='restore'),'true','restored receipt sync preserves paid price link');
select is((select payload->>'store' from public.finance_changes where entity='receipt' and origin='restore'),'Corrected market','restored receipt sync preserves latest verified correction');
reset role;
select is((select (e.amount+a.delta)::text from public.expenses e join public.expense_adjustments a on a.expense_id=e.id
 join receipt_backup_fixture f on f.expense_id=e.id),'20.35','net expense including refund is exact');
select * from finish();
rollback;
