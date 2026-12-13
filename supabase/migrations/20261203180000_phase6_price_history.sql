-- Historical prices are recorded only from explicitly linked, confirmed receipt
-- lines. Checkout estimates, basket totals and saved offers are not a source.
create table public.product_price_history (
  household_id uuid not null references public.households(id) on delete cascade,
  receipt_id uuid not null,
  line_number int not null,
  -- Snapshot identity: removing a catalog entry cannot erase a past purchase.
  product_id uuid not null,
  product_name text not null,
  brand text,
  package_size numeric(12,3) not null check (package_size > 0),
  package_unit text not null check (package_unit in ('g','kg','ml','l','piece')),
  created_at timestamptz not null default now(),
  primary key (household_id, receipt_id, line_number),
  foreign key (household_id, receipt_id, line_number)
    references public.receipt_items(household_id, receipt_id, line_number) on delete cascade
);
create index product_price_history_product on public.product_price_history(household_id,product_id);
alter table public.product_price_history enable row level security;
revoke all on public.product_price_history from public, anon, authenticated;

create function public.record_receipt_line_price(
  p_household uuid, p_operation uuid, p_receipt uuid, p_line int,
  p_product uuid, p_package_size text, p_package_unit text
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  request jsonb := jsonb_build_object('receipt',p_receipt,'line',p_line,
    'product',p_product,'size',p_package_size,'unit',p_package_unit);
  replay uuid;
  item public.receipt_items;
  product public.products;
  entry public.product_price_history;
  size numeric;
begin
  replay := public.finance_replay(p_household,p_operation,'record_receipt_line_price',request);
  if replay is not null then return replay; end if;
  if (p_package_unit in ('g','kg','ml','l','piece') and
      p_package_size ~ '^[0-9]{1,9}([.][0-9]{1,3})?$') is not true then
    raise exception 'explicit package size and unit are required' using errcode='22023';
  end if;
  size := p_package_size::numeric;
  if size <= 0 or (p_package_unit='piece' and size <> trunc(size)) then
    raise exception 'invalid package size' using errcode='22023';
  end if;
  select * into item from public.receipt_items r
    where r.household_id=p_household and r.receipt_id=p_receipt and r.line_number=p_line
      and r.line_total is not null and exists (
        select 1 from public.expenses e where e.household_id=r.household_id and e.receipt_id=r.receipt_id
      );
  if not found then raise exception 'confirmed receipt line with paid amount required' using errcode='22023'; end if;
  select * into entry from public.product_price_history h
    where h.household_id=p_household and h.receipt_id=p_receipt and h.line_number=p_line;
  if found then
    if entry.product_id is distinct from p_product or entry.package_size <> size
       or entry.package_unit <> p_package_unit then
      raise exception 'receipt line already linked to different product or package' using errcode='23505';
    end if;
  else
    select * into product from public.products p where p.household_id=p_household and p.id=p_product for key share;
    if not found then raise exception 'product unavailable' using errcode='22023'; end if;
    insert into public.product_price_history(household_id,receipt_id,line_number,
      product_id,product_name,brand,package_size,package_unit)
      values(p_household,p_receipt,p_line,product.id,product.name,product.brand,size,p_package_unit);
  end if;
  insert into public.finance_operations values
    (p_household,auth.uid(),p_operation,'record_receipt_line_price',request,p_receipt);
  return p_receipt;
end;
$$;

-- One currency/dimension per comparable series. Settle numbers using exact
-- PostgreSQL arithmetic; round only the displayed rate, never the line total.
create function public.read_product_price_history(
  p_household uuid, p_product uuid, p_currency text, p_base_unit text,
  p_limit int default 50, p_before_date date default null,
  p_before_receipt uuid default null, p_before_line int default null
) returns table(receipt_id uuid,line_number int,product_name text,brand text,
  purchased_on date,store text,currency text,paid_minor bigint,quantity text,
  package_size text,package_unit text,base_unit text,normalized_minor text)
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null or p_household is null or not public.is_household_member(p_household) then
    raise exception 'price history household access denied' using errcode='42501';
  end if;
  if (p_product is not null and p_currency ~ '^[A-Z]{3}$' and p_base_unit in ('kg','l','piece')
      and p_limit between 1 and 100
      and num_nonnulls(p_before_date,p_before_receipt,p_before_line) in (0,3)) is not true then
    raise exception 'invalid price history query' using errcode='22023';
  end if;
  return query
    select h.receipt_id,h.line_number,h.product_name,h.brand,
      coalesce(m.receipt_date,r.purchased_on),case when m.receipt_date is null then r.store else m.store end,
      r.currency,(i.line_total*100)::bigint,i.quantity::text,h.package_size::text,h.package_unit,p_base_unit,
      round(i.line_total*100/(i.quantity*h.package_size*case when h.package_unit in ('g','ml') then 0.001 else 1 end))::text
    from public.product_price_history h
    join public.receipt_items i on (i.household_id,i.receipt_id,i.line_number)=(h.household_id,h.receipt_id,h.line_number)
    join public.receipts r on (r.household_id,r.id)=(h.household_id,h.receipt_id)
    left join lateral (select c.receipt_date,c.store from public.receipt_metadata_corrections c
      where (c.household_id,c.receipt_id)=(h.household_id,h.receipt_id) order by c.revision desc limit 1) m on true
    where h.household_id=p_household and h.product_id=p_product and r.currency=p_currency
      and case h.package_unit when 'g' then 'kg' when 'ml' then 'l' else h.package_unit end=p_base_unit
      and (p_before_date is null or (coalesce(m.receipt_date,r.purchased_on),h.receipt_id,h.line_number)
        < (p_before_date,p_before_receipt,p_before_line))
    order by coalesce(m.receipt_date,r.purchased_on) desc,h.receipt_id desc,h.line_number desc limit p_limit;
end;
$$;
revoke all on function public.record_receipt_line_price(uuid,uuid,uuid,int,uuid,text,text),
  public.read_product_price_history(uuid,uuid,text,text,int,date,uuid,int) from public, anon;
grant execute on function public.record_receipt_line_price(uuid,uuid,uuid,int,uuid,text,text),
  public.read_product_price_history(uuid,uuid,text,text,int,date,uuid,int) to authenticated;
