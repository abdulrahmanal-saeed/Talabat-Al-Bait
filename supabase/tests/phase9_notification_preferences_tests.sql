begin;
set local search_path=public,extensions,pg_catalog;
select plan(10);
insert into auth.users(id,email) values
 ('94000000-0000-4000-8000-000000000001','prefs-a@test.talabat.local'),
 ('94000000-0000-4000-8000-000000000002','prefs-b@test.talabat.local');
create temp table prefs_scope(a uuid,rev timestamptz);
insert into prefs_scope default values;
grant select,update on prefs_scope to authenticated;
set local role authenticated;
set local request.jwt.claims='{"sub":"94000000-0000-4000-8000-000000000001"}';
update prefs_scope set a=public.create_household('Preferences home');
select lives_ok($$select public.save_notification_preferences((select a from prefs_scope),auth.uid(),null,array['budget_threshold'],'22:00','07:00')$$,'save category mute and overnight quiet hours');
select is((select muted_types from public.notification_preferences),array['budget_threshold'],'selected category is persisted');
select is((select quiet_end from public.notification_preferences),time '07:00','end time persists in household wall clock');
update prefs_scope set rev=(select updated_at from public.notification_preferences);
select throws_ok($$select public.save_notification_preferences((select a from prefs_scope),auth.uid(),null,'{}',null,null)$$,'40001',null,'stale settings cannot overwrite a newer revision');
select throws_ok($$select public.save_notification_preferences((select a from prefs_scope),auth.uid(),(select rev from prefs_scope),'{}','21:00',null)$$,'22023',null,'partial quiet hours rejected');
select throws_ok($$select public.save_notification_preferences((select a from prefs_scope),auth.uid(),(select rev from prefs_scope),'{}','21:00','21:00')$$,'22023',null,'same start and end rejected');
select lives_ok($$select public.save_notification_preferences((select a from prefs_scope),auth.uid(),(select rev from prefs_scope),'{}',null,null)$$,'user can remove quiet hours');
select throws_ok($$update public.notification_preferences set muted_types='{}'$$,'42501',null,'direct client write is denied');
set local request.jwt.claims='{"sub":"94000000-0000-4000-8000-000000000002"}';
select is((select count(*) from public.notification_preferences),0::bigint,'outsider cannot read preferences');
select throws_ok($$select public.save_notification_preferences((select a from prefs_scope),auth.uid(),null,'{}',null,null)$$,'42501',null,'outsider cannot change preferences');
select * from finish();
rollback;
