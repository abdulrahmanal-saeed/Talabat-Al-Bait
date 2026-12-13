begin;
set local search_path=public,extensions,pg_catalog;
select plan(13);
insert into auth.users(id,email) values
 ('82000000-0000-4000-8000-000000000001','budget-backup-owner@test.talabat.local'),
 ('82000000-0000-4000-8000-000000000002','budget-backup-other@test.talabat.local');
create temp table budget_backup_fixture(home uuid,other uuid,budget_id uuid,backup jsonb,preview text,month_start date);
insert into budget_backup_fixture(month_start) values(date_trunc('month',now() at time zone 'UTC')::date);
grant select,update on budget_backup_fixture to authenticated;
create function pg_temp.preview() returns jsonb language sql as $$
 select public.restore_household_budget_backup(home,backup) from budget_backup_fixture
$$;
create function pg_temp.confirm() returns jsonb language sql as $$
 select public.restore_household_budget_backup(home,backup,preview) from budget_backup_fixture
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"82000000-0000-4000-8000-000000000002"}';
update budget_backup_fixture set other=public.create_household('Other home');
set local request.jwt.claims='{"sub":"82000000-0000-4000-8000-000000000001"}';
update budget_backup_fixture set home=public.create_household('Budget backup');
set local timezone='Asia/Dubai';
update budget_backup_fixture set budget_id=public.set_finance_budget(home,'82000000-0000-4000-8000-000000000010',month_start,'AED','80.00');
select public.reconcile_purchase(home,'82000000-0000-4000-8000-000000000011','82000000-0000-4000-8000-000000000011',
 jsonb_build_object('amount','100','currency','AED','label','Synthetic spend','purchased_on',month_start)) from budget_backup_fixture;
update budget_backup_fixture set backup=public.export_household_budget_backup(home);
select is((select backup#>'{budgets,0,amount_limit}' from budget_backup_fixture),'"80.00"'::jsonb,'preserves money as exact decimal text');
select is(pg_temp.preview()->>'unchanged','1','existing identical budget skipped');
select throws_ok($$select public.restore_household_budget_backup(home,jsonb_set(backup,'{budgets,0,amount_limit}','"83.00"')) from budget_backup_fixture$$,'22023','budget backup integrity check failed','tampered amount rejected');
set local request.jwt.claims='{"sub":"82000000-0000-4000-8000-000000000002"}';
select throws_ok($$select public.restore_household_budget_backup(other,backup) from budget_backup_fixture$$,'22023','invalid or wrong-household budget backup','different household rejected');
select throws_ok($$select public.export_household_budget_backup(home) from budget_backup_fixture$$,'42501','budget backup owner required','unrelated owner denied');
reset role;
set local request.jwt.claims='{"sub":"82000000-0000-4000-8000-000000000001"}';
delete from public.notification_queue q using budget_backup_fixture f where q.household_id=f.home;
delete from public.notifications n using budget_backup_fixture f where n.household_id=f.home;
savepoint newer_budget;
set local role authenticated;
select public.set_finance_budget(home,'82000000-0000-4000-8000-000000000012',month_start,'AED','200.00') from budget_backup_fixture;
reset role;
delete from public.budgets b using budget_backup_fixture f where b.id=f.budget_id;
set local role authenticated;
select is(pg_temp.preview()->>'unavailable','1','missing budget cannot be rolled back to older confirmed limit');
rollback to savepoint newer_budget;
delete from public.budgets b using budget_backup_fixture f where b.id=f.budget_id;
savepoint occupied_budget;
insert into public.budgets(household_id,month_start,currency,amount_limit)
 select home,month_start,'AED',75 from budget_backup_fixture;
set local role authenticated;
select is(pg_temp.preview()->>'conflicts','1','same month, currency and category under a different ID conflicts');
rollback to savepoint occupied_budget;
set local role authenticated;
update budget_backup_fixture set preview=pg_temp.preview()->>'preview';
select is(pg_temp.preview()->>'missing','1','preview flags missing budget');
reset role;
select is((select count(*) from public.budgets b join budget_backup_fixture f on f.home=b.household_id),0::bigint,'preview writes nothing');
set local role authenticated;
select is(pg_temp.confirm()->>'restored','1','confirmed recovery adds only the missing budget');
select throws_ok($$select pg_temp.confirm()$$,'40001','budget restore preview changed','stale confirmation blocked');
reset role;
select is((select count(*) from public.notifications n join budget_backup_fixture f on f.home=n.household_id),0::bigint,'old restored budget does not notify');
set local role authenticated;
select public.set_finance_budget(home,'82000000-0000-4000-8000-000000000013',month_start,'AED','79.00') from budget_backup_fixture;
reset role;
select is((select count(*) from public.notifications n join budget_backup_fixture f on f.home=n.household_id),1::bigint,'a genuine new budget update can still notify');
select * from finish();
rollback;
