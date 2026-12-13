begin;
set local search_path=public,extensions,pg_catalog;
select plan(11);
insert into auth.users(id,email) values
 ('85000000-0000-4000-8000-000000000001','shopping-export-owner@test.talabat.local'),
 ('85000000-0000-4000-8000-000000000002','shopping-export-other@test.talabat.local');
create temp table shopping_export_fixture(home uuid,other uuid,archive jsonb);
insert into shopping_export_fixture default values;
grant select,update on shopping_export_fixture to authenticated;
set local role authenticated;
set local request.jwt.claims='{"sub":"85000000-0000-4000-8000-000000000002"}';
update shopping_export_fixture set other=public.create_household('Other household');
insert into public.products(household_id,name,created_by) select other,'Other household item',auth.uid() from shopping_export_fixture;
set local request.jwt.claims='{"sub":"85000000-0000-4000-8000-000000000001"}';
update shopping_export_fixture set home=public.create_household('Shopping export home');
insert into public.products(household_id,name,created_by,estimated_price,barcode,image_url)
 select home,'Test rice',auth.uid(),12.30,'12345','https://test.invalid/image.png' from shopping_export_fixture;
insert into public.shopping_lists(id,household_id,name,created_by)
 select '85000000-0000-4000-8000-000000000010',home,'Test list',auth.uid() from shopping_export_fixture;
insert into public.shopping_items(household_id,list_id,name,quantity,requested_by)
 select home,'85000000-0000-4000-8000-000000000010','Test item',1.20,auth.uid() from shopping_export_fixture;
insert into public.recurring_rules(household_id,name,quantity,frequency,created_by)
 select home,'Test repeat',2.50,'weekly',auth.uid() from shopping_export_fixture;
insert into public.shopping_sessions(household_id,list_id,started_by)
 select home,'85000000-0000-4000-8000-000000000010',auth.uid() from shopping_export_fixture;
update shopping_export_fixture set archive=public.export_household_shopping_data(home);
select is((select archive->>'format' from shopping_export_fixture),'talabat-household-shopping-export','has distinct export-only file type');
select is((select archive->>'restorable' from shopping_export_fixture),'false','clearly identifies non-restorable shopping file');
select is((select jsonb_array_length(archive->'catalog') from shopping_export_fixture),1,'only active household product is included');
select is((select archive#>'{catalog,0,estimated_price}' from shopping_export_fixture),'"12.30"'::jsonb,'numeric amounts preserve scale');
select ok((select not ((archive#>'{catalog,0}') ?| array['barcode','image_url']) from shopping_export_fixture),'private media URLs and deferred barcode excluded');
select is((select archive#>>'{lists,0,name}' from shopping_export_fixture),'Test list','confirmed shopping list included');
select is((select archive#>>'{items,0,quantity}' from shopping_export_fixture),'1.20','confirmed item quantity included exactly');
select is((select archive#>>'{recurring_rules,0,frequency}' from shopping_export_fixture),'weekly','recorded recurring schedule included');
select is((select archive#>>'{sessions,0,receipt_linked}' from shopping_export_fixture),'false','trip omits receipt identifier, retaining link flag');
select throws_ok($$select public.export_household_shopping_data(other) from shopping_export_fixture$$,'42501','shopping export owner required','cannot export another household');
select throws_ok($$select public.restore_household_task_backup(home,archive) from shopping_export_fixture$$,'22023','invalid or wrong-household task backup','shopping file cannot be treated as a task backup');
reset role;
select * from finish();
rollback;
