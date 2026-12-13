begin;
set local search_path=public,extensions,pg_catalog;
select plan(13);
insert into auth.users(id,email) values
 ('96000000-0000-4000-8000-000000000001','events-a@test.talabat.local'),
 ('96000000-0000-4000-8000-000000000002','events-b@test.talabat.local');
create temp table event_scope(home uuid);
insert into event_scope default values;
grant select,update on event_scope to authenticated;
set local role authenticated;
set local request.jwt.claims='{"sub":"96000000-0000-4000-8000-000000000001"}';
update event_scope set home=public.create_household('Events home');
reset role;
insert into public.household_members(household_id,user_id,role) select home,'96000000-0000-4000-8000-000000000002','member' from event_scope;
set local role authenticated;
select public.apply_food_command(home,'96000000-0000-4000-8000-000000000010','entry.create',
 '{"id":"96000000-0000-4000-8000-000000000020","kind":"idea","name":"Example meal"}') from event_scope;
select public.apply_food_command(home,'96000000-0000-4000-8000-000000000010','entry.create',
 '{"id":"96000000-0000-4000-8000-000000000020","kind":"idea","name":"Example meal"}') from event_scope;
select public.apply_food_command(home,'96000000-0000-4000-8000-000000000011','preference.set',
 '{"id":"96000000-0000-4000-8000-000000000020","field":"favorite","value":true}') from event_scope;
select public.apply_food_command(home,'96000000-0000-4000-8000-000000000012','preference.set',
 '{"id":"96000000-0000-4000-8000-000000000020","field":"voted","value":true}') from event_scope;
select public.apply_food_command(home,'96000000-0000-4000-8000-000000000013','preference.set',
 '{"id":"96000000-0000-4000-8000-000000000020","field":"voted","value":true}') from event_scope;
select public.reconcile_purchase(home,'96000000-0000-4000-8000-000000000014','96000000-0000-4000-8000-000000000014',
 '{"amount":"10","label":"Example expense","currency":"AED","purchased_on":"2026-12-14"}') from event_scope;
select public.reconcile_purchase(home,'96000000-0000-4000-8000-000000000015','96000000-0000-4000-8000-000000000015',
 '{"amount":"10","label":"Example purchase","currency":"AED","purchased_on":"2026-12-14"}',
 '{"id":"96000000-0000-4000-8000-000000000035","items":[]}') from event_scope;
select public.apply_household_task(home,'96000000-0000-4000-8000-000000000016','96000000-0000-4000-8000-000000000036','create','Example task') from event_scope;
select public.edit_household_task(home,'96000000-0000-4000-8000-000000000017','96000000-0000-4000-8000-000000000036',1,
 '{"title":"Example task","assignees":["96000000-0000-4000-8000-000000000002"]}') from event_scope;
select public.edit_household_task(home,'96000000-0000-4000-8000-000000000018','96000000-0000-4000-8000-000000000036',2,
 '{"title":"Renamed task","assignees":["96000000-0000-4000-8000-000000000002"]}') from event_scope;
insert into public.shopping_sessions(household_id,id,started_by) select home,'96000000-0000-4000-8000-000000000037',auth.uid() from event_scope;
select public.reconcile_purchase(home,'96000000-0000-4000-8000-000000000019','96000000-0000-4000-8000-000000000037',
 '{"amount":"12","label":"Example checkout","currency":"AED","purchased_on":"2026-12-14"}',
 '{"id":"96000000-0000-4000-8000-000000000038","items":[]}',
 '96000000-0000-4000-8000-000000000037',true) from event_scope;
select public.finalize_shopping_session('96000000-0000-4000-8000-000000000037');
select is((select count(*) from public.notifications),0::bigint,'actor does not receive own events');
reset role;
select is((select count(*) from public.notifications where type='idea_added'),1::bigint,'idea replay emits only once');
select is((select count(*) from public.notifications where type='meal_voted'),1::bigint,'unchanged vote and favorite are quiet');
select is((select count(*) from public.notifications where type='expense_added'),1::bigint,'standalone expense only');
select is((select count(*) from public.notifications where type='receipt_added'),1::bigint,'linked receipt produces one finance notice');
select is((select count(*) from public.notifications where type='task_assigned'),1::bigint,'only a newly assigned recipient gets a notice');
select is((select count(*) from public.notifications where type='trip_completed'),1::bigint,'completed trip produces a notice');
select is((select count(*) from public.notifications where data<>'{}'::jsonb),0::bigint,'notification rows do not carry business details');
select ok(not has_function_privilege('authenticated','public.notify_confirmed_event(uuid,uuid,text,text,uuid[])','EXECUTE'),'producer is not callable directly by client');
insert into public.notification_preferences(household_id,user_id,muted_types)
 select home,'96000000-0000-4000-8000-000000000002',array['idea_added'] from event_scope;
set local role authenticated;
select public.apply_food_command(home,'96000000-0000-4000-8000-000000000040','entry.create',
 '{"id":"96000000-0000-4000-8000-000000000041","kind":"idea","name":"Muted idea"}') from event_scope;
reset role;
select is((select count(*) from public.notifications where type='idea_added'),1::bigint,'recipient mute suppresses new idea');
insert into public.food_entries(household_id,id,kind,name,created_by)
 select home,'96000000-0000-4000-8000-000000000042','idea','Restored idea',auth.uid() from event_scope;
insert into public.household_task_changes(household_id,task_id,actor_id,kind,payload)
 select home,'96000000-0000-4000-8000-000000000036',auth.uid(),'restore',
 '{"assignees":["96000000-0000-4000-8000-000000000002"]}' from event_scope;
insert into public.shopping_sessions(household_id,id,started_by,status,ended_at)
 select home,'96000000-0000-4000-8000-000000000043',auth.uid(),'completed',now() from event_scope;
select is((select count(*) from public.notifications where type='trip_completed'),1::bigint,'restored trip insert is quiet');
select is((select count(*) from public.notifications where type='task_assigned'),1::bigint,'restored task history is quiet');
select is((select count(*) from public.notifications where type in ('receipt_added','expense_added','trip_completed','meal_voted','idea_added','task_assigned')),6::bigint,'full event count excludes retries, checkout duplication and restores');
select * from finish();
rollback;
