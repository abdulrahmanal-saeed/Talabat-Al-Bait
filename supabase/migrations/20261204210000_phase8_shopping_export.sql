-- Portable shopping snapshot for the household owner. Export only: importing
-- rules or statuses could repeat a scheduled purchase or change a checkout.
create function public.export_household_shopping_data(p_household uuid)
returns jsonb language plpgsql stable security definer set search_path='' set timezone='UTC' as $$
declare
  v_total bigint;
  v_data jsonb;
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'shopping export owner required' using errcode='42501';
  end if;
  select (select count(*) from public.products where household_id=p_household)
      +(select count(*) from public.shopping_lists where household_id=p_household)
      +(select count(*) from public.shopping_items where household_id=p_household)
      +(select count(*) from public.recurring_rules where household_id=p_household)
      +(select count(*) from public.recurring_runs where household_id=p_household)
      +(select count(*) from public.shopping_sessions where household_id=p_household)
    into v_total;
  if v_total>1000 then raise exception 'shopping export exceeds supported limit' using errcode='22023'; end if;
  select jsonb_build_object('format','talabat-household-shopping-export','version',1,
    'household_id',p_household,'created_at',statement_timestamp(),'restorable',false,
    'catalog',coalesce((select jsonb_agg((to_jsonb(p)-array['image_url','barcode'])||jsonb_build_object(
      'estimated_price',p.estimated_price::text,'last_price',p.last_price::text) order by p.id)
      from public.products p where p.household_id=p_household),'[]'::jsonb),
    'lists',coalesce((select jsonb_agg(to_jsonb(l) order by l.id) from public.shopping_lists l where l.household_id=p_household),'[]'::jsonb),
    'items',coalesce((select jsonb_agg(to_jsonb(i)||jsonb_build_object('quantity',i.quantity::text,
      'estimated_price',i.estimated_price::text,'actual_price',i.actual_price::text) order by i.id)
      from public.shopping_items i where i.household_id=p_household),'[]'::jsonb),
    'recurring_rules',coalesce((select jsonb_agg(to_jsonb(r)||jsonb_build_object('quantity',r.quantity::text,
      'estimated_cost',r.estimated_cost::text) order by r.id) from public.recurring_rules r where r.household_id=p_household),'[]'::jsonb),
    'recurring_runs',coalesce((select jsonb_agg((to_jsonb(r)-'item_id')||jsonb_build_object('item_id',case when exists(
      select 1 from public.shopping_items i where i.household_id=p_household and i.id=r.item_id) then r.item_id end) order by r.id)
      from public.recurring_runs r where r.household_id=p_household),'[]'::jsonb),
    'sessions',coalesce((select jsonb_agg((to_jsonb(s)-'receipt_id')||jsonb_build_object('receipt_linked',s.receipt_id is not null,
      'trip_budget',s.trip_budget::text,'actual_total',s.actual_total::text) order by s.id)
      from public.shopping_sessions s where s.household_id=p_household),'[]'::jsonb))
    into v_data;
  if octet_length(v_data::text)>1000000 then raise exception 'shopping export exceeds supported limit' using errcode='22023'; end if;
  return v_data;
end;
$$;
revoke all on function public.export_household_shopping_data(uuid) from public, anon;
grant execute on function public.export_household_shopping_data(uuid) to authenticated;
