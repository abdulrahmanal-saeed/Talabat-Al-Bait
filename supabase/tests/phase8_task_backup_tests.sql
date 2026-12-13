begin;
set local search_path=public,extensions,pg_catalog;
select plan(17);
insert into auth.users(id,email) values
 ('78000000-0000-4000-8000-000000000001','backup-owner@test.talabat.local'),
 ('78000000-0000-4000-8000-000000000002','backup-other@test.talabat.local'),
 ('78000000-0000-4000-8000-000000000003','backup-member@test.talabat.local');
create temp table fixture(home uuid, backup jsonb, preview text, other uuid);
insert into fixture default values;
grant select,update on fixture to authenticated;
create function pg_temp.preview() returns jsonb language sql as $$
 select public.restore_household_task_backup(home,backup) from fixture
$$;
create function pg_temp.commit_recovery() returns jsonb language sql as $$
 select public.restore_household_task_backup(home,backup,preview) from fixture
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"78000000-0000-4000-8000-000000000002"}';
update fixture set other=public.create_household('Other task backup');
set local request.jwt.claims='{"sub":"78000000-0000-4000-8000-000000000001"}';
update fixture set home=public.create_household('Task backup');
select public.apply_household_task(home,'78000000-0000-4000-8000-000000000010','78000000-0000-4000-8000-000000000020','create','Test task') from fixture;
select public.edit_household_task(home,'78000000-0000-4000-8000-000000000011','78000000-0000-4000-8000-000000000020',1,
 '{"title":"Test task","assignees":[],"due_on":"2027-01-02","due_time":"20:15","repeat_rule":"weekly"}') from fixture;
update fixture set backup=public.export_household_task_backup(home);
select is((select backup->>'format' from fixture),'talabat-household-tasks','exports versioned task file');
select is(pg_temp.preview()->>'unchanged','1','unchanged record needs no import');
select throws_ok($$select secret from public.task_backup_signing_key$$,'42501',null,'key not readable');
select throws_ok($$select public.restore_household_task_backup(home,jsonb_set(backup,'{tasks,0,title}','"Forged"')) from fixture$$,'22023','task backup integrity check failed','rejects tampered export');
set local request.jwt.claims='{"sub":"78000000-0000-4000-8000-000000000002"}';
select throws_ok($$select public.restore_household_task_backup(other,backup) from fixture$$,'22023','invalid or wrong-household task backup','rejects cross-household file');
select throws_ok($$select public.export_household_task_backup(home) from fixture$$,'42501','task backup owner required','foreign owner denied');
reset role;
insert into public.household_members(household_id,user_id,role) select home,'78000000-0000-4000-8000-000000000003','member' from fixture;
set local role authenticated;
set local request.jwt.claims='{"sub":"78000000-0000-4000-8000-000000000003"}';
select throws_ok($$select public.export_household_task_backup(home) from fixture$$,'42501','task backup owner required','member cannot export');
select throws_ok($$select pg_temp.preview()$$,'42501','task backup owner required','member cannot preview');
reset role;
delete from public.household_tasks where id='78000000-0000-4000-8000-000000000020';
set local role authenticated;
set local request.jwt.claims='{"sub":"78000000-0000-4000-8000-000000000001"}';
update fixture set preview=pg_temp.preview()->>'preview';
select is(pg_temp.preview()->>'missing','1','dry run identifies missing task');
select is((select count(*) from public.household_task_changes where kind='restore'),0::bigint,'dry run writes no feed record');
select is(pg_temp.commit_recovery()->>'restored','1','matching preview restores once');
select is((select payload->>'due_time' from public.household_task_changes where kind='restore'),'20:15:00','restored wall time synced');
select throws_ok($$select pg_temp.commit_recovery()$$,'40001','task restore preview changed','stale preview cannot apply again');
select public.edit_household_task(home,'78000000-0000-4000-8000-000000000015','78000000-0000-4000-8000-000000000020',2,
 '{"title":"Updated task","assignees":[]}') from fixture;
select is(pg_temp.preview()->>'conflicts','1','reports conflicting existing row instead of overwrite');
update fixture set preview=pg_temp.preview()->>'preview';
select throws_ok($$select pg_temp.commit_recovery()$$,'22023','task restore has conflicts or missing references','commit blocks all existing conflicts');
select is((select payload->>'title' from public.household_task_changes order by id desc limit 1),'Updated task','existing task is unchanged by restore');
select is((select count(*) from public.household_task_changes where kind='restore'),1::bigint,'no duplicate restore event');

reset role;
select * from finish();
rollback;
