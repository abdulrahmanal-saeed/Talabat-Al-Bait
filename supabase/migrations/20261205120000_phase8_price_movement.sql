-- Compare the same recorded product, store and physical package between two
-- adjacent months. Paid prices are never described as discounts or savings.
create function public.monthly_confirmed_price_movement(
  p_household uuid, p_month date, p_currency text
) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  result jsonb;
begin
  if auth.uid() is null or not public.is_household_member(p_household) then
    raise exception 'price report household access denied' using errcode = '42501';
  end if;
  if (isfinite(p_month) and p_month >= date '0001-02-01' and p_month <= date '9999-12-01'
      and extract(day from p_month) = 1 and p_currency ~ '^[A-Z]{3}$') is not true then
    raise exception 'invalid report month or currency' using errcode = '22023';
  end if;
  with points as (
    select h.product_id, h.product_name, h.receipt_id, h.line_number,
      coalesce(c.receipt_date, r.purchased_on) as purchased_on,
      nullif(btrim(case when c.receipt_date is null then r.store else c.store end),'') as store,
      h.package_size * case when h.package_unit in ('g','ml') then 0.001 else 1 end as package_size,
      case h.package_unit when 'g' then 'kg' when 'ml' then 'l' else h.package_unit end as package_unit,
      i.line_total, i.quantity
    from public.product_price_history h
    join public.receipts r on (r.household_id,r.id) = (h.household_id,h.receipt_id)
    join public.receipt_items i on (i.household_id,i.receipt_id,i.line_number)=(h.household_id,h.receipt_id,h.line_number)
    left join lateral (select m.receipt_date,m.store from public.receipt_metadata_corrections m
      where (m.household_id,m.receipt_id)=(h.household_id,h.receipt_id) order by m.revision desc limit 1) c on true
    where h.household_id = p_household and r.currency = p_currency and i.line_total is not null
      and exists (select 1 from public.expenses e where e.household_id=r.household_id and e.receipt_id=r.id)
  ), series as (
    select p.store, p.package_size, p.package_unit,
      (array_agg(p.product_name order by p.purchased_on desc, p.receipt_id desc, p.line_number desc))[1] as name,
      sum(p.line_total) filter (where p.purchased_on < p_month)
        / nullif(sum(p.quantity) filter (where p.purchased_on < p_month),0) as previous_price,
      sum(p.line_total) filter (where p.purchased_on >= p_month)
        / nullif(sum(p.quantity) filter (where p.purchased_on >= p_month),0) as current_price,
      count(*) filter (where p.purchased_on < p_month) as previous_lines,
      count(*) filter (where p.purchased_on >= p_month) as current_lines
    from points p where p.store is not null and p.purchased_on >= (p_month - interval '1 month')::date
      and p.purchased_on < (p_month + interval '1 month')::date
    group by p.product_id,p.store,p.package_size,p.package_unit
  ), paired as (
    select s.*, 100*(s.current_price-s.previous_price)/s.previous_price as pct
    from series s where s.previous_price > 0 and s.current_price is not null
  ), largest as (
    select * from paired where abs(pct) >= 10
    order by abs(pct) desc,name collate "C",store collate "C",package_unit,package_size,previous_price,current_price limit 5
  )
  select jsonb_build_object(
    'comparable', (select count(*) from paired),
    'changes', (select coalesce(jsonb_agg(jsonb_build_object(
      'name', l.name, 'store', l.store, 'size', trim_scale(l.package_size)::text, 'unit', l.package_unit,
      'before_minor', round(l.previous_price*100)::text, 'after_minor', round(l.current_price*100)::text,
      'percent', round(l.pct)::text, 'before_lines', l.previous_lines, 'after_lines', l.current_lines
    ) order by abs(l.pct) desc,l.name collate "C",l.store collate "C",l.package_unit,l.package_size,l.previous_price,l.current_price), '[]'::jsonb) from largest l)
  ) into result;
  return result;
end;
$$;

revoke all on function public.monthly_confirmed_price_movement(uuid,date,text) from public, anon;
grant execute on function public.monthly_confirmed_price_movement(uuid,date,text) to authenticated;
