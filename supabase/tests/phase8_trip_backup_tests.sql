begin;
set local search_path=public,extensions,pg_catalog;
select plan(22);
insert into auth.users(id,email) values
 ('87000000-0000-4000-8000-000000000001','trip-backup-owner@test.talabat.local'),
 ('87000000-0000-4000-8000-000000000002','trip-backup-other@test.talabat.local');
create temp table trip_backup_fixture(home uuid,other uuid,receipt uuid,trip uuid,active uuid,archive jsonb,preview text,expense uuid);
insert into trip_backup_fixture(receipt,trip,active) values('87000000-0000-4000-8000-000000000020','87000000-0000-4000-8000-000000000021','87000000-0000-4000-8000-000000000022');
grant select,update on trip_backup_fixture to authenticated;
create function pg_temp.preview() returns jsonb language sql as $$
 select public.restore_household_trip_backup(home,archive) from trip_backup_fixture
$$;
create function pg_temp.confirm_restore() returns jsonb language sql as $$
 select public.restore_household_trip_backup(home,archive,preview) from trip_backup_fixture
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"87000000-0000-4000-8000-000000000002"}';
update trip_backup_fixture set other=public.create_household('Another home');
set local request.jwt.claims='{"sub":"87000000-0000-4000-8000-000000000001"}';
update trip_backup_fixture set home=public.create_household('Trip recovery');
insert into public.shopping_sessions(household_id,id,started_by) select home,trip,auth.uid() from trip_backup_fixture;
update trip_backup_fixture set expense=public.reconcile_purchase(home,'87000000-0000-4000-8000-000000000010','87000000-0000-4000-8000-000000000010',
 '{"amount":"23.50","label":"Test trip","currency":"AED","purchased_on":"2026-12-01"}',
 jsonb_build_object('id',receipt,'items','[{"name":"Test item","line_total":"23.50"}]'::jsonb),trip,true);
