begin;
set local search_path = public, extensions, pg_catalog;
select plan(49);

insert into auth.users(id,email) values
  ('57000000-0000-4000-8000-000000000001','inventory-owner@test.talabat.local'),
  ('57000000-0000-4000-8000-000000000002','inventory-member@test.talabat.local'),
  ('57000000-0000-4000-8000-000000000003','inventory-outsider@test.talabat.local');
create temporary table inv_test(key text primary key, id uuid);
grant select, insert on inv_test to authenticated;
set local role authenticated;
set local request.jwt.claims = '{"sub":"57000000-0000-4000-8000-000000000001"}';
insert into inv_test values ('home', public.create_household('Inventory test'));
reset role;
insert into public.household_members(household_id,user_id,role)
select id,'57000000-0000-4000-8000-000000000002','member' from inv_test where key='home';

-- Privilege and access gates
select ok(not has_function_privilege('authenticated','public.inventory_replay(uuid,uuid,text,jsonb)','EXECUTE'),
  'clients cannot call the replay helper');
select ok(not has_function_privilege('authenticated','public.inventory_emit(uuid,text,uuid,jsonb)','EXECUTE'),
  'clients cannot write the change feed directly');
set local role authenticated;
set local request.jwt.claims = '{"sub":"57000000-0000-4000-8000-000000000003"}';
select throws_ok(
  $$select public.upsert_inventory_item((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000010','{"name":"Milk"}')$$,
  '42501', null, 'outsiders cannot add inventory items');
select throws_ok(
  $$select * from public.inventory_stock((select id from inv_test where key='home'))$$,
  '42501', null, 'outsiders cannot read stock totals');
select throws_ok(
  $$insert into public.inventory_items(id,household_id,name)
     values ('57000000-0000-4000-8000-000000000020',(select id from inv_test where key='home'),'Direct')$$,
  '42501', null, 'direct table writes are blocked by row security');
set local request.jwt.claims = '{"sub":"57000000-0000-4000-8000-000000000001"}';

-- Item add, replay and validation
select lives_ok(
  $$insert into inv_test values ('milk', public.upsert_inventory_item((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000011','{"name":"Milk","category":"  Dairy ","unit":"liter"}'))$$,
  'a household member adds an inventory item');
select is((select category from public.inventory_stock((select id from inv_test where key='home')) where name='Milk'),
  'dairy', 'categories are trimmed and lowercased');
select is((select count(*)::int from public.inventory_changes where entity='item'),1,
  'the item add emits one change');
select is(public.upsert_inventory_item((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000011','{"name":"Milk","category":"  Dairy ","unit":"liter"}'),
  (select id from inv_test where key='milk'), 'a replayed add returns the original item');
select is((select count(*)::int from public.inventory_changes where entity='item'),1,
  'a replayed add writes nothing new');
select throws_ok(
  $$select public.upsert_inventory_item((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000011','{"name":"Yogurt"}')$$,
  '22023', null, 'an operation ID cannot be reused for a different request');
select throws_ok(
  $$select public.upsert_inventory_item((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000012','{"name":"  milk  "}')$$,
  '23505', null, 'item names are unique per household ignoring case and spaces');
select throws_ok(
  $$select public.upsert_inventory_item((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000013',jsonb_build_object('name',repeat('x',121)))$$,
  '22023', null, 'a name over 120 characters is rejected');

-- Batches: A expires in 2 days, B in 5, C expires tomorrow
select lives_ok(
  $$insert into inv_test values ('batch-a', public.add_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000021',jsonb_build_object('item_id',(select id from inv_test where key='milk'),
      'quantity','2','expires_on',(now() at time zone 'Asia/Dubai')::date + 2)))$$,
  'a batch with an expiry date is added');
select lives_ok(
  $$insert into inv_test values ('batch-b', public.add_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000022',jsonb_build_object('item_id',(select id from inv_test where key='milk'),
      'quantity','3','expires_on',(now() at time zone 'Asia/Dubai')::date + 5)))$$,
  'a second batch with a later expiry is added');
select lives_ok(
  $$insert into inv_test values ('batch-c', public.add_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000023',jsonb_build_object('item_id',(select id from inv_test where key='milk'),
      'quantity','1','expires_on',(now() at time zone 'Asia/Dubai')::date + 1)))$$,
  'the batch with the nearest expiry is recorded');
select throws_ok(
  $$select public.add_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000024',jsonb_build_object('item_id',(select id from inv_test where key='milk'),
      'quantity','1.2345'))$$,
  '22023', null, 'quantities with more than three decimals are rejected');
select throws_ok(
  $$select public.add_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000025',jsonb_build_object('item_id',(select id from inv_test where key='milk'),
      'quantity','0'))$$,
  '22023', null, 'zero quantity batches are rejected');
select ok((select total_quantity = 6 from public.inventory_stock((select id from inv_test where key='home'))
    where name='Milk'), 'stock totals sum every live batch');
select ok((select batch_count = 3 from public.inventory_stock((select id from inv_test where key='home'))
    where name='Milk'), 'stock counts the live batches');

-- Consumption: FEFO order, atomicity, replay
select lives_ok(
  $$select public.consume_inventory((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000031',(select id from inv_test where key='milk'),'1')$$,
  'consuming without a batch uses the earliest expiry first');
reset role;
select ok((select depleted_at is not null from public.inventory_batches
    where id=(select id from inv_test where key='batch-c')), 'the nearest expiry is used first and depleted');
set local role authenticated;
reset role;
select ok((select quantity = 2 from public.inventory_batches
    where id=(select id from inv_test where key='batch-a')), 'later batches stay untouched');
set local role authenticated;
select lives_ok(
  $$select public.consume_inventory((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000032',(select id from inv_test where key='milk'),'0.5')$$,
  'a partial consumption is recorded');
reset role;
select ok((select quantity = 1.5 from public.inventory_batches
    where id=(select id from inv_test where key='batch-a')), 'the partial amount leaves the rest in the batch');
set local role authenticated;
select lives_ok(
  $$select public.consume_inventory((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000033',(select id from inv_test where key='milk'),'1.5',
    (select id from inv_test where key='batch-a'))$$,
  'a specific batch can be consumed');
reset role;
select ok((select depleted_at is not null from public.inventory_batches
    where id=(select id from inv_test where key='batch-a')), 'a fully consumed batch is marked depleted');
set local role authenticated;
select throws_ok(
  $$select public.consume_inventory((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000034',(select id from inv_test where key='milk'),'99')$$,
  '22023', null, 'consuming more than the available stock is rejected');
select ok((select total_quantity = 3 from public.inventory_stock((select id from inv_test where key='home'))
    where name='Milk'), 'a rejected consumption changes nothing');
select lives_ok(
  $$select public.consume_inventory((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000035',(select id from inv_test where key='milk'),'1')$$,
  'consuming again skips the depleted batches');
select is(public.consume_inventory((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000035',(select id from inv_test where key='milk'),'1'),
  (select id from inv_test where key='milk'), 'a replayed consumption returns the original result');
select ok((select total_quantity = 2 from public.inventory_stock((select id from inv_test where key='home'))
    where name='Milk'), 'a replayed consumption never double-counts');

-- Discard and corrections
select lives_ok(
  $$insert into inv_test values ('batch-d', public.add_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000041',jsonb_build_object('item_id',(select id from inv_test where key='milk'),
      'quantity','0.75','expires_on',(now() at time zone 'Asia/Dubai')::date - 3)))$$,
  'an expired batch is added for disposal');
select lives_ok(
  $$select public.discard_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000042',(select id from inv_test where key='batch-d'),1,'Expired')$$,
  'an expired batch is discarded with a reason');
select is((select payload->>'discard_reason' from public.inventory_changes
    where record_id=(select id from inv_test where key='batch-d') order by id desc limit 1),
  'Expired', 'the discard reason is kept in the change feed');
select throws_ok(
  $$select public.discard_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000043',(select id from inv_test where key='batch-d'),2,'Again')$$,
  '22023', null, 'a depleted batch cannot be discarded again');
select lives_ok(
  $$select public.correct_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000044',(select id from inv_test where key='batch-b'),2,'0.5')$$,
  'a miscounted quantity is corrected');
select ok((select (payload->>'quantity')::numeric = 2.5
    and (payload->'before'->>'quantity')::numeric = 2
    from public.inventory_changes where record_id=(select id from inv_test where key='batch-b')
    order by id desc limit 1), 'the correction audit keeps before and after values');
select throws_ok(
  $$select public.correct_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000045',(select id from inv_test where key='batch-d'),2,'1')$$,
  '22023', null, 'a depleted batch cannot be corrected');

-- Expiring view: E expired 2 days ago and stays in stock; B expires in 5
select lives_ok(
  $$insert into inv_test values ('batch-e', public.add_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000051',jsonb_build_object('item_id',(select id from inv_test where key='milk'),
      'quantity','0.5','expires_on',(now() at time zone 'Asia/Dubai')::date - 2)))$$,
  'an expired batch that is still in stock is added');
select results_eq(
  $$select days_left from public.inventory_expiring((select id from inv_test where key='home'), 7)
      order by expires_on$$,
  $$values (-2::int), (5::int)$$,
  'the expiring view lists batches due within a week, expired ones first');
select throws_ok(
  $$select * from public.inventory_expiring((select id from inv_test where key='home'), 366)$$,
  '22023', null, 'expiry windows over a year are rejected');

select throws_ok(
  $$select public.consume_inventory((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000052',(select id from inv_test where key='milk'),'0.25',
    (select id from inv_test where key='batch-e'))$$,
  '22023', null, 'expired stock cannot be recorded as consumed');
select throws_ok(
  $$select public.correct_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000053',(select id from inv_test where key='batch-b'),2,'0.50')$$,
  '40001', null, 'a stale correction cannot overwrite a newer change');
select lives_ok(
  $$select public.correct_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000054',(select id from inv_test where key='batch-b'),3,p_clear_expiry=>true)$$,
  'an expiry-only correction can clear the date without changing the quantity');
reset role;
select ok(not exists (select 1 from public.inventory_batches b
  where b.quantity is distinct from (select sum(t.quantity_delta) from public.inventory_transactions t
    where t.batch_id=b.id)), 'every cached batch quantity matches its movement ledger');
set local role authenticated;

select throws_ok(
  $$select public.discard_inventory_batch((select id from inv_test where key='home'),
    '57000000-0000-4000-8000-000000000055',(select id from inv_test where key='batch-b'),3)$$,
  '40001', null, 'a stale discard cannot remove newly changed stock');

-- Change feed visibility
set local request.jwt.claims = '{"sub":"57000000-0000-4000-8000-000000000002"}';
select ok((select count(*) > 0 from public.inventory_changes),
  'household members read the inventory change feed');
set local request.jwt.claims = '{"sub":"57000000-0000-4000-8000-000000000003"}';
select is((select count(*)::int from public.inventory_changes),0,
  'nonmembers see no inventory change feed rows');
reset role;
select finish();
rollback;
