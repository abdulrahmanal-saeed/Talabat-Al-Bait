begin;
set local search_path=public,extensions,pg_catalog;
select plan(8);
insert into auth.users(id,email) values
 ('74000000-0000-4000-8000-000000000001','detail-owner@test.talabat.local'),
 ('74000000-0000-4000-8000-000000000002','detail-member@test.talabat.local'),
 ('74000000-0000-4000-8000-000000000003','detail-outside@test.talabat.local');
create temp table task_detail_fixture(household uuid);
grant select,insert on task_detail_fixture to authenticated;
create function pg_temp.edit_task(op uuid, revision int, details jsonb) returns uuid language sql as $$
 select public.edit_household_task(household,op,'74000000-0000-4000-8000-000000000020',revision,details) from task_detail_fixture
$$;
create function pg_temp.details() returns jsonb language sql as $$
 select '{"title":"Water plants","description":"Check both pots","notes":"Use a small jug","category":"Plants","priority":"high","assignees":["74000000-0000-4000-8000-000000000001","74000000-0000-4000-8000-000000000002"]}'::jsonb
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"74000000-0000-4000-8000-000000000001"}';
insert into task_detail_fixture select public.create_household('Task details');
select public.apply_household_task(household,'74000000-0000-4000-8000-000000000009','74000000-0000-4000-8000-000000000020','create','Water plants') from task_detail_fixture;
reset role;
insert into public.household_members(household_id,user_id,role)
 select household,'74000000-0000-4000-8000-000000000002','member' from task_detail_fixture;
set local role authenticated;
select throws_ok($$select pg_temp.edit_task('74000000-0000-4000-8000-000000000010',1,pg_temp.details() || '{"assignees":["74000000-0000-4000-8000-000000000003"]}')$$,'22023',null,'cannot assign outside the household');
select lives_ok($$select pg_temp.edit_task('74000000-0000-4000-8000-000000000010',1,pg_temp.details())$$,'can assign two members and save optional details');
select lives_ok($$select pg_temp.edit_task('74000000-0000-4000-8000-000000000010',1,pg_temp.details())$$,'retry uses original result');
select is((select count(*) from public.household_task_changes where kind='edit'),1::bigint,'no duplicate edit in the feed');
select is((select payload->>'priority' from public.household_task_changes where kind='edit'),'high','metadata visible in the feed');
select is((select jsonb_array_length(payload->'assignees') from public.household_task_changes where kind='edit'),2,'assignees visible in the feed');
select throws_ok($$select pg_temp.edit_task('74000000-0000-4000-8000-000000000011',1,pg_temp.details())$$,'40001',null,'stale update rejected');
select lives_ok($$select pg_temp.edit_task('74000000-0000-4000-8000-000000000012',2,'{"title":"Water plants","assignees":[]}')$$,'optional fields and assignments can be cleared');
reset role;
select * from finish();
rollback;
