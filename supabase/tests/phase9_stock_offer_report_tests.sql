begin;
set local search_path=public,extensions,pg_catalog;
select plan(12);
insert into auth.users(id,email) values
 ('99000000-0000-4000-8000-000000000001','summary-a@test.talabat.local'),
 ('99000000-0000-4000-8000-000000000002','summary-b@test.talabat.local');
create temp table summary_home(home uuid);
set local request.jwt.claims='{"sub":"99000000-0000-4000-8000-000000000001"}';
insert into summary_home select public.create_household('Summary test');
update public.households set timezone='Asia/Dubai',created_at='2030-01-05 13:00Z' where id=(select home from summary_home);
insert into public.household_members(household_id,user_id,role) select home,'99000000-0000-4000-8000-000000000002','member' from summary_home;
insert into public.inventory_items(household_id,id,name,low_stock_threshold)
 select home,'99000000-0000-4000-8000-000000000010'::uuid,'Test pantry item',2 from summary_home
 union all select home,'99000000-0000-4000-8000-000000000011'::uuid,'No threshold',null from summary_home;
insert into public.inventory_batches(household_id,id,item_id,quantity,expires_on,depleted_at)
 select home,('99000000-0000-4000-8000-0000000000'||n)::uuid,'99000000-0000-4000-8000-000000000010',q,d,depleted
 from summary_home,(values ('20',20,date '2030-01-31',null::timestamptz),('21',1,date '2030-02-01',null),
 ('22',0,date '2030-02-01',timestamptz '2030-02-01 04:05Z')) as t(n,q,d,depleted);
insert into public.household_offers(household_id,id,product_name,store,currency,offer_minor,expires_on)
 select home,('99000000-0000-4000-8000-0000000000'||n)::uuid,'Example offer','Example shop','AED',100,d
 from summary_home,(values ('30',date '2030-02-01'),('31',date '2030-01-31')) t(n,d);
select is((select count(*) from public.household_summary_reminder_candidates('2030-02-01 04:59Z')),0::bigint,
 'not before 9 a.m. in the household calendar');
select is((select count(*) from public.household_summary_reminder_candidates('2030-02-01 05:00Z') where kind='stock_low'),2::bigint,
 'configured threshold uses usable stock, ignoring expired and depleted batches');
select is((select count(*) from public.household_summary_reminder_candidates('2030-02-01 05:00Z') where kind='stock_expiring'),2::bigint,
 'one summary per member, only currently held stock expiring on the local date');
select is((select count(*) from public.household_summary_reminder_candidates('2030-02-01 05:00Z') where kind='offer_expiring'),2::bigint,
 'only saved offers expiring on the local date');
select ok((select event_key from public.household_summary_reminder_candidates('2030-02-01 05:00Z') where kind='month_report' limit 1) like '%:2030-01-01',
 'monthly notice identifies the prior closed calendar month');
select is((select count(*) from public.household_summary_reminder_candidates('2030-02-08 05:00Z') where kind='month_report'),0::bigint,
 'monthly notices do not catch up older periods');
insert into public.notification_preferences(household_id,user_id,muted_types)
 select home,'99000000-0000-4000-8000-000000000002','{offer_expiring}' from summary_home;
select is((select count(*) from public.household_summary_reminder_candidates('2030-02-01 05:00Z') where kind='offer_expiring'),1::bigint,
 'recipient category mute is honored');
update public.inventory_batches set quantity=4 where id='99000000-0000-4000-8000-000000000021';
select is((select count(*) from public.household_summary_reminder_candidates('2030-02-01 05:00Z') where kind='stock_low'),0::bigint,
 'replenished stock and items without a threshold do not alert');
select ok(not has_function_privilege('authenticated','public.process_household_summary_reminders(int)','EXECUTE'),'clients cannot run summary scans');
select ok(not has_function_privilege('service_role','public.household_summary_reminder_candidates(timestamptz)','EXECUTE'),'worker cannot supply a historical time');
select is((select count(distinct event_key) from public.household_summary_reminder_candidates('2030-02-01 08:00Z') where kind='month_report'),1::bigint,
 'recipient dedupe uses a single stable monthly key');
select is((select count(*) from public.household_summary_reminder_candidates('2030-02-02 08:00Z') where kind in ('stock_expiring','offer_expiring')),0::bigint,
 'yesterday’s expiry reminders never replay');
select * from finish();
rollback;