select public.record_expense_adjustment(home,'87000000-0000-4000-8000-000000000011',expense,'partial_refund','3.15','Test refund') from trip_backup_fixture;
insert into public.shopping_sessions(household_id,id,started_by) select home,active,auth.uid() from trip_backup_fixture;
select public.record_receipt_discount(home,receipt,0,'1.02') from trip_backup_fixture;
select public.record_receipt_discount(home,receipt,1,'3.25') from trip_backup_fixture;
update trip_backup_fixture set archive=public.export_household_trip_backup(home);
select is((select jsonb_array_length(archive#>'{trips,0,discounts}') from trip_backup_fixture),2,'trip backup preserves the full discount history');
select is((select archive#>>'{trips,0,discounts,0,amount}' from trip_backup_fixture),'1.02','first recorded amount stays exact');
select is((select jsonb_array_length(archive->'trips') from trip_backup_fixture),1,'active trip excluded');
select is((select archive#>>'{trips,0,session,actual_total}' from trip_backup_fixture),'23.50','original trip total preserved exactly');
select is(pg_temp.preview()->>'unchanged','1','completed exact trip group skipped');
select throws_ok($$select public.restore_household_trip_backup(home,jsonb_set(archive,'{trips,0,session,actual_total}','"1.00"')) from trip_backup_fixture$$,'22023','trip backup integrity check failed','tampering denied');
set local request.jwt.claims='{"sub":"87000000-0000-4000-8000-000000000002"}';
select throws_ok($$select public.restore_household_trip_backup(other,archive) from trip_backup_fixture$$,'22023','invalid or wrong-household trip backup','other household denied');
reset role;
set local request.jwt.claims='{"sub":"87000000-0000-4000-8000-000000000001"}';
savepoint partially_missing;
delete from public.expenses e using trip_backup_fixture f where e.id=f.expense;
set local role authenticated;
select is(pg_temp.preview()->>'conflicts','1','partial receipt graph cannot be overwritten');
rollback to savepoint partially_missing;
savepoint newer_finance;
set local role authenticated;
select public.record_expense_adjustment(home,'87000000-0000-4000-8000-000000000012',expense,'correction','1.30','Later correction') from trip_backup_fixture;
reset role;
alter table public.shopping_sessions disable trigger shopping_sessions_recovery_mark;
delete from public.expenses e using trip_backup_fixture f where e.id=f.expense;
delete from public.shopping_sessions t using trip_backup_fixture f where t.id=f.trip;
delete from public.receipts r using trip_backup_fixture f where r.id=f.receipt;
alter table public.shopping_sessions enable trigger shopping_sessions_recovery_mark;
set local role authenticated;
select is(pg_temp.preview()->>'unavailable','1','newer confirmed finance operation blocks old trip recovery');
rollback to savepoint newer_finance;
alter table public.shopping_sessions disable trigger shopping_sessions_recovery_mark;
delete from public.expenses e using trip_backup_fixture f where e.id=f.expense;
delete from public.shopping_sessions t using trip_backup_fixture f where t.id=f.trip;
delete from public.receipts r using trip_backup_fixture f where r.id=f.receipt;
alter table public.shopping_sessions enable trigger shopping_sessions_recovery_mark;
set local role authenticated;
update trip_backup_fixture set preview=pg_temp.preview()->>'preview';
select is(pg_temp.preview()->>'missing','1','whole missing trip identified');
select is((select count(*) from public.shopping_sessions t join trip_backup_fixture f on t.id=f.trip),0::bigint,'preview creates no trip');
select is(pg_temp.confirm_restore()->>'restored','1','whole completed group restores atomically');
select is(pg_temp.preview()->>'unchanged','1','restored trip and original checkout match the signed file');
select is((select public.read_receipt_discount(home,receipt)->>'amount_minor' from trip_backup_fixture),'325','restored completed trip retains latest recorded discount');
select throws_ok($$select pg_temp.confirm_restore()$$,'40001','trip restore preview changed','stale preview cannot be reused');
select is((select count(*) from public.shopping_sessions t join trip_backup_fixture f on t.id=f.active and t.status='active'),1::bigint,'recovering history never touches an active trip');
reset role;
select is((select (e.amount+j.delta)::text from public.expenses e join public.expense_adjustments j on j.expense_id=e.id join trip_backup_fixture f on f.expense=e.id),'20.35','exact linked net amount preserved');
select is((select receipt_id::text from public.shopping_sessions t join trip_backup_fixture f on f.trip=t.id),(select receipt::text from trip_backup_fixture),'original receipt linkage preserved');
-- Receiptless checkout can recover its finance record while leaving the live
-- completed session untouched, and an ordinary completed trip stays expense-free.
set local role authenticated;
select public.reconcile_purchase(home,'87000000-0000-4000-8000-000000000013','87000000-0000-4000-8000-000000000013',
 '{"amount":"10.50","label":"No receipt","currency":"AED","purchased_on":"2026-12-02"}',null,active,true) from trip_backup_fixture;
insert into public.shopping_sessions(household_id,id,started_by)
 select home,'87000000-0000-4000-8000-000000000023',auth.uid() from trip_backup_fixture;
select public.finalize_shopping_session('87000000-0000-4000-8000-000000000023');
update trip_backup_fixture set archive=public.export_household_trip_backup(home);
reset role;
delete from public.expenses e using trip_backup_fixture f where e.shopping_session_id=f.active;
alter table public.shopping_sessions disable trigger shopping_sessions_recovery_mark;
delete from public.shopping_sessions where id='87000000-0000-4000-8000-000000000023';
alter table public.shopping_sessions enable trigger shopping_sessions_recovery_mark;
set local role authenticated;
update trip_backup_fixture set preview=pg_temp.preview()->>'preview';
select is(pg_temp.preview()->>'missing','2','finds missing receiptless finance and missing expense-free session');
select is(pg_temp.confirm_restore()->>'restored','2','restores both without changing completed trip state');
reset role;
select is((select amount::text from public.expenses e join trip_backup_fixture f on f.active=e.shopping_session_id),'10.50','receiptless checkout remains exact');
select is((select count(*) from public.expenses e where e.shopping_session_id='87000000-0000-4000-8000-000000000023'),0::bigint,'session without checkout never creates an expense');
select * from finish();
rollback;
