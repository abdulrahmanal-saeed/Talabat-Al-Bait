begin;
set local search_path=public,extensions,pg_catalog;
select plan(7);
insert into auth.users(id,email) values ('75000000-0000-4000-8000-000000000001','dates-owner@test.talabat.local');
create temp table due_fixture(household uuid);
grant select,insert on due_fixture to authenticated;
create function pg_temp.edit_due(op uuid, rev int, details jsonb) returns uuid language sql as $$
 select public.edit_household_task(household,op,'75000000-0000-4000-8000-000000000020',rev,'{"title":"Task","assignees":[]}'::jsonb || details) from due_fixture
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"75000000-0000-4000-8000-000000000001"}';
insert into due_fixture select public.create_household('Task dates');
select public.apply_household_task(household,'75000000-0000-4000-8000-000000000010','75000000-0000-4000-8000-000000000020','create','Task') from due_fixture;
select throws_ok($$select pg_temp.edit_due('75000000-0000-4000-8000-000000000011',1,'{"due_time":"10:10"}')$$,'22023',null,'time without day rejected');
select throws_ok($$select pg_temp.edit_due('75000000-0000-4000-8000-000000000011',1,'{"due_on":"2026-12-14","due_time":"24:00"}')$$,'22023',null,'invalid wall time rejected');
select lives_ok($$select pg_temp.edit_due('75000000-0000-4000-8000-000000000011',1,'{"due_on":"2026-12-14","due_time":"19:30"}')$$,'day and time are saved');
select is((select payload->>'due_time' from public.household_task_changes order by id desc limit 1),'19:30:00','confirmed wall time synced');
select pg_temp.edit_due('75000000-0000-4000-8000-000000000012',2,'{}');
select is((select payload->>'due_on' from public.household_task_changes order by id desc limit 1),'2026-12-14','older edit preserves due date');
select pg_temp.edit_due('75000000-0000-4000-8000-000000000013',3,'{"due_on":"2026-12-14","due_time":null}');
select ok((select payload->>'due_time' is null and payload->>'due_on'='2026-12-14' from public.household_task_changes order by id desc limit 1),'day can be saved without time');
select pg_temp.edit_due('75000000-0000-4000-8000-000000000014',4,'{"due_on":null,"due_time":null}');
select ok((select payload->>'due_time' is null and payload->>'due_on' is null from public.household_task_changes order by id desc limit 1),'schedule can be cleared');
reset role;
select * from finish();
rollback;
