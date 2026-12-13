begin;
set local search_path=public,extensions,pg_catalog;
select plan(14);
insert into auth.users(id,email) values
 ('80000000-0000-4000-8000-000000000001','meal-backup-owner@test.talabat.local'),
 ('80000000-0000-4000-8000-000000000002','meal-backup-other@test.talabat.local');
create temp table meal_backup_fixture(home uuid, backup jsonb, preview text, other uuid, notices bigint);
insert into meal_backup_fixture default values;
grant select,update on meal_backup_fixture to authenticated;
create function pg_temp.preview() returns jsonb language sql as $$
 select public.restore_household_meal_backup(home,backup) from meal_backup_fixture
$$;
create function pg_temp.confirm() returns jsonb language sql as $$
 select public.restore_household_meal_backup(home,backup,preview) from meal_backup_fixture
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"80000000-0000-4000-8000-000000000002"}';
update meal_backup_fixture set other=public.create_household('Another home');
set local request.jwt.claims='{"sub":"80000000-0000-4000-8000-000000000001"}';
update meal_backup_fixture set home=public.create_household('Meal backup');
select public.apply_food_command(home,'80000000-0000-4000-8000-000000000010','entry.create',
 '{"id":"80000000-0000-4000-8000-000000000020","kind":"recipe","name":"Test meal recipe"}') from meal_backup_fixture;
select public.apply_food_command(home,'80000000-0000-4000-8000-000000000011','meal.schedule',
 '{"id":"80000000-0000-4000-8000-000000000030","entry_id":"80000000-0000-4000-8000-000000000020","meal_day":"2026-04-10","slot":"Dinner"}') from meal_backup_fixture;
select public.apply_food_command(home,'80000000-0000-4000-8000-000000000012','meal.cook',
 '{"id":"80000000-0000-4000-8000-000000000030"}') from meal_backup_fixture;
update meal_backup_fixture set backup=public.export_household_meal_backup(home);
select is((select backup->>'format' from meal_backup_fixture),'talabat-household-meals','exports a separate meal file');
select is(pg_temp.preview()->>'unchanged','1','unchanged meal is skipped');
select throws_ok($$select public.restore_household_meal_backup(home,jsonb_set(backup,'{meals,0,slot}','"Forged"')) from meal_backup_fixture$$,'22023','meal backup integrity check failed','rejects an altered meal archive');
set local request.jwt.claims='{"sub":"80000000-0000-4000-8000-000000000002"}';
select throws_ok($$select public.restore_household_meal_backup(other,backup) from meal_backup_fixture$$,'22023','invalid or wrong-household meal backup','rejects a different household');
select throws_ok($$select public.export_household_meal_backup(home) from meal_backup_fixture$$,'42501','meal backup owner required','denies export by unrelated account');
reset role;
set local request.jwt.claims='{"sub":"80000000-0000-4000-8000-000000000001"}';
update meal_backup_fixture set notices=(select count(*) from public.notifications);
delete from public.food_meals where id='80000000-0000-4000-8000-000000000030';
savepoint slot_collision;
insert into public.food_meals(id,household_id,entry_id,meal_day,slot)
select '80000000-0000-4000-8000-000000000031',home,'80000000-0000-4000-8000-000000000020','2026-04-10','Dinner' from meal_backup_fixture;
set local role authenticated;
set local request.jwt.claims='{"sub":"80000000-0000-4000-8000-000000000001"}';
select is(pg_temp.preview()->>'conflicts','1','different ID in same unique meal slot conflicts');
update meal_backup_fixture set preview=pg_temp.preview()->>'preview';
select throws_ok($$select pg_temp.confirm()$$,'22023','meal restore has conflicts or missing references','never overwrites an occupied slot');
rollback to savepoint slot_collision;
savepoint missing_recipe;
delete from public.food_entries where id='80000000-0000-4000-8000-000000000020';
set local role authenticated;
select is(pg_temp.preview()->>'unavailable','1','missing recipe blocks the import');
rollback to savepoint missing_recipe;
set local role authenticated;
update meal_backup_fixture set preview=pg_temp.preview()->>'preview';
select is(pg_temp.preview()->>'missing','1','preview reports the missing meal after recipe becomes available');
reset role;
select is((select count(*) from public.food_meals),0::bigint,'preview never inserts a meal');
set local role authenticated;
select is(pg_temp.confirm()->>'restored','1','confirmed restore inserts exactly one meal');
select is((select payload from public.food_changes order by id desc limit 1),(select backup #> '{meals,0}' from meal_backup_fixture),'syncs exact confirmed schedule and cooked state');
select throws_ok($$select pg_temp.confirm()$$,'40001','meal restore preview changed','rejects stale preview after success');
reset role;
select is((select count(*) from public.notifications),(select notices from meal_backup_fixture),'restore queues no retrospective notification');
select * from finish();
rollback;
