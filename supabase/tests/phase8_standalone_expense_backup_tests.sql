begin;
set local search_path=public,extensions,pg_catalog;
select plan(17);
insert into auth.users(id,email) values
 ('83000000-0000-4000-8000-000000000001','expense-backup-owner@test.talabat.local'),
 ('83000000-0000-4000-8000-000000000002','expense-backup-other@test.talabat.local');
create temp table expense_backup_fixture(home uuid,other uuid,expense_id uuid,adj_id uuid,backup jsonb,preview text,month_start date);
insert into expense_backup_fixture(month_start) values(date_trunc('month',now() at time zone 'UTC')::date);
grant select,update on expense_backup_fixture to authenticated;
create function pg_temp.preview() returns jsonb language sql as $$
 select public.restore_household_expense_backup(home,backup) from expense_backup_fixture
$$;
create function pg_temp.confirm() returns jsonb language sql as $$
 select public.restore_household_expense_backup(home,backup,preview) from expense_backup_fixture
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"83000000-0000-4000-8000-000000000002"}';
update expense_backup_fixture set other=public.create_household('Other home');
set local request.jwt.claims='{"sub":"83000000-0000-4000-8000-000000000001"}';
update expense_backup_fixture set home=public.create_household('Expense backup');
set local timezone='Asia/Dubai';
select public.set_finance_budget(home,'83000000-0000-4000-8000-000000000010',month_start,'AED','80') from expense_backup_fixture;
update expense_backup_fixture set expense_id=public.reconcile_purchase(home,'83000000-0000-4000-8000-000000000011',
 '83000000-0000-4000-8000-000000000011',jsonb_build_object('amount','100.10','currency','AED','label','Synthetic spend','purchased_on',month_start));
update expense_backup_fixture set adj_id=public.record_expense_adjustment(home,'83000000-0000-4000-8000-000000000012',expense_id,'partial_refund','10.01','Test adjustment');
select public.reconcile_purchase(home,'83000000-0000-4000-8000-000000000015','83000000-0000-4000-8000-000000000015',
 jsonb_build_object('amount','50.25','currency','AED','label','Linked receipt','purchased_on',month_start),
 '{"id":"83000000-0000-4000-8000-000000000016","items":[{"name":"Line","line_total":"50.25"}]}') from expense_backup_fixture;
update expense_backup_fixture set backup=public.export_household_expense_backup(home);
select is((select jsonb_array_length(backup->'expenses') from expense_backup_fixture),1,'receipt-linked purchase excluded');
select is((select backup#>'{expenses,0,expense,amount}' from expense_backup_fixture),'"100.10"'::jsonb,'expense amount is exact decimal text');
select is((select backup#>'{expenses,0,adjustments,0,delta}' from expense_backup_fixture),'"-10.01"'::jsonb,'adjustment is exact decimal text');
select is(pg_temp.preview()->>'unchanged','1','existing bundle is identical');
select throws_ok($$select public.restore_household_expense_backup(home,jsonb_set(backup,'{expenses,0,expense,amount}','"0.10"')) from expense_backup_fixture$$,'22023','expense backup integrity check failed','tampered expense denied');
set local request.jwt.claims='{"sub":"83000000-0000-4000-8000-000000000002"}';
select throws_ok($$select public.restore_household_expense_backup(other,backup) from expense_backup_fixture$$,'22023','invalid or wrong-household expense backup','rejects other household');
select throws_ok($$select public.export_household_expense_backup(home) from expense_backup_fixture$$,'42501','expense backup owner required','unrelated user cannot export');
reset role;
set local request.jwt.claims='{"sub":"83000000-0000-4000-8000-000000000001"}';
delete from public.notification_queue q using expense_backup_fixture f where q.household_id=f.home;
delete from public.notifications n using expense_backup_fixture f where n.household_id=f.home;
savepoint later_adjustment;
set local role authenticated;
select public.record_expense_adjustment(home,'83000000-0000-4000-8000-000000000013',expense_id,'correction','5.10','Newer adjustment') from expense_backup_fixture;
reset role;
delete from public.expenses e using expense_backup_fixture f where e.id=f.expense_id;
set local role authenticated;
select is(pg_temp.preview()->>'unavailable','1','newer adjustment cannot vanish by restoring an older expense');
rollback to savepoint later_adjustment;
delete from public.expenses e using expense_backup_fixture f where e.id=f.expense_id;
savepoint lost_key;
delete from public.finance_operations op using expense_backup_fixture f where op.household_id=f.home and op.result_id=f.expense_id;
set local role authenticated;
select is(pg_temp.preview()->>'unavailable','1','lost purchase replay guard blocks recovery');
rollback to savepoint lost_key;
savepoint duplicate_purchase;
insert into public.expenses(household_id,purchase_key,label,purchased_on,currency,amount)
 select home,'83000000-0000-4000-8000-000000000011','Existing expense',month_start,'AED',25 from expense_backup_fixture;
set local role authenticated;
select is(pg_temp.preview()->>'conflicts','1','another expense with the same purchase key is not duplicated');
rollback to savepoint duplicate_purchase;
set local role authenticated;
update expense_backup_fixture set preview=pg_temp.preview()->>'preview';
select is(pg_temp.preview()->>'missing','1','missing original identified');
reset role;
select is((select count(*) from public.expenses e join expense_backup_fixture f on f.expense_id=e.id),0::bigint,'preview writes no expense');
set local role authenticated;
select is(pg_temp.confirm()->>'restored','1','confirmed recovery restores one whole expense bundle');
select is(pg_temp.preview()->>'unchanged','1','amount and adjustment exactly match after recovery');
select throws_ok($$select pg_temp.confirm()$$,'40001','expense restore preview changed','cannot confirm the old preview again');
reset role;
select is((select (e.amount+a.delta)::text from public.expenses e join public.expense_adjustments a on a.expense_id=e.id
 join expense_backup_fixture f on f.expense_id=e.id),'90.09','exact original net amount preserved');
select is((select count(*) from public.notifications n join expense_backup_fixture f on f.home=n.household_id),0::bigint,'recovery did not queue old threshold alerts');
select * from finish();
rollback;
