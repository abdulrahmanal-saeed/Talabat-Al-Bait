begin;
set local search_path=public,extensions,pg_catalog;
select plan(8);
insert into auth.users(id,email) values
 ('71000000-0000-4000-8000-000000000001','locations-owner@test.talabat.local'),
 ('71000000-0000-4000-8000-000000000002','locations-outsider@test.talabat.local');
create temp table location_fixture (home uuid);
grant insert, select on location_fixture to authenticated;
set local role authenticated;
set local request.jwt.claims='{"sub":"71000000-0000-4000-8000-000000000001"}';
insert into location_fixture select public.create_household('Location test');
select lives_ok($$select public.upsert_inventory_item(home, '71000000-0000-4000-8000-000000000010',
  '{"id":"71000000-0000-4000-8000-000000000003","name":"Rice","unit":"kg","storage_place":"custom","custom_place":" Lower shelf ","stock_note":" Spare bag "}') from location_fixture$$, 'custom place and note saved');
select is((select payload->>'custom_place' from public.inventory_changes order by id desc limit 1), 'Lower shelf', 'place synced and trimmed');
select is((select payload->>'stock_note' from public.inventory_changes order by id desc limit 1), 'Spare bag', 'note synced and trimmed');
select throws_ok($$select public.upsert_inventory_item(home, '71000000-0000-4000-8000-000000000011',
  '{"name":"Milk","storage_place":"custom"}') from location_fixture$$, '22023', 'invalid inventory storage or note', 'custom place requires a name');
select lives_ok($$select public.upsert_inventory_item(home, '71000000-0000-4000-8000-000000000012',
  '{"id":"71000000-0000-4000-8000-000000000003","name":"Rice","unit":"kg","low_stock_threshold":"1"}') from location_fixture$$, 'older update does not need place fields');
select is((select payload->>'custom_place' from public.inventory_changes order by id desc limit 1), 'Lower shelf', 'omitted place preserved');
select lives_ok($$select public.upsert_inventory_item(home, '71000000-0000-4000-8000-000000000013',
  '{"id":"71000000-0000-4000-8000-000000000003","name":"Rice","unit":"kg","storage_place":"pantry","stock_note":null}') from location_fixture$$, 'can switch to a built-in location and clear note');
set local request.jwt.claims='{"sub":"71000000-0000-4000-8000-000000000002"}';
select is((select count(*) from public.inventory_changes), 0::bigint, 'outsider cannot see shared inventory metadata');
reset role;
select * from finish();
rollback;
