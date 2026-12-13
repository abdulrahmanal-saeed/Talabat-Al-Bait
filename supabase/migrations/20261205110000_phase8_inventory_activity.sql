-- The monthly report exposes aggregates only, not reasons or member IDs.
create index inventory_transactions_monthly_report
  on public.inventory_transactions(household_id, recorded_at);

create function public.monthly_inventory_activity(p_household uuid, p_month date)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  z text;
  from_time timestamptz;
  until_time timestamptz;
  result jsonb;
begin
  if auth.uid() is null or not public.is_household_member(p_household) then
    raise exception 'inventory report household access denied' using errcode = '42501';
  end if;
  if (isfinite(p_month) and p_month >= date '0001-01-01' and p_month <= date '9999-12-01'
      and extract(day from p_month) = 1) is not true then
    raise exception 'invalid report month' using errcode = '22023';
  end if;
  select h.timezone into strict z from public.households h where h.id = p_household;
  from_time := p_month::timestamp at time zone z;
  until_time := (p_month + interval '1 month') at time zone z;
  select jsonb_build_object(
    'added', count(*) filter (where t.kind = 'add'),
    'used', count(*) filter (where t.kind = 'consume'),
    'corrected', count(*) filter (where t.kind = 'correct'),
    'discarded', count(*) filter (where t.kind = 'discard'),
    'past_date_discards', count(*) filter (where t.kind = 'discard'
      and t.previous_expiry < (t.recorded_at at time zone z)::date),
    'discarded_products', count(distinct b.item_id) filter (where t.kind = 'discard')
  ) into result
  from public.inventory_transactions t
  join public.inventory_batches b on b.household_id = t.household_id and b.id = t.batch_id
  where t.household_id = p_household and t.recorded_at >= from_time and t.recorded_at < until_time;
  return result;
end;
$$;

revoke all on function public.monthly_inventory_activity(uuid,date) from public, anon;
grant execute on function public.monthly_inventory_activity(uuid,date) to authenticated;
