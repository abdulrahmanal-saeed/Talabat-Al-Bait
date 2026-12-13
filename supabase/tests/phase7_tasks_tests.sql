begin;
set local search_path=public,extensions,pg_catalog;
select plan(16);
insert into auth.users(id,email) values
 ('73000000-0000-4000-8000-000000000001','task-owner@test.talabat.local'),
 ('73000000-0000-4000-8000-000000000002','task-member@test.talabat.local');
create temp table task_fixture(household uuid);
grant select,insert on task_fixture to authenticated;
create function pg_temp.apply(op uuid, task uuid, action text, title text default null, revision int default null)
returns uuid language sql as $$ select public.apply_household_task(household,op,task,action,title,revision) from task_fixture $$;
set local role authenticated;
set local request.jwt.claims='{"sub":"73000000-0000-4000-8000-000000000001"}';
insert into task_fixture select public.create_household('Tasks test');
select throws_ok($$select pg_temp.apply('73000000-0000-4000-8000-000000000011','73000000-0000-4000-8000-000000000021','create','   ')$$,'22023',null,'empty title rejected');
select lives_ok($$select pg_temp.apply('73000000-0000-4000-8000-000000000011','73000000-0000-4000-8000-000000000021','create',' Water plants ')$$,'title alone creates a task');
select lives_ok($$select pg_temp.apply('73000000-0000-4000-8000-000000000011','73000000-0000-4000-8000-000000000021','create',' Water plants ')$$,'same operation replays');
select is((select count(*) from public.household_task_changes),1::bigint,'retry creates no redundant change');
select is((select payload->>'title' from public.household_task_changes),'Water plants','title trimmed');
select throws_ok($$select pg_temp.apply('73000000-0000-4000-8000-000000000011','73000000-0000-4000-8000-000000000021','create','Other task')$$,'22023',null,'changed retry rejected');
select lives_ok($$select pg_temp.apply('73000000-0000-4000-8000-000000000012','73000000-0000-4000-8000-000000000022','create','Water plants')$$,'same title can be a different task');
select throws_ok($$select * from public.household_tasks$$,'42501',null,'tables do not expose direct task reads');
reset role;
insert into public.household_members(household_id,user_id,role)
 select household,'73000000-0000-4000-8000-000000000002','member' from task_fixture;
set local role authenticated;
set local request.jwt.claims='{"sub":"73000000-0000-4000-8000-000000000002"}';
select lives_ok($$select pg_temp.apply('73000000-0000-4000-8000-000000000013','73000000-0000-4000-8000-000000000021','complete',null,1)$$,'second member completes');
select is((select payload->>'completed_by' from public.household_task_changes where kind='complete'),'73000000-0000-4000-8000-000000000002','completion actor recorded');
select throws_ok($$select pg_temp.apply('73000000-0000-4000-8000-000000000014','73000000-0000-4000-8000-000000000021','reopen',null,1)$$,'40001',null,'stale revision cannot overwrite completion');
select lives_ok($$select pg_temp.apply('73000000-0000-4000-8000-000000000014','73000000-0000-4000-8000-000000000021','reopen',null,2)$$,'latest revision reopens');
select is((select string_agg(h.kind, ',' order by ord) from task_fixture f,
 lateral public.household_task_history(f.household,'73000000-0000-4000-8000-000000000021') with ordinality h(kind,recorded_at,actor_id,ord)),
 'reopen,complete','history is newest first and contains only transitions');
select is((select h.actor_id from task_fixture f, lateral public.household_task_history(f.household,'73000000-0000-4000-8000-000000000021') h where h.kind='complete'),
 '73000000-0000-4000-8000-000000000002'::uuid,'history retains completion actor after reopen');
reset role;
delete from public.household_members where user_id='73000000-0000-4000-8000-000000000002';
set local role authenticated;
select results_eq($$select (select count(*) from public.household_task_changes), public.is_household_member(household) from task_fixture$$,$$select 0::bigint,false$$,'removed member has no feed visibility');
select throws_ok($$select h.kind from task_fixture f, lateral public.household_task_history(f.household,'73000000-0000-4000-8000-000000000021') h$$,'42501',null,'removed member cannot read task history');
reset role;
select * from finish();
rollback;
