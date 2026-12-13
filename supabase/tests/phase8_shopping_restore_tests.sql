begin;
set local search_path=public,extensions,pg_catalog;
select plan(17);
insert into auth.users(id,email) values
 ('86000000-0000-4000-8000-000000000001','shopping-backup-owner@test.talabat.local'),
 ('86000000-0000-4000-8000-000000000002','shopping-backup-other@test.talabat.local');
create temp table shopping_restore_fixture(home uuid,archive jsonb,preview text,alerts bigint);
insert into shopping_restore_fixture default values;
grant select,update on shopping_restore_fixture to authenticated;
create function pg_temp.preview() returns jsonb language sql as $$
 select public.restore_household_shopping_backup(home,archive) from shopping_restore_fixture
$$;
create function pg_temp.confirm_restore() returns jsonb language sql as $$
 select public.restore_household_shopping_backup(home,archive,preview) from shopping_restore_fixture
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"86000000-0000-4000-8000-000000000001"}';
update shopping_restore_fixture set home=public.create_household('Shopping recovery');
insert into public.products(household_id,id,name,created_by,barcode,image_url)
 select home,'86000000-0000-4000-8000-000000000003','Test rice',auth.uid(),'123','https://test.invalid/rice.png' from shopping_restore_fixture;
insert into public.shopping_lists(household_id,id,name,created_by)
 select home,'86000000-0000-4000-8000-000000000004','Test list',auth.uid() from shopping_restore_fixture;
reset role;
insert into public.household_members(household_id,user_id,role) select home,'86000000-0000-4000-8000-000000000002','member' from shopping_restore_fixture;
set local role authenticated;
set local request.jwt.claims='{"sub":"86000000-0000-4000-8000-000000000002"}';
insert into public.shopping_items(household_id,id,list_id,product_id,requested_by,name,quantity,status,purchased_by,purchased_at)
 select home,'86000000-0000-4000-8000-000000000005','86000000-0000-4000-8000-000000000004','86000000-0000-4000-8000-000000000003',auth.uid(),'Test item',1.20,'purchased',auth.uid(),now() from shopping_restore_fixture;
select throws_ok($$select public.export_household_shopping_backup(home) from shopping_restore_fixture$$,'42501','shopping backup owner required','member cannot export the backup');
select throws_ok($$insert into public.shopping_restore_inserts select txid_current(),home,'86000000-0000-4000-8000-000000000005' from shopping_restore_fixture$$,'42501',null,'client cannot suppress normal shopping triggers');
set local request.jwt.claims='{"sub":"86000000-0000-4000-8000-000000000001"}';
update shopping_restore_fixture set archive=public.export_household_shopping_backup(home);
select is((select archive->>'format' from shopping_restore_fixture),'talabat-household-shopping','signed file is separate from reference export');
select is(pg_temp.preview()->>'unchanged','3','three identical confirmed records');
select throws_ok($$select public.restore_household_shopping_backup(home,jsonb_set(archive,'{records,0,data,quantity}','"5.00"')) from shopping_restore_fixture$$,'22023','shopping backup integrity check failed','modified file denied');
select throws_ok($$select public.restore_household_shopping_backup(home,public.export_household_shopping_data(home)) from shopping_restore_fixture$$,'22023','invalid or wrong-household shopping backup','reference-only file stays export only');
savepoint deliberate;
delete from public.shopping_items where id='86000000-0000-4000-8000-000000000005';
select is(pg_temp.preview()->>'unavailable','1','ordinary deletion cannot be reversed from stale backup');
update shopping_restore_fixture set preview=pg_temp.preview()->>'preview';
select throws_ok($$select pg_temp.confirm_restore()$$,'22023','shopping restore has conflicts or missing references','tombstone blocks confirmation');
rollback to savepoint deliberate;
savepoint edit_then_loss;
update public.shopping_items set quantity=2.25 where id='86000000-0000-4000-8000-000000000005';
reset role;
alter table public.shopping_items disable trigger shopping_items_recovery_mark;
delete from public.shopping_items where id='86000000-0000-4000-8000-000000000005';
alter table public.shopping_items enable trigger shopping_items_recovery_mark;
set local role authenticated;
select is(pg_temp.preview()->>'unavailable','1','newer authoritative content blocks older restore even for a missing row');
rollback to savepoint edit_then_loss;
reset role;
update shopping_restore_fixture set alerts=(select count(*) from public.notifications);
alter table public.shopping_items disable trigger shopping_items_recovery_mark;
alter table public.shopping_lists disable trigger shopping_lists_recovery_mark;
alter table public.products disable trigger products_recovery_mark;
delete from public.shopping_items where id='86000000-0000-4000-8000-000000000005';
delete from public.shopping_lists where id='86000000-0000-4000-8000-000000000004';
delete from public.products where id='86000000-0000-4000-8000-000000000003';
alter table public.products enable trigger products_recovery_mark;
alter table public.shopping_lists enable trigger shopping_lists_recovery_mark;
alter table public.shopping_items enable trigger shopping_items_recovery_mark;
set local role authenticated;
update shopping_restore_fixture set preview=pg_temp.preview()->>'preview';
select is(pg_temp.preview()->>'missing','3','preview identifies exact missing relationships');
select is((select count(*) from public.shopping_items where id='86000000-0000-4000-8000-000000000005'),0::bigint,'preview writes nothing');
select is(pg_temp.confirm_restore()->>'restored','3','confirmed restore adds product/list first and item next');
select is(pg_temp.preview()->>'unchanged','3','restored portable rows match exactly');
select is((select purchased_by::text from public.shopping_items where id='86000000-0000-4000-8000-000000000005'),
 '86000000-0000-4000-8000-000000000002','preserves actual buyer without rewriting attribution');
select throws_ok($$select pg_temp.confirm_restore()$$,'40001','shopping restore preview changed','stale preview cannot run twice');
reset role;
select is((select count(*) from public.notifications),(select alerts from shopping_restore_fixture),'restore notifications are suppressed only for exact historical rows');
set local role authenticated;
insert into public.shopping_items(household_id,id,list_id,requested_by,name)
 select home,'86000000-0000-4000-8000-000000000006','86000000-0000-4000-8000-000000000004',auth.uid(),'New item' from shopping_restore_fixture;
reset role;
select is((select count(*) from public.notifications),(select alerts+1 from shopping_restore_fixture),'genuine new shopping item still notifies');
select * from finish();
rollback;
