begin;
set local search_path=public,extensions,pg_catalog;
select plan(22);
insert into auth.users(id,email) values
 ('81000000-0000-4000-8000-000000000001','inventory-backup-owner@test.talabat.local'),
 ('81000000-0000-4000-8000-000000000002','inventory-backup-other@test.talabat.local');
create temp table stock_backup_fixture(home uuid, other uuid, item uuid, batch uuid, receipt uuid, backup jsonb, preview text);
insert into stock_backup_fixture(receipt) values('81000000-0000-4000-8000-000000000020');
grant select,update on stock_backup_fixture to authenticated;
create function pg_temp.preview() returns jsonb language sql as $$
 select public.restore_household_inventory_backup(home,backup) from stock_backup_fixture
$$;
create function pg_temp.confirm() returns jsonb language sql as $$
 select public.restore_household_inventory_backup(home,backup,preview) from stock_backup_fixture
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"81000000-0000-4000-8000-000000000002"}';
update stock_backup_fixture set other=public.create_household('Other home');
set local request.jwt.claims='{"sub":"81000000-0000-4000-8000-000000000001"}';
update stock_backup_fixture set home=public.create_household('Stock backup');
update stock_backup_fixture set item=public.upsert_inventory_item(home,'81000000-0000-4000-8000-000000000010',
 '{"name":"Test rice","unit":"kg","low_stock_threshold":"1.230","storage_place":"pantry"}');
select public.reconcile_purchase(home,'81000000-0000-4000-8000-000000000011', '81000000-0000-4000-8000-000000000011',
 '{"amount":"35","currency":"AED","label":"Test purchase","purchased_on":"2026-12-01"}',
 jsonb_build_object('id',receipt,'items','[{"name":"Test rice","quantity":"2","line_total":"35"}]'::jsonb)) from stock_backup_fixture;
update stock_backup_fixture set batch=public.import_receipt_line_stock(home,'81000000-0000-4000-8000-000000000012',receipt,1,item,'kg','2.530');
select public.consume_inventory(home,'81000000-0000-4000-8000-000000000013',item,'1.300',batch) from stock_backup_fixture;
update stock_backup_fixture set backup=public.export_household_inventory_backup(home);
select is((select backup->>'format' from stock_backup_fixture),'talabat-household-inventory','exports signed stock file');
select is((select backup#>'{batches,0,batch,quantity}' from stock_backup_fixture),'"1.230"'::jsonb,'preserves exact decimal as JSON string');
select is((select backup#>'{items,0,low_stock_threshold}' from stock_backup_fixture),'"1.230"'::jsonb,'threshold uses lossless transport too');
select is(pg_temp.preview()->>'unchanged','2','unchanged item and full batch count as identical');
select throws_ok($$select public.restore_household_inventory_backup(home,jsonb_set(backup,'{batches,0,batch,quantity}','"9.90"')) from stock_backup_fixture$$,'22023','inventory backup integrity check failed','rejects a changed archive');
set local request.jwt.claims='{"sub":"81000000-0000-4000-8000-000000000002"}';
select throws_ok($$select public.restore_household_inventory_backup(other,backup) from stock_backup_fixture$$,'22023','invalid or wrong-household inventory backup','denies wrong household');
select throws_ok($$select public.export_household_inventory_backup(home) from stock_backup_fixture$$,'42501','inventory backup owner required','unrelated user cannot export');
reset role;
set local request.jwt.claims='{"sub":"81000000-0000-4000-8000-000000000001"}';
-- Remove a batch's projections but retain the original stock command guards.
delete from public.inventory_batches b using stock_backup_fixture f where b.id=f.batch and b.household_id=f.home;
savepoint missing_source;
delete from public.receipt_items r using stock_backup_fixture f where r.receipt_id=f.receipt and r.household_id=f.home;
set local role authenticated;
select is(pg_temp.preview()->>'unavailable','1','missing receipt line prevents recovery');
rollback to savepoint missing_source;
savepoint occupied_source;
insert into public.inventory_batches(id,household_id,item_id,quantity)
 select '81000000-0000-4000-8000-000000000021',home,item,1 from stock_backup_fixture;
insert into public.inventory_receipt_imports(household_id,receipt_id,line_number,batch_id)
 select home,receipt,1,'81000000-0000-4000-8000-000000000021' from stock_backup_fixture;
set local role authenticated;
select is(pg_temp.preview()->>'conflicts','1','receipt already linked to a different batch prevents duplicate stock');
rollback to savepoint occupied_source;
savepoint changed_stamp;
set local role authenticated;
select public.upsert_inventory_item(home,'81000000-0000-4000-8000-000000000014','{"name":"Later item"}') from stock_backup_fixture;
select is(pg_temp.preview()->>'unavailable','1','newer stock command blocks older archive');
rollback to savepoint changed_stamp;
savepoint missing_guard;
delete from public.inventory_operations op using stock_backup_fixture f where op.household_id=f.home and op.operation_id='81000000-0000-4000-8000-000000000013';
set local role authenticated;
select is(pg_temp.preview()->>'unavailable','1','lost replay protection blocks recovery');
rollback to savepoint missing_guard;
savepoint conflicting_item;
update public.inventory_items i set name='Changed rice' from stock_backup_fixture f where i.household_id=f.home and i.id=f.item;
set local role authenticated;
select is(pg_temp.preview()->>'conflicts','1','different live item cannot be overwritten to recover a batch');
rollback to savepoint conflicting_item;
savepoint missing_item;
delete from public.inventory_items i using stock_backup_fixture f where i.id=f.item and i.household_id=f.home;
set local role authenticated;
update stock_backup_fixture set preview=pg_temp.preview()->>'preview';
select is(pg_temp.confirm()->>'restored','2','restores a missing item before its stock and movements');
select is(pg_temp.preview()->>'unchanged','2','restored item includes exact signed name, unit and metadata');
rollback to savepoint missing_item;
set local role authenticated;
update stock_backup_fixture set preview=pg_temp.preview()->>'preview';
select is(pg_temp.preview()->>'missing','1','detects missing batch without restoring');
reset role;
select is((select count(*) from public.inventory_batches b join stock_backup_fixture f on b.id=f.batch and b.household_id=f.home),0::bigint,'preview writes nothing');
set local role authenticated;
select is(pg_temp.confirm()->>'restored','1','confirm restores only the missing batch');
select is(pg_temp.preview()->>'unchanged','2','repeat preview sees exact stock, history and receipt source');
select throws_ok($$select pg_temp.confirm()$$,'40001','inventory restore preview changed','stale confirmation cannot repeat');
select throws_ok($$select public.import_receipt_line_stock(home,'81000000-0000-4000-8000-000000000015',receipt,1,item,'kg','2.530') from stock_backup_fixture$$,'23505','receipt_inventory_already_imported','restored receipt cannot be imported into stock twice');
reset role;
select is((select sum(t.quantity_delta)::text from public.inventory_transactions t join stock_backup_fixture f on t.household_id=f.home and t.batch_id=f.batch),'1.230','restored movement ledger matches the quantity exactly');
select is((select amount::text from public.expenses e join stock_backup_fixture f on e.household_id=f.home and e.receipt_id=f.receipt),'35.00','original finance ledger is unchanged');
select * from finish();
rollback;
