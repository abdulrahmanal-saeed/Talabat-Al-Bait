begin;
set local search_path=public,extensions,pg_catalog;
select plan(13);
insert into auth.users(id,email) values ('76000000-0000-4000-8000-000000000001','repeat-owner@test.talabat.local');
create temp table recur_fixture(household uuid);
grant select,insert on recur_fixture to authenticated;
create function pg_temp.first_task() returns uuid language sql as $$ select '76000000-0000-4000-8000-000000000020'::uuid $$;
create function pg_temp.edit_repeat(op uuid, rev int, details jsonb) returns uuid language sql as $$
 select public.edit_household_task(household,op,pg_temp.first_task(),rev,'{"title":"Task","assignees":[]}'::jsonb || details) from recur_fixture
$$;
create function pg_temp.action(op uuid, task uuid, cmd text, rev int) returns uuid language sql as $$
 select public.apply_household_task(household,op,task,cmd,null,rev) from recur_fixture
$$;
create function pg_temp.day_repeat(task_id uuid, edit_op uuid, complete_op uuid, spec jsonb)
returns text language plpgsql as $$
declare hid uuid := (select household from recur_fixture);
begin
  perform public.apply_household_task(hid,task_id,task_id,'create','Day-based task');
  perform public.edit_household_task(hid,edit_op,task_id,1,
    '{"title":"Day-based task","assignees":[],"due_on":"2028-02-28"}'::jsonb || spec);
  perform public.apply_household_task(hid,complete_op,task_id,'complete',null,2);
  return (select payload->>'due_on' from public.household_task_changes where household_id=hid and kind='repeat' and payload->>'previous_occurrence'=day_repeat.task_id::text);
end;
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"76000000-0000-4000-8000-000000000001"}';
insert into recur_fixture select public.create_household('Task recurrence');
select public.apply_household_task(household,'76000000-0000-4000-8000-000000000010',pg_temp.first_task(),'create','Task') from recur_fixture;
select throws_ok($$select pg_temp.edit_repeat('76000000-0000-4000-8000-000000000011',1,'{"repeat_rule":"custom","repeat_days":0,"due_on":"2027-01-31"}')$$,'22023',null,'rejects zero custom days');
select throws_ok($$select pg_temp.edit_repeat('76000000-0000-4000-8000-000000000011',1,'{"repeat_rule":"daily"}')$$,'23514',null,'requires due date');
select lives_ok($$select pg_temp.edit_repeat('76000000-0000-4000-8000-000000000011',1,'{"repeat_rule":"monthly","due_on":"2027-01-31","due_time":"19:30"}')$$,'sets monthly recurrence');
select is((select count(*) from public.household_task_changes where kind='repeat'),0::bigint,'does not create a successor before completion');
select lives_ok($$select pg_temp.action('76000000-0000-4000-8000-000000000012',pg_temp.first_task(),'complete',2)$$,'completion creates successor');
select is((select payload->>'due_on' from public.household_task_changes where kind='repeat'),'2027-02-28','short month clamps to last day');
select is((select payload->>'due_time' from public.household_task_changes where kind='repeat'),'19:30:00','successor retains explicit wall time');
select pg_temp.action('76000000-0000-4000-8000-000000000012',pg_temp.first_task(),'complete',2);
select pg_temp.action('76000000-0000-4000-8000-000000000013',pg_temp.first_task(),'reopen',3);
select pg_temp.action('76000000-0000-4000-8000-000000000014',pg_temp.first_task(),'complete',4);
select is((select count(*) from public.household_task_changes where kind='repeat'),1::bigint,'retry and reopen/complete cannot duplicate next occurrence');
select pg_temp.action('76000000-0000-4000-8000-000000000015',(select task_id from public.household_task_changes where kind='repeat'), 'complete',1);
select is((select payload->>'due_on' from public.household_task_changes where kind='repeat' order by id desc limit 1),'2027-03-31','returns to anchor after short month');
select lives_ok($$select pg_temp.edit_repeat('76000000-0000-4000-8000-000000000016',5,'{"due_on":null}')$$,'clearing due date clears recurrence even for older client');
-- Check each day-based interval across a month boundary. Distinct operations
-- mirror three new tasks rather than mutating one recurrence series.
select is(pg_temp.day_repeat('76000000-0000-4000-8000-000000000030','76000000-0000-4000-8000-000000000031','76000000-0000-4000-8000-000000000032','{"repeat_rule":"daily"}'),'2028-02-29','daily uses calendar days including leap day');
select is(pg_temp.day_repeat('76000000-0000-4000-8000-000000000040','76000000-0000-4000-8000-000000000041','76000000-0000-4000-8000-000000000042','{"repeat_rule":"weekly"}'),'2028-03-06','weekly adds seven calendar days');
select is(pg_temp.day_repeat('76000000-0000-4000-8000-000000000050','76000000-0000-4000-8000-000000000051','76000000-0000-4000-8000-000000000052','{"repeat_rule":"custom","repeat_days":14}'),'2028-03-13','custom adds the chosen calendar days');
reset role;
select * from finish();
rollback;
