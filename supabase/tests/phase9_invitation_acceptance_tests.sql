begin;
set local search_path=public,extensions,pg_catalog;
select plan(9);
insert into auth.users(id,email) values
 ('99500000-0000-4000-8000-000000000001','invite-a@test.talabat.local'),
 ('99500000-0000-4000-8000-000000000002','invite-b@test.talabat.local'),
 ('99500000-0000-4000-8000-000000000003','invite-c@test.talabat.local'),
 ('99500000-0000-4000-8000-000000000004','invite-d@test.talabat.local');
create temp table invite_test(home uuid,code text,other_code text);
insert into invite_test default values;
grant select,update on invite_test to authenticated;
set local role authenticated;
set local request.jwt.claims='{"sub":"99500000-0000-4000-8000-000000000001"}';
update invite_test set home=public.create_household('Invite notifications');
update invite_test set code=public.create_invitation(home),other_code=public.create_invitation(home);
reset role;
insert into public.household_members(household_id,user_id,role) select home,'99500000-0000-4000-8000-000000000004','admin' from invite_test;
select is((select count(*) from public.notifications where type='invitation_accepted'),0::bigint,'creating a code does not broadcast');
set local role authenticated;
set local request.jwt.claims='{"sub":"99500000-0000-4000-8000-000000000002"}';
select is((select error from public.accept_invitation('INVALID8')), 'invalid_or_expired_code','invalid attempt fails quietly');
select is((select household_id from public.accept_invitation((select code from invite_test))),(select home from invite_test),'valid acceptance joins household');
select is((select count(*) from public.notifications where type='invitation_accepted'),0::bigint,'new member gets no self alert');
reset role;
select is((select user_id::text from public.notifications where type='invitation_accepted'), '99500000-0000-4000-8000-000000000001','only the invitation creator gets the acceptance alert');
select is((select data from public.notifications where type='invitation_accepted'),'{}'::jsonb,'notification cannot expose the code or member details');
insert into public.notification_preferences(household_id,user_id,muted_types)
 select home,'99500000-0000-4000-8000-000000000001','{invitation_accepted}' from invite_test;
set local role authenticated;
set local request.jwt.claims='{"sub":"99500000-0000-4000-8000-000000000003"}';
select is((select error from public.accept_invitation((select code from invite_test))), 'invalid_or_expired_code','used code cannot alert again');
select is((select household_id from public.accept_invitation((select other_code from invite_test))),(select home from invite_test),'mute does not affect accepting an invitation');
reset role;
select is((select count(*) from public.notifications where type='invitation_accepted'),1::bigint,'mute respected and no other recipients');
select * from finish();
rollback;
