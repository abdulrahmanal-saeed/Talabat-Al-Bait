begin;
set local search_path=public,extensions,pg_catalog;
select plan(6);
insert into auth.users(id,email) values
 ('95000000-0000-4000-8000-000000000001','group-a@test.talabat.local'),
 ('95000000-0000-4000-8000-000000000002','group-b@test.talabat.local');
create temp table group_scope(home uuid);
insert into group_scope default values;
grant select,update on group_scope to authenticated;
set local role authenticated;
set local request.jwt.claims='{"sub":"95000000-0000-4000-8000-000000000001"}';
update group_scope set home=public.create_household('Grouping home');
select public.save_notification_delivery_preferences(home,auth.uid(),null,'{}',null,null,true) from group_scope;
select is((select group_shopping from public.notification_preferences),true,'recipient can opt in');
reset role;
insert into public.household_members(household_id,user_id,role) select home,'95000000-0000-4000-8000-000000000002','member' from group_scope;
-- Both events are created under the same statement timestamp.
select public.enqueue_notification(home,'95000000-0000-4000-8000-000000000001','shopping_item_added','T','B','{}','group-a:'||key)
from group_scope cross join (values('one'),('two')) x(key);
select is((select count(*) from public.notifications where user_id='95000000-0000-4000-8000-000000000001'),2::bigint,'preserves each inbox event');
select is((select count(*) from public.notification_queue where user_id='95000000-0000-4000-8000-000000000001'),1::bigint,'same bucket groups routine pushes');
select ok((select next_attempt_at>created_at from public.notification_queue where user_id='95000000-0000-4000-8000-000000000001'),'groups wait until the bucket closes');
select public.enqueue_notification(home,'95000000-0000-4000-8000-000000000002','shopping_item_added','T','B','{}','group-b:'||key)
from group_scope cross join (values('one'),('two')) x(key);
select is((select count(*) from public.notification_queue where user_id='95000000-0000-4000-8000-000000000002'),2::bigint,'immediate remains default for other recipients');
select public.enqueue_notification(home,'95000000-0000-4000-8000-000000000001','shopping_urgent','T','B','{}','group-urgent') from group_scope;
select is((select count(*) from public.notification_queue where user_id='95000000-0000-4000-8000-000000000001'),2::bigint,'other event types do not get grouped');
select * from finish();
rollback;
