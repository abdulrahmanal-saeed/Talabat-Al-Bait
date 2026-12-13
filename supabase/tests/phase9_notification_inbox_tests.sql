begin;
set local search_path=public,extensions,pg_catalog;
select plan(17);
insert into auth.users(id,email) values
 ('92000000-0000-4000-8000-000000000001','inbox-owner@test.talabat.local'),
 ('92000000-0000-4000-8000-000000000002','inbox-other@test.talabat.local');
create temp table inbox_fixture(home uuid, other uuid);
insert into inbox_fixture default values;
grant select,update on inbox_fixture to authenticated;
set local role authenticated;
set local request.jwt.claims='{"sub":"92000000-0000-4000-8000-000000000001"}';
update inbox_fixture set home=public.create_household('Inbox home');
set local request.jwt.claims='{"sub":"92000000-0000-4000-8000-000000000002"}';
update inbox_fixture set other=public.create_household('Inbox other home');
reset role;
insert into public.notifications(id,household_id,user_id,type,title,body,created_at)
select x.id,case when x.other_home then f.other else f.home end,x.actor,'meal_planned','Private title','Private body',date '2026-12-12'
from inbox_fixture f cross join (values
 ('92000000-0000-4000-8000-000000000010'::uuid,'92000000-0000-4000-8000-000000000001'::uuid,false),
 ('92000000-0000-4000-8000-000000000011'::uuid,'92000000-0000-4000-8000-000000000001'::uuid,false),
 ('92000000-0000-4000-8000-000000000012'::uuid,'92000000-0000-4000-8000-000000000002'::uuid,false),
 ('92000000-0000-4000-8000-000000000013'::uuid,'92000000-0000-4000-8000-000000000001'::uuid,true)
) x(id,actor,other_home);
set local role authenticated;
set local request.jwt.claims='{"sub":"92000000-0000-4000-8000-000000000001"}';
select is(public.notification_unread_count(home),2::bigint,'badge counts this recipient and household only') from inbox_fixture;
select is((select count(*) from public.notifications),2::bigint,'direct RLS also hides former household history');
select is((select id from public.notification_inbox(home,null,null,1)), '92000000-0000-4000-8000-000000000011'::uuid,'page sorts by id for ties') from inbox_fixture;
select is((select id from public.notification_inbox(home,'2026-12-12','92000000-0000-4000-8000-000000000011',1)), '92000000-0000-4000-8000-000000000010'::uuid,'cursor does not duplicate equal-time rows') from inbox_fixture;
select ok((select not (to_jsonb(n) ? 'title') and not (to_jsonb(n) ? 'body') from public.notification_inbox(home,null,null,1) n),'inbox requires no arbitrary message text') from inbox_fixture;
select throws_ok($$select * from public.notification_inbox((select other from inbox_fixture))$$,'42501',null,'different household inbox denied');
select throws_ok($$select public.mark_notification_inbox_read((select other from inbox_fixture))$$,'42501',null,'different household mark all denied');
select is((select kind from public.notification_inbox_entry(home,'92000000-0000-4000-8000-000000000011')),'meal_planned','can resolve a current recipient notice') from inbox_fixture;
select is((select count(*) from public.notification_inbox_entry(home,'92000000-0000-4000-8000-000000000012')),0::bigint,'cannot resolve another recipient notice in same household') from inbox_fixture;
select is((select count(*) from public.notification_inbox_entry(home,'92000000-0000-4000-8000-000000000013')),0::bigint,'cannot resolve former household notice') from inbox_fixture;
select throws_ok($$select * from public.notification_inbox_entry((select other from inbox_fixture),'92000000-0000-4000-8000-000000000013')$$,'42501',null,'cannot switch lookup to another household');
select is(public.mark_notification_inbox_read(home,'92000000-0000-4000-8000-000000000012'),0::bigint,'cannot mark another recipient row') from inbox_fixture;
select is(public.mark_notification_inbox_read(home,'92000000-0000-4000-8000-000000000010'),1::bigint,'can mark one row') from inbox_fixture;
select is(public.mark_notification_inbox_read(home),1::bigint,'mark all only touches this recipient unread rows') from inbox_fixture;
select is(public.notification_unread_count(home),0::bigint,'badge becomes zero after update') from inbox_fixture;
select throws_ok($$update public.notifications set read_at=null$$,'42501',null,'client cannot reset or directly edit read state');
reset role;
select is((select count(*) from public.notifications where read_at is null),2::bigint,'other recipients and households have not changed');
select * from finish();
rollback;
