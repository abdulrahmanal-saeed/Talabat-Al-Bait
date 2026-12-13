-- Household-saved offers are user notes, never verified live retailer prices.
create table public.household_offers (
  household_id uuid not null references public.households(id) on delete cascade,
  id uuid not null,
  product_name text not null check (char_length(product_name) between 1 and 120),
  store text not null check (char_length(store) between 1 and 120),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  offer_minor bigint not null check (offer_minor between 0 and 99999999999999),
  original_minor bigint check (original_minor between offer_minor and 99999999999999),
  starts_on date,
  expires_on date,
  source_link text check (char_length(source_link) <= 1000),
  notes text check (char_length(notes) <= 500),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (household_id,id),
  check (starts_on is null or starts_on between date '0001-01-01' and date '9999-12-31'),
  check (expires_on is null or expires_on between date '0001-01-01' and date '9999-12-31'),
  check (expires_on is null or starts_on is null or expires_on >= starts_on)
);
create index household_offers_recent on public.household_offers(household_id,created_at desc,id desc);
alter table public.household_offers enable row level security;
revoke all on public.household_offers from public, anon, authenticated;

create function public.save_manual_offer(p_household uuid,p_operation uuid,p_offer jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  replay uuid;
  result_id uuid;
  paid numeric;
  original numeric;
  link text;
  start_day text;
  end_day text;
begin
  replay := public.finance_replay(p_household,p_operation,'save_manual_offer',p_offer);
  if replay is not null then return replay; end if;
  if jsonb_typeof(p_offer) is distinct from 'object' or octet_length(p_offer::text) > 8000 then
    raise exception 'invalid manual offer' using errcode='22023';
  end if;
  paid := public.finance_amount(p_offer->>'offer_price');
  if p_offer->>'original_price' is not null then
    original := public.finance_amount(p_offer->>'original_price');
  end if;
  link := nullif(btrim(p_offer->>'source_link'),'');
  start_day := p_offer->>'starts_on';
  end_day := p_offer->>'expires_on';
  if (link is not null and (link !~* '^https?://[^/[:space:]@]+([/?#][^[:space:]]*)?$' or char_length(link) > 1000))
      or (start_day is not null and start_day !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$')
      or (end_day is not null and end_day !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') then
    raise exception 'invalid offer link or calendar date' using errcode='22023';
  end if;
  insert into public.household_offers(household_id,id,product_name,store,currency,offer_minor,
    original_minor,starts_on,expires_on,source_link,notes,created_by)
  values(p_household,p_operation,btrim(p_offer->>'product_name'),btrim(p_offer->>'store'),
    p_offer->>'currency',(paid*100)::bigint,(original*100)::bigint,start_day::date,end_day::date,
    link,nullif(btrim(p_offer->>'notes'),''),auth.uid()) returning id into result_id;
  insert into public.finance_operations values
    (p_household,auth.uid(),p_operation,'save_manual_offer',p_offer,result_id);
  return result_id;
end;
$$;

-- Keep expired offers in a separate query without changing the saved record.
-- Calendar days come from the household timezone, not the viewer's device.
create function public.read_manual_offers(p_household uuid,p_archived boolean default false)
returns table(id uuid,product_name text,store text,currency text,offer_minor bigint,original_minor bigint,
  starts_on date,expires_on date,source_link text,notes text,state text)
language plpgsql stable security definer set search_path = '' as $$
declare
  today date;
begin
  if auth.uid() is null or p_household is null or not public.is_household_member(p_household) then
    raise exception 'offer household access denied' using errcode='42501';
  end if;
  if p_archived is null then raise exception 'offer view required' using errcode='22023'; end if;
  select (now() at time zone coalesce(tz.name,'UTC'))::date into today
    from public.households h left join pg_catalog.pg_timezone_names tz on tz.name=h.timezone
    where h.id=p_household;
  return query
    select o.id,o.product_name,o.store,o.currency,o.offer_minor,o.original_minor,o.starts_on,o.expires_on,
      o.source_link,o.notes,case when o.expires_on<today then 'expired' when o.starts_on>today then 'upcoming' else 'saved' end
    from public.household_offers o
    where o.household_id=p_household
      and (coalesce(o.expires_on<today,false))=p_archived
    order by o.created_at desc,o.id desc limit 100;
end;
$$;
revoke all on function public.save_manual_offer(uuid,uuid,jsonb),public.read_manual_offers(uuid,boolean) from public, anon;
grant execute on function public.save_manual_offer(uuid,uuid,jsonb),public.read_manual_offers(uuid,boolean) to authenticated;
