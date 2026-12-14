-- Run against the production migration chain WITHOUT local_grants.sql.
begin;
set local search_path=public,extensions,pg_catalog;
select plan(16);
insert into auth.users(id,email) values
 ('98110000-0000-4000-8000-000000000001','fresh-a@example.invalid'),
 ('98110000-0000-4000-8000-000000000002','fresh-b@example.invalid');
set local role authenticated;
set local request.jwt.claims='{"sub":"98110000-0000-4000-8000-000000000001"}';
select lives_ok($$select public.create_household('Fresh household')$$,'authenticated household creation uses only the RPC');
select lives_ok($$select m.household_id,m.role,h.name,h.currency,h.timezone,p.display_name from public.household_members m
 join public.households h on h.id=m.household_id join public.profiles p on p.id=m.user_id$$,'client can read member, household and profile fields');
select lives_ok($$select public.create_invitation(public.current_user_household_id())$$,'owner creates invite via RPC');
select is((select count(id) from public.household_invitations where household_id=public.current_user_household_id()),1::bigint,'owner can read invitation listing');
select throws_ok($$select code_hash from public.household_invitations$$,'42501',null,'invite hash cannot be read');
select lives_ok($$select muted_types,quiet_start,quiet_end,group_shopping from public.notification_preferences$$,'client can read notification preferences');
select throws_ok($$delete from public.device_tokens$$,'42501',null,'client cannot delete device tokens directly');
select throws_ok($$select value from public.worker_config$$,'42501',null,'client cannot read worker configuration');
set local request.jwt.claims='{"sub":"98110000-0000-4000-8000-000000000002"}';
select is((select count(*) from public.household_members),0::bigint,'other account cannot read household membership');
reset role;
set local role service_role;
select lives_ok($$select role from public.household_members where household_id is not null and user_id is not null$$,'worker can check recipient membership');
select lives_ok($$select muted_types,quiet_start,quiet_end from public.notification_preferences where household_id is not null and user_id is not null$$,'worker can read settings');
select lives_ok($$select timezone from public.households where id is not null$$,'worker can read timezone');
select lives_ok($$with t as (select id from public.device_tokens where household_id is not null and user_id is not null and token is not null and target_kind is not null) delete from public.device_tokens d using t where d.id=t.id$$,'worker can discard a bad token');
select throws_ok($$select value from public.worker_config$$,'42501',null,'worker cannot read the secret table directly');
select throws_ok($$select count(*) from public.notification_queue$$,'42501',null,'queue access stays behind checked worker RPCs');
reset role;
set local role anon;
select throws_ok($$select count(*) from public.household_members$$,'42501',null,'no anonymous direct access');
reset role;
select * from finish();
rollback;
