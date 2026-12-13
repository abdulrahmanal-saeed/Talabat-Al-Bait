begin;
set local search_path=public,extensions,pg_catalog;
select plan(16);
insert into auth.users(id,email) values
 ('88000000-0000-4000-8000-000000000001','recurring-recovery-owner@test.talabat.local'),
 ('88000000-0000-4000-8000-000000000002','recurring-recovery-other@test.talabat.local');
create temp table recurring_backup_fixture(home uuid,other uuid,item uuid,archive jsonb,preview text);
insert into recurring_backup_fixture(item) values('88000000-0000-4000-8000-000000000012');
grant select,update on recurring_backup_fixture to authenticated;
create function pg_temp.preview() returns jsonb language sql as $$
 select public.restore_household_recurring_backup(home,archive) from recurring_backup_fixture
$$;
create function pg_temp.confirm_restore() returns jsonb language sql as $$
 select public.restore_household_recurring_backup(home,archive,preview) from recurring_backup_fixture
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"88000000-0000-4000-8000-000000000002"}';
update recurring_backup_fixture set other=public.create_household('Another home');
set local request.jwt.claims='{"sub":"88000000-0000-4000-8000-000000000001"}';
update recurring_backup_fixture set home=public.create_household('Recurring recovery');
insert into public.recurring_rules(household_id,id,name,frequency,quantity,next_run_at,created_by)
 select home,item,'Recurring rice','weekly',2.50,now()-interval '1 day',auth.uid() from recurring_backup_fixture;
reset role;
insert into public.recurring_runs(household_id,rule_id,id,scheduled_for,status) select home,item,
 '88000000-0000-4000-8000-000000000014',now()-interval '8 days','skipped' from recurring_backup_fixture;
set local role authenticated;
update recurring_backup_fixture set archive=public.export_household_recurring_backup(home);
select is((select archive#>>'{rules,0,rule,quantity}' from recurring_backup_fixture),'2.50','exact schedule quantity in export');
select is(pg_temp.preview()->>'unchanged','1','unchanged schedule with exact history skipped');
select throws_ok($$select public.restore_household_recurring_backup(home,jsonb_set(archive,'{rules,0,rule,name}','"Other"')) from recurring_backup_fixture$$,'22023','recurring backup integrity check failed','tamper rejected');
set local request.jwt.claims='{"sub":"88000000-0000-4000-8000-000000000002"}';
select throws_ok($$select public.restore_household_recurring_backup(other,archive) from recurring_backup_fixture$$,'22023','invalid or wrong-household recurring backup','wrong household denied');
set local request.jwt.claims='{"sub":"88000000-0000-4000-8000-000000000001"}';
savepoint intentional_delete;
delete from public.recurring_rules r using recurring_backup_fixture f where r.id=f.item;
select is(pg_temp.preview()->>'unavailable','1','ordinary delete leaves a blocking tombstone');
rollback to savepoint intentional_delete;
reset role;
alter table public.recurring_rules disable trigger recurring_rules_recovery_mark;
alter table public.recurring_runs disable trigger recurring_runs_recovery_mark;
delete from public.recurring_rules r using recurring_backup_fixture f where r.id=f.item;
alter table public.recurring_rules enable trigger recurring_rules_recovery_mark;
alter table public.recurring_runs enable trigger recurring_runs_recovery_mark;
set local role authenticated;
update recurring_backup_fixture set preview=pg_temp.preview()->>'preview';
select is(pg_temp.preview()->>'missing','1','missing rule and history identified');
select is((select count(*) from public.recurring_rules),0::bigint,'preview writes nothing');
select is(pg_temp.confirm_restore()->>'restored','1','restores original rule with its history');
select ok((select r.paused and r.next_run_at is null from public.recurring_rules r join recurring_backup_fixture f on r.id=f.item),'paused rule has no scheduled date');
select is((select count(*) from public.recurring_runs r join recurring_backup_fixture f on r.rule_id=f.item and r.status='skipped'),1::bigint,'original run and dedupe row preserved');
select throws_ok($$update public.recurring_rules set paused=false where id='88000000-0000-4000-8000-000000000012'$$,'22023','recovered schedule needs explicit restart','normal update cannot reactivate recovery rule');
select throws_ok($$select public.resume_recovered_recurring_schedule(home,item,now()-interval '1 day','Asia/Dubai',(select revision from public.list_recovered_recurring_schedules(home) where id=item)) from recurring_backup_fixture$$,'22023','future recovered schedule required','cannot restart from a past time');
select throws_ok($$select public.resume_recovered_recurring_schedule(home,item,now()+interval '1 day','UTC',(select revision from public.list_recovered_recurring_schedules(home) where id=item)) from recurring_backup_fixture$$,'40001','household timezone changed','owner cannot confirm a stale household timezone');
select throws_ok($$select public.resume_recovered_recurring_schedule(home,item,now()+interval '1 day','Asia/Dubai','old revision') from recurring_backup_fixture$$,'40001','recovered schedule changed','stale confirmation cannot restart edited schedule');
reset role;
select is(public.process_recurring_due(50),0,'recovery never causes historical scheduling');
set local role authenticated;
select public.resume_recovered_recurring_schedule(home,item,now()+interval '1 day','Asia/Dubai',(select revision from public.list_recovered_recurring_schedules(home) where id=item)) from recurring_backup_fixture;
select ok((select not r.paused and r.next_run_at>now() from public.recurring_rules r join recurring_backup_fixture f on r.id=f.item),'explicit valid future start works');
reset role;
select * from finish();
rollback;
