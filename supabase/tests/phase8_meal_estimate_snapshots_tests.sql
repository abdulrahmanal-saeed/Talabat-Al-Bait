begin;
set local jit=off;
set local search_path=public,extensions,pg_catalog;
select plan(17);
insert into auth.users(id,email) values
 ('8c000000-0000-4000-8000-000000000001','meal-estimate-owner@test.talabat.local'),
 ('8c000000-0000-4000-8000-000000000002','meal-estimate-other@test.talabat.local');
create temp table estimate_fixture(home uuid, recipe uuid, meal uuid, product uuid, day date, archive jsonb, preview text);
insert into estimate_fixture(recipe,meal,product,day) values
 ('8c000000-0000-4000-8000-000000000020','8c000000-0000-4000-8000-000000000030','8c000000-0000-4000-8000-000000000040',(statement_timestamp() at time zone 'Asia/Dubai')::date);
grant select,update on estimate_fixture to authenticated;
create function pg_temp.save(p_op uuid,p_expected bigint,p_shift int default 0,p_meal uuid default null,p_source_day_offset int default 0)
returns int language sql as $$
  select public.record_meal_estimate_snapshot(home,coalesce(p_meal,meal),p_op,array[product],p_expected,day+p_shift,
    jsonb_build_array(jsonb_build_object('unit','g','required_milli','500000','missing_milli','400000',
      'receipt','8c000000-0000-4000-8000-000000000041','line',1,'date',day-1+p_source_day_offset,'minor',400))) from estimate_fixture
$$;
create function pg_temp.history() returns bigint language sql as $$
  select r.total_minor from estimate_fixture f cross join lateral
    public.monthly_meal_estimate_snapshots(f.home,date_trunc('month',f.day)::date,'AED') r
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"8c000000-0000-4000-8000-000000000001"}';
update estimate_fixture set home=public.create_household('Estimate test');
insert into public.products(id,household_id,name,created_by) select product,home,'Test rice',auth.uid() from estimate_fixture;
select public.apply_food_command(home,'8c000000-0000-4000-8000-000000000010','entry.create',
 jsonb_build_object('id',recipe,'kind','recipe','name','Rice','ingredients',jsonb_build_array(jsonb_build_object('name','Rice','unit','kg','amount',50)))) from estimate_fixture;
select public.apply_food_command(home,'8c000000-0000-4000-8000-000000000011','meal.schedule',
 jsonb_build_object('id',meal,'entry_id',recipe,'meal_day',day,'slot','Dinner')) from estimate_fixture;
select public.reconcile_purchase(home,'8c000000-0000-4000-8000-000000000012','8c000000-0000-4000-8000-000000000012',
 jsonb_build_object('amount','10.00','label','Rice','currency','AED','purchased_on',day-1),
 jsonb_build_object('id','8c000000-0000-4000-8000-000000000041','items',jsonb_build_array(jsonb_build_object('name','Rice','quantity','1','line_total','10.00',
 'price_product',product,'price_package_size','1','price_package_unit','kg')))) from estimate_fixture;
reset role;
insert into public.inventory_items(household_id,id,name,unit) select home,'8c000000-0000-4000-8000-000000000048','Rice','kg' from estimate_fixture;
insert into public.inventory_batches(household_id,id,item_id,quantity,expires_on)
select home,'8c000000-0000-4000-8000-000000000049','8c000000-0000-4000-8000-000000000048',0.1,day+1 from estimate_fixture;
set local role authenticated;
select is(pg_temp.history(),null,'no saved estimate is not zero');
select throws_ok($$select pg_temp.save('8c000000-0000-4000-8000-000000000050',401)$$,'40001','meal estimate changed','wrong supplied amount is not saved');
select throws_ok($$select pg_temp.save('8c000000-0000-4000-8000-000000000050',400,-1)$$,'40001','meal estimate changed','stale displayed household date is rejected');
select throws_ok($$select pg_temp.save('8c000000-0000-4000-8000-000000000050',400,0,'8c000000-0000-4000-8000-000000000099')$$,'22023',null,'confirmed planned meal required');
select throws_ok($$select pg_temp.save('8c000000-0000-4000-8000-000000000050',400,0,null,1)$$,'40001','meal estimate changed','a changed price source is not silently accepted');
select is(pg_temp.save('8c000000-0000-4000-8000-000000000050',400),1,'confirmed 0.4 kg shortage is prorated using paid receipts');
select is(pg_temp.save('8c000000-0000-4000-8000-000000000050',400),1,'same operation returns same revision');
select is(pg_temp.history(),400::bigint,'report lists server-calculated amount');
update estimate_fixture set archive=public.export_household_meal_backup(home),preview=null;
select is((select archive#>>'{estimates,0,source_lines,0,receipt}' from estimate_fixture),'8c000000-0000-4000-8000-000000000041','signed backup preserves price source');
select is((select archive#>>'{estimates,0,total_minor}' from estimate_fixture),'400','backup keeps exact saved amount');
select is((select public.restore_household_meal_backup(home,archive)->>'unchanged' from estimate_fixture),'1','identical meal and estimate history is skipped');
select is(pg_temp.save('8c000000-0000-4000-8000-000000000051',400),2,'explicit later save makes another revision');
select is((select public.restore_household_meal_backup(home,archive)->>'conflicts' from estimate_fixture),'1','older backup does not append into live meal history');
update estimate_fixture set archive=public.export_household_meal_backup(home),preview=null;
set local request.jwt.claims='{"sub":"8c000000-0000-4000-8000-000000000002"}';
select throws_ok($$select pg_temp.save('8c000000-0000-4000-8000-000000000052',400)$$,'42501',null,'outsider cannot save');
select throws_ok($$select pg_temp.history()$$,'42501',null,'outsider cannot read');
reset role;
delete from public.food_meals where household_id=(select home from estimate_fixture);
set local role authenticated;
set local request.jwt.claims='{"sub":"8c000000-0000-4000-8000-000000000001"}';
update estimate_fixture set preview=public.restore_household_meal_backup(home,archive)->>'preview';
select public.restore_household_meal_backup(home,archive,preview) from estimate_fixture;
select is(pg_temp.history(),400::bigint,'restore recovers estimate on the same household');
reset role;
select is((select count(*) from public.food_changes where payload ? 'estimate_revision'),0::bigint,'snapshot never emits a partial meal projection');
select * from finish();
rollback;
