begin;
set local search_path=public,extensions,pg_catalog;
select plan(11);
insert into auth.users(id,email) values
 ('97000000-0000-4000-8000-000000000001','shopping-events-a@test.talabat.local'),
 ('97000000-0000-4000-8000-000000000002','shopping-events-b@test.talabat.local');
create temp table scope(home uuid);
insert into scope default values;
grant select,update on scope to authenticated;
set local role authenticated;
set local request.jwt.claims='{"sub":"97000000-0000-4000-8000-000000000001"}';
update scope set home=public.create_household('Shopping events');
reset role;
insert into public.household_members(household_id,user_id,role) select home,'97000000-0000-4000-8000-000000000002','member' from scope;
insert into public.notification_preferences(household_id,user_id,group_shopping)
 select home,'97000000-0000-4000-8000-000000000002',true from scope;
set local role authenticated;
insert into public.shopping_lists(household_id,id,name,created_by)
 select home,'97000000-0000-4000-8000-000000000010','Test list',auth.uid() from scope;
insert into public.shopping_items(household_id,list_id,id,name,requested_by,priority)
 select home,'97000000-0000-4000-8000-000000000010','97000000-0000-4000-8000-000000000020','Test item',auth.uid(),'normal' from scope;
insert into public.shopping_items(household_id,list_id,id,name,requested_by,priority)
 select home,'97000000-0000-4000-8000-000000000010','97000000-0000-4000-8000-000000000021','Urgent item',auth.uid(),'urgent' from scope;
select public.apply_shopping_item_patch('97000000-0000-4000-8000-000000000020','test-edit','{"quantity":2}');
select public.apply_shopping_item_patch('97000000-0000-4000-8000-000000000020','test-edit','{"quantity":2}');
select public.apply_shopping_item_patch('97000000-0000-4000-8000-000000000020','test-same','{"quantity":2}');
select public.apply_shopping_item_patch('97000000-0000-4000-8000-000000000020','test-order','{"sort_order":13}');
select public.apply_shopping_item_patch('97000000-0000-4000-8000-000000000020','test-urgent','{"priority":"urgent"}');
select is((select count(*) from public.notifications),0::bigint,'no self notifications');
reset role;
select is((select count(*) from public.notifications where type='shopping_item_added'),1::bigint,'routine addition once');
select is((select count(*) from public.notifications where type='shopping_item_updated'),1::bigint,'only committed meaningful edit, not repeat or reorder');
select is((select count(*) from public.notifications where type='shopping_urgent'),2::bigint,'urgent add and promotion each produce one event');
select is((select count(*) from public.notification_queue where type in ('shopping_item_added','shopping_item_updated')),1::bigint,'routine add and edit grouped into one push');
select is((select count(*) from public.notification_queue where type='shopping_urgent' and next_attempt_at=now()),2::bigint,'urgent bypasses routine grouping');
select is((select count(*) from public.notifications where data<>'{}'::jsonb),0::bigint,'history carries no private item details');
update public.notification_preferences set muted_types=array['shopping_urgent','shopping_item_updated'] where user_id='97000000-0000-4000-8000-000000000002';
set local role authenticated;
select public.apply_shopping_item_patch('97000000-0000-4000-8000-000000000020','mute-edit','{"quantity":3}');
insert into public.shopping_items(household_id,list_id,id,name,requested_by,priority)
 select home,'97000000-0000-4000-8000-000000000010','97000000-0000-4000-8000-000000000022','Muted urgent',auth.uid(),'urgent' from scope;
reset role;
select is((select count(*) from public.notifications where type='shopping_item_updated'),1::bigint,'edit mute respected');
select is((select count(*) from public.notifications where type='shopping_urgent'),2::bigint,'urgent mute respected');
update public.notification_preferences set muted_types='{}' where user_id='97000000-0000-4000-8000-000000000002';
insert into public.shopping_restore_inserts(transaction_id,household_id,id)
 select txid_current(),home,'97000000-0000-4000-8000-000000000023' from scope;
insert into public.shopping_items(household_id,list_id,id,name,requested_by,priority)
 select home,'97000000-0000-4000-8000-000000000010','97000000-0000-4000-8000-000000000023','Restored urgent',auth.uid(),'urgent' from scope;
select is((select count(*) from public.notifications where type='shopping_urgent'),2::bigint,'restore never alerts');
select is((select count(*) from public.notifications where user_id='97000000-0000-4000-8000-000000000002'),4::bigint,'each actual event remains in the other member inbox');
select * from finish();
rollback;
