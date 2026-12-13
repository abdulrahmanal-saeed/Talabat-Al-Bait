-- Aggregate only the caller's confirmed trips. Do not use actual_total: a
-- trip can be finalized without a confirmed expense and that field can be 0.
create index shopping_sessions_completed_report
  on public.shopping_sessions(household_id, ended_at) where status = 'completed';

create function public.monthly_shopping_trip_analysis(
  p_household uuid, p_month date, p_currency text
) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  z text;
  from_time timestamptz;
  until_time timestamptz;
  result jsonb;
begin
  if auth.uid() is null or not public.is_household_member(p_household) then
    raise exception 'shopping report household access denied' using errcode = '42501';
  end if;
  if (isfinite(p_month) and p_month >= date '0001-01-01' and p_month <= date '9999-12-01'
      and extract(day from p_month) = 1 and p_currency ~ '^[A-Z]{3}$') is not true then
    raise exception 'invalid report month or currency' using errcode = '22023';
  end if;
  select h.timezone into strict z from public.households h where h.id = p_household;
  from_time := p_month::timestamp at time zone z;
  until_time := (p_month + interval '1 month') at time zone z;
  with trips as materialized (
    select t.id, nullif(btrim(t.store), '') as store
    from public.shopping_sessions t
    where t.household_id = p_household and t.status = 'completed'
      and t.ended_at >= from_time and t.ended_at < until_time
  ), costs as (
    select e.amount + coalesce((select sum(a.delta) from public.expense_adjustments a
      where a.household_id = e.household_id and a.expense_id = e.id), 0) as effective
    from trips t join public.expenses e on e.household_id = p_household
      and e.shopping_session_id = t.id and e.currency = p_currency
  ), named_stores as (
    select t.store, count(*) as trips from trips t where t.store is not null
    group by t.store order by trips desc, t.store collate "C" limit 5
  )
  select jsonb_build_object(
    'completed', (select count(*) from trips),
    'unnamed', (select count(*) from trips where store is null),
    'priced', (select count(*) from costs),
    'average_minor', (select round(avg(effective)*100, 0)::text from costs),
    'stores', (select coalesce(jsonb_agg(jsonb_build_object('name', s.store, 'trips', s.trips)
      order by s.trips desc, s.store collate "C"), '[]'::jsonb) from named_stores s)
  ) into result;
  return result;
end;
$$;

revoke all on function public.monthly_shopping_trip_analysis(uuid,date,text) from public, anon;
grant execute on function public.monthly_shopping_trip_analysis(uuid,date,text) to authenticated;
