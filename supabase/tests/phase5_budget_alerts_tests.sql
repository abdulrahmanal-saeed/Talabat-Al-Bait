begin;
set local search_path = public, extensions, pg_catalog;
select plan(13);

insert into auth.users(id,email) values
  ('56000000-0000-4000-8000-000000000001','budget-owner@test.talabat.local'),
  ('56000000-0000-4000-8000-000000000002','budget-member@test.talabat.local'),
  ('56000000-0000-4000-8000-000000000003','budget-outsider@test.talabat.local');
create temporary table budget_test(key text primary key, id uuid);
grant select, insert on budget_test to authenticated;
set local role authenticated;
set local request.jwt.claims = '{"sub":"56000000-0000-4000-8000-000000000001"}';
insert into budget_test values ('home', public.create_household('Budget test'));
insert into budget_test values ('limit', public.set_finance_budget((select id from budget_test where key='home'),
 '56000000-0000-4000-8000-000000000004',date_trunc('month',now() at time zone 'Asia/Dubai')::date,'AED','100'));
reset role;
insert into public.household_members(household_id,user_id,role)
select id,'56000000-0000-4000-8000-000000000002','member' from budget_test where key='home';
insert into public.notification_preferences(household_id,user_id,muted_types,quiet_start,quiet_end)
select id,'56000000-0000-4000-8000-000000000002',array['budget_threshold'],'22:00','07:00' from budget_test where key='home';
create function pg_temp.add_spend(p_key uuid, p_amount text, p_currency text default 'AED', p_backdate boolean default false)
returns uuid language sql as $$
  select public.reconcile_purchase((select id from pg_temp.budget_test where key='home'),p_key,p_key,
    jsonb_build_object('amount',p_amount,'currency',p_currency,'category','groceries','label','Test spend',
      'purchased_on',(now() at time zone 'Asia/Dubai')::date-case when p_backdate then 45 else 0 end));
$$;
select ok(not has_function_privilege('authenticated','public.queue_finance_budget_alerts()','EXECUTE'),
  'clients cannot call the alert trigger function');
set local role authenticated;
insert into budget_test values ('expense',pg_temp.add_spend('56000000-0000-4000-8000-000000000005','79.99'));
reset role;
select is((select count(*)::int from public.notification_queue where type='budget_threshold'),0,'79.99% is below threshold');
set local role authenticated;
select pg_temp.add_spend('56000000-0000-4000-8000-000000000006','500','AED',true);
select pg_temp.add_spend('56000000-0000-4000-8000-000000000007','500','USD');
reset role;
select is((select count(*)::int from public.notification_queue where type='budget_threshold'),0,'older months and other currencies do not trigger this budget');
set local role authenticated;
select pg_temp.add_spend('56000000-0000-4000-8000-000000000008','0.01');
select pg_temp.add_spend('56000000-0000-4000-8000-000000000008','0.01');
reset role;
select is((select count(*)::int from public.notification_queue where type='budget_threshold' and dedupe_key like '%:near'),1,'exactly 80% queues one alert even after retry');
select is((select count(*)::int from public.notifications where type='budget_threshold'),1,'in-app history also has one alert');
select is((select count(*)::int from public.notification_queue where type='budget_threshold' and user_id<>'56000000-0000-4000-8000-000000000001'),0,'muted members and nonmembers are not notified');
select is((select data from public.notification_queue where type='budget_threshold'),'{"screen":"budget"}'::jsonb,'push payload does not disclose spending');
set local role authenticated;
select pg_temp.add_spend('56000000-0000-4000-8000-000000000009','20');
reset role;
select is((select count(*)::int from public.notification_queue where type='budget_threshold'),1,'exactly 100% is not over budget');
set local role authenticated;
select public.record_expense_adjustment((select id from budget_test where key='home'),
 '56000000-0000-4000-8000-000000000010',(select id from budget_test where key='expense'),'correction','0.01','Confirmed correction');
select public.record_expense_adjustment((select id from budget_test where key='home'),
 '56000000-0000-4000-8000-000000000011',(select id from budget_test where key='expense'),'partial_refund','11','Refund');
select pg_temp.add_spend('56000000-0000-4000-8000-000000000012','15');
reset role;
select is((select count(*)::int from public.notification_queue where type='budget_threshold' and dedupe_key like '%:over'),1,'upward correction crosses the limit once; refund and recross are deduped');
select is((select count(*)::int from public.notification_queue where type='budget_threshold'),2,'one near and one over job per budget');
set local role authenticated;
insert into budget_test values ('category',public.set_finance_budget((select id from budget_test where key='home'),
 '56000000-0000-4000-8000-000000000013',date_trunc('month',now() at time zone 'Asia/Dubai')::date,'AED','100','Groceries'));
reset role;
select is((select count(*)::int from public.notification_queue where dedupe_key='budget-threshold:'||(select id from budget_test where key='category')::text||':over'),1,'category limit can alert without duplicating the overall budget');
select is((select count(*)::int from public.notification_queue where type='budget_threshold'),3,'a direct jump over limit emits only the higher alert');
set local role authenticated;
select public.set_finance_budget((select id from budget_test where key='home'),
 '56000000-0000-4000-8000-000000000014',date_trunc('month',now() at time zone 'Asia/Dubai')::date,'AED','120','Groceries');
reset role;
select is((select count(*)::int from public.notification_queue where type='budget_threshold'),3,'an earlier over alert suppresses a later lower warning');
select * from finish();
rollback;
