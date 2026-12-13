begin;
set local search_path=public,extensions,pg_catalog;
select plan(12);
insert into auth.users(id,email) values
 ('59000000-0000-4000-8000-000000000001','offer-owner@test.talabat.local'),
 ('59000000-0000-4000-8000-000000000002','offer-outsider@test.talabat.local');
create temp table offer_home(id uuid);
grant select,insert on offer_home to authenticated;
create function pg_temp.save(op uuid, extras jsonb default '{}') returns uuid language sql as $$
 select public.save_manual_offer((select id from pg_temp.offer_home),op,
   '{"product_name":"Sample rice","store":"Sample store","currency":"AED","offer_price":"12.50","original_price":"15.25"}'::jsonb || extras)
$$;
set local role authenticated;
set local request.jwt.claims='{"sub":"59000000-0000-4000-8000-000000000001"}';
insert into offer_home values(public.create_household('Offers test'));
select lives_ok($$select pg_temp.save('59000000-0000-4000-8000-000000000011','{"source_link":"https://store.example/offer","notes":"manual"}')$$,'a member can save a manual offer with an optional link');
select is(pg_temp.save('59000000-0000-4000-8000-000000000011','{"source_link":"https://store.example/offer","notes":"manual"}'),
 '59000000-0000-4000-8000-000000000011'::uuid,'same operation returns the existing offer');
select results_eq($$select offer_minor, original_minor-offer_minor, state from public.read_manual_offers((select id from offer_home))$$,
 $$values (1250::bigint,275::bigint,'saved'::text)$$,'prices and savings use exact minor units');
select throws_ok($$select pg_temp.save('59000000-0000-4000-8000-000000000011','{"offer_price":"13"}')$$,
 '22023',null,'operation cannot be repurposed');
select throws_ok($$select pg_temp.save('59000000-0000-4000-8000-000000000012','{"source_link":"javascript:test"}')$$,
 '22023',null,'source link rejects non-web schemes');
select throws_ok($$select pg_temp.save('59000000-0000-4000-8000-000000000013','{"original_price":"11"}')$$,
 '23514',null,'original price cannot be below offer price');
select throws_ok($$select pg_temp.save('59000000-0000-4000-8000-000000000014','{"starts_on":"2099-01-02","expires_on":"2099-01-01"}')$$,
 '23514',null,'end date cannot precede start date');
select pg_temp.save('59000000-0000-4000-8000-000000000015',
 jsonb_build_object('expires_on',(now() at time zone 'Asia/Dubai')::date-1));
select pg_temp.save('59000000-0000-4000-8000-000000000016',
 jsonb_build_object('starts_on',(now() at time zone 'Asia/Dubai')::date+1));
select pg_temp.save('59000000-0000-4000-8000-000000000017',
 jsonb_build_object('expires_on',(now() at time zone 'Asia/Dubai')::date));
select is((select count(*) from public.read_manual_offers((select id from offer_home))),3::bigint,'archive excludes old offers but leaves today visible');
select is((select state from public.read_manual_offers((select id from offer_home),true)),'expired','prior-day offer is available in archive');
select is((select count(*) from public.read_manual_offers((select id from offer_home)) where state='upcoming'),1::bigint,'future offers are explicitly upcoming');
select throws_ok($$select count(*) from public.household_offers$$,'42501',null,'direct access is denied');
set local request.jwt.claims='{"sub":"59000000-0000-4000-8000-000000000002"}';
select throws_ok($$select * from public.read_manual_offers((select id from offer_home))$$,'42501',null,'outsider cannot read offers');
reset role;
select finish();
rollback;
