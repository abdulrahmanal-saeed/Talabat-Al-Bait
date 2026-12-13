begin;
set local search_path=public,extensions,pg_catalog;
select plan(10);
insert into auth.users(id,email) values
 ('98000000-0000-4000-8000-000000000001','calendar-a@test.talabat.local'),
 ('98000000-0000-4000-8000-000000000002','calendar-b@test.talabat.local');
create temp table calendar_home(home uuid);
set local request.jwt.claims='{"sub":"98000000-0000-4000-8000-000000000001"}';
insert into calendar_home select public.create_household('Calendar test');
update public.households set timezone='Asia/Dubai' where id=(select home from calendar_home);
insert into public.household_members(household_id,user_id,role) select home,'98000000-0000-4000-8000-000000000002','member' from calendar_home;
insert into public.food_entries(household_id,id,kind,name)
 select home,'98000000-0000-4000-8000-000000000010','idea','Example meal' from calendar_home;
insert into public.food_meals(household_id,id,entry_id,meal_day,slot,cooked_at)
 select home,('98000000-0000-4000-8000-0000000000'||n)::uuid,'98000000-0000-4000-8000-000000000010',d,s,c from calendar_home,
 (values ('20',date '2030-01-03','dinner',null::timestamptz),('21',date '2030-01-02','dinner',null::timestamptz),
 ('22',date '2030-01-03','lunch',timestamptz '2030-01-01 10:00Z')) v(n,d,s,c);
insert into public.household_tasks(household_id,id,title,assignees,due_on,due_time,completed_at)
 select home,('98000000-0000-4000-8000-0000000000'||n)::uuid,'Example task',a,d,t,c from calendar_home,
 (values ('30','{98000000-0000-4000-8000-000000000002}'::uuid[],date '2030-01-02',time '08:00',null::timestamptz),
 ('31','{}',date '2030-01-01',null,null),('32','{}',date '2030-01-02',null,timestamptz '2030-01-01 15:00Z'),
 ('33','{}',date '2029-12-31',null,null),('34','{}',date '2030-01-01',time '23:00',null)) v(n,a,d,t,c);
insert into public.household_task_changes(household_id,task_id,kind,payload,recorded_at)
 select household_id,id,'restore',to_jsonb(t),timestamptz '2030-01-01 20:01Z' from public.household_tasks t
 where id='98000000-0000-4000-8000-000000000034';
select is((select count(*) from public.calendar_reminder_candidates('2030-01-01 20:05Z') where kind='meal_upcoming'),2::bigint,
 'Dubai local tomorrow: uncooked meal only, both members');
select is((select count(*) from public.calendar_reminder_candidates('2030-01-01 20:05Z') where kind='task_due'),1::bigint,
 'approaching deadline for the assignee only');
select is((select recipient::text from public.calendar_reminder_candidates('2030-01-01 20:05Z') where kind='task_due'),
 '98000000-0000-4000-8000-000000000002','deadline goes to the actual assignee');
select is((select count(*) from public.calendar_reminder_candidates('2030-01-01 20:05Z') where kind='task_overdue'),2::bigint,
 'only newly overdue tasks, no late restore or older task backfill');
insert into public.notification_preferences(household_id,user_id,muted_types)
 select home,'98000000-0000-4000-8000-000000000002','{meal_upcoming}' from calendar_home;
select is((select count(*) from public.calendar_reminder_candidates('2030-01-01 20:05Z') where kind='meal_upcoming'),1::bigint,
 'calendar category mute is honored');
select ok(not has_function_privilege('authenticated','public.process_calendar_reminders(int)','EXECUTE'), 'only the worker can scan');
select ok(not has_function_privilege('service_role','public.calendar_reminder_candidates(timestamptz)','EXECUTE'), 'worker cannot supply a fake timestamp');
update public.food_meals set meal_day=(now() at time zone 'Asia/Dubai')::date+1 where id='98000000-0000-4000-8000-000000000020';
set local role service_role;
select is(public.process_calendar_reminders(1),1,'worker enqueues within limit');
select is(public.process_calendar_reminders(1),0,'same event is not re-enqueued on retry');
reset role;
select is((select count(*) from public.notifications where data='{}' and type='meal_upcoming'),1::bigint,'only the generic inbox event is saved');
select * from finish();
rollback;
