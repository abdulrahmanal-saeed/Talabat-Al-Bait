begin;
set local search_path=public,extensions,pg_catalog;
select plan(11);
insert into auth.users(id,email) values
 ('79000000-0000-4000-8000-000000000001','food-backup-owner@test.talabat.local'),
 ('79000000-0000-4000-8000-000000000002','food-backup-other@test.talabat.local');
create temp table food_backup_fixture(home uuid, backup jsonb, preview text, other uuid);
insert into food_backup_fixture default values;
grant select,update on food_backup_fixture to authenticated;
create function pg_temp.preview() returns jsonb language sql as $$
 select public.restore_household_food_backup(home,backup) from food_backup_fixture
$$;
create function pg_temp.commit_recovery() returns jsonb language sql as $$
 select public.restore_household_food_backup(home,backup,preview) from food_backup_fixture
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"79000000-0000-4000-8000-000000000002"}';
update food_backup_fixture set other=public.create_household('Another home');
set local request.jwt.claims='{"sub":"79000000-0000-4000-8000-000000000001"}';
update food_backup_fixture set home=public.create_household('Food backup');
select public.apply_food_command(home,'79000000-0000-4000-8000-000000000010','entry.create',
 '{"id":"79000000-0000-4000-8000-000000000020","kind":"recipe","name":"Test recipe","ingredients":[{"name":"Rice","amount":25000,"unit":"g"}]}') from food_backup_fixture;
update food_backup_fixture set backup=public.export_household_food_backup(home);
select is((select backup->>'format' from food_backup_fixture),'talabat-household-food','exports recipe and idea file');
select is(pg_temp.preview()->>'unchanged','1','unchanged recipe is skipped');
select throws_ok($$select public.restore_household_food_backup(home,jsonb_set(backup,'{entries,0,name}','"Forged"')) from food_backup_fixture$$,'22023','recipe backup integrity check failed','rejects altered archive');
set local request.jwt.claims='{"sub":"79000000-0000-4000-8000-000000000002"}';
select throws_ok($$select public.restore_household_food_backup(other,backup) from food_backup_fixture$$,'22023','invalid or wrong-household recipe backup','rejects wrong house');
select throws_ok($$select public.export_household_food_backup(home) from food_backup_fixture$$,'42501','recipe backup owner required','does not disclose meals or recipes to other owner');
reset role;
delete from public.food_entries where id='79000000-0000-4000-8000-000000000020';
set local role authenticated;
set local request.jwt.claims='{"sub":"79000000-0000-4000-8000-000000000001"}';
savepoint occupied_recipe;
set local request.jwt.claims='{"sub":"79000000-0000-4000-8000-000000000002"}';
select public.apply_food_command(other,'79000000-0000-4000-8000-000000000011','entry.create',
 '{"id":"79000000-0000-4000-8000-000000000020","kind":"idea","name":"Separate home entry"}') from food_backup_fixture;
set local request.jwt.claims='{"sub":"79000000-0000-4000-8000-000000000001"}';
select is(pg_temp.preview()-'preview',
 '{"missing":0,"unchanged":0,"conflicts":1,"unavailable":0,"restored":0}'::jsonb,
 'occupied recipe ID returns generic conflict counts without unrelated data');
update food_backup_fixture set preview=pg_temp.preview()->>'preview';
select throws_ok($$select pg_temp.commit_recovery()$$,'22023','recipe restore has conflicts or missing references','occupied recipe ID cannot overwrite');
rollback to savepoint occupied_recipe;
update food_backup_fixture set preview=pg_temp.preview()->>'preview';
select is(pg_temp.preview()->>'missing','1','preview reports missing record');
select is(pg_temp.commit_recovery()->>'restored','1','confirmed restore inserts one entry');
select is((select payload #>> '{ingredients,0,amount}' from public.food_changes order by id desc limit 1),'25000','confirmed restore syncs exact ingredient quantity');
select throws_ok($$select pg_temp.commit_recovery()$$,'40001','recipe restore preview changed','stale preview cannot restore again');
reset role;
select * from finish();
rollback;
