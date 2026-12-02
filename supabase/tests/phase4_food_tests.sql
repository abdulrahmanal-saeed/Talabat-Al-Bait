begin;
set local search_path = public, extensions, pg_catalog;
select plan(22);

create schema tests;
grant usage on schema tests to authenticated, anon;

create function tests.denied(p_sql text, p_state text)
returns boolean language plpgsql as $$
begin
  execute p_sql;
  return false;
exception when others then
  return sqlstate = p_state;
end;
$$;

insert into auth.users (id, email) values
  ('40000000-0000-4000-8000-000000000001', 'food-owner@test.talabat.local'),
  ('40000000-0000-4000-8000-000000000002', 'food-member@test.talabat.local'),
  ('40000000-0000-4000-8000-000000000003', 'food-outsider@test.talabat.local');

create temporary table fixture (household uuid, invitation text);
grant select, insert, update on fixture to authenticated;
set local role authenticated;
set local request.jwt.claims = '{"sub":"40000000-0000-4000-8000-000000000001"}';
insert into fixture(household) values (public.create_household('Food test'));
update fixture set invitation = public.create_invitation(household);
set local request.jwt.claims = '{"sub":"40000000-0000-4000-8000-000000000002"}';
select public.accept_invitation((select invitation from fixture));
set local request.jwt.claims = '{"sub":"40000000-0000-4000-8000-000000000003"}';
select public.create_household('Other food test');

set local request.jwt.claims = '{"sub":"40000000-0000-4000-8000-000000000001"}';
select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000010','entry.create',
  '{"id":"40000000-0000-4000-8000-000000000011","name":"Rice","kind":"idea"}');
select is((select payload->>'name' from public.food_changes where entity = 'entry'),
  'Rice', 'a name-only idea generates a household change');
select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000010','entry.create',
  '{"id":"40000000-0000-4000-8000-000000000011","name":"Ignored replay","kind":"idea"}');
select is((select count(*)::int from public.food_changes), 1,
  'lost acknowledgement does not duplicate or replace the idea');

set local request.jwt.claims = '{"sub":"40000000-0000-4000-8000-000000000002"}';
select is((select count(*)::int from public.food_changes), 1,
  'member sees the same household feed');
select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000012','entry.update',
  '{"id":"40000000-0000-4000-8000-000000000011","category":"Dinner","created_by":null}');
select is((select payload->>'created_by' from public.food_changes order by id desc limit 1),
  '40000000-0000-4000-8000-000000000001', 'shared edits preserve original attribution');
select is((select payload->>'name' from public.food_changes order by id desc limit 1),
  'Rice', 'updating a category preserves other idea fields');
select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000013','preference.set',
  '{"id":"40000000-0000-4000-8000-000000000011","field":"favorite","value":true}');
select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000014','preference.set',
  '{"id":"40000000-0000-4000-8000-000000000011","field":"voted","value":true,"user_id":"40000000-0000-4000-8000-000000000001"}');
select is((select payload->>'user_id' from public.food_changes order by id desc limit 1),
  '40000000-0000-4000-8000-000000000002', 'a vote always belongs to the caller');
select ok((select (payload->>'favorite')::boolean and (payload->>'voted')::boolean
  from public.food_changes order by id desc limit 1), 'voting preserves the favorite flag');

select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000021','entry.create',
  '{"id":"40000000-0000-4000-8000-000000000022","name":"Rice bowl","kind":"recipe","ingredients":[{"name":"Rice","amount":15000,"unit":"g"}],"steps":"Simmer","servings":2}');
select is((select payload#>>'{ingredients,0,amount}' from public.food_changes order by id desc limit 1),
  '15000', 'recipe stores integer ingredient quantities');
select ok(tests.denied($q$select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000023','entry.update',
  '{"id":"40000000-0000-4000-8000-000000000022","ingredients":[{"name":"Rice","amount":-1,"unit":"g"}]}')$q$, '23514'),
  'invalid ingredient fails its constraint');

select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000031','meal.schedule',
  '{"id":"40000000-0000-4000-8000-000000000032","entry_id":"40000000-0000-4000-8000-000000000022","meal_day":"2026-12-03","slot":"dinner"}');
select is((select payload->>'meal_day' from public.food_changes order by id desc limit 1),
  '2026-12-03', 'a planned meal preserves its calendar date');
select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000031','meal.schedule',
  '{"id":"40000000-0000-4000-8000-000000000032","entry_id":"40000000-0000-4000-8000-000000000022","meal_day":"2026-12-03","slot":"dinner"}');
select is((select count(*)::int from public.food_changes where entity = 'meal'), 1,
  'replay neither duplicates the meal nor produces another change');
select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000038','meal.schedule',
  '{"id":"40000000-0000-4000-8000-000000000039","entry_id":"40000000-0000-4000-8000-000000000022","meal_day":"2026-12-03","slot":"dinner"}');
select is((select count(*)::int from public.food_changes where entity = 'meal'), 1,
  'another schedule for the same entry, day and slot does not duplicate it');
select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000033','meal.cook',
  '{"id":"40000000-0000-4000-8000-000000000032"}');
select ok((select payload->>'cooked_at' is not null from public.food_changes order by id desc limit 1),
  'cooking a meal records it in history');
select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000034','meal.remove',
  '{"id":"40000000-0000-4000-8000-000000000032"}');
select is((select count(*)::int from public.food_changes where entity = 'meal'), 2,
  'removing a cooked meal preserves the history entry');

select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000035','meal.schedule',
  '{"id":"40000000-0000-4000-8000-000000000036","entry_id":"40000000-0000-4000-8000-000000000011","meal_day":"2026-12-04","slot":"late dinner"}');
select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000037','meal.remove',
  '{"id":"40000000-0000-4000-8000-000000000036"}');
select ok((select payload is null from public.food_changes order by id desc limit 1),
  'removing a planned meal produces a tombstone');
select is((select count(*)::int from public.food_changes
  where id > (select min(id) from public.food_changes)), 8, 'cursor returns later events');
select ok(tests.denied('select * from public.food_operations', '42501'),
  'clients cannot read the private operation ledger');
select ok(tests.denied('delete from public.food_changes', '42501'),
  'members cannot mutate the change feed');

set local request.jwt.claims = '{"sub":"40000000-0000-4000-8000-000000000003"}';
select is((select count(*)::int from public.food_changes), 0,
  'an outside household cannot read the first household feed');
select ok(tests.denied($q$select public.apply_food_command((select household from fixture),
  '40000000-0000-4000-8000-000000000041','entry.update',
  '{"id":"40000000-0000-4000-8000-000000000011","name":"Wrong household"}')$q$, '42501'),
  'an outsider cannot modify another household');
select ok(tests.denied($q$select public.apply_food_command(public.current_user_household_id(),
  '40000000-0000-4000-8000-000000000042','meal.schedule',
  '{"id":"40000000-0000-4000-8000-000000000043","entry_id":"40000000-0000-4000-8000-000000000011","meal_day":"2026-12-03","slot":"dinner"}')$q$, '23503'),
  'a planned meal cannot reference an entry from another household');

reset role;
select is((select count(*)::int from public.notifications
  where type = 'meal_planned' and dedupe_key = 'meal-planned:40000000-0000-4000-8000-000000000032'), 1,
  'only one meal notification was queued despite retrying');
select * from finish();
rollback;
