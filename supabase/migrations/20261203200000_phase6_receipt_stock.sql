-- Explicit receipt-line handoff. This only creates stock; finance remains untouched.
create table public.inventory_receipt_imports (
  household_id uuid not null,
  receipt_id uuid not null,
  line_number int not null,
  batch_id uuid not null,
  primary key (household_id,receipt_id,line_number),
  foreign key (household_id,receipt_id,line_number)
    references public.receipt_items(household_id,receipt_id,line_number) on delete cascade,
  foreign key (household_id,batch_id)
    references public.inventory_batches(household_id,id) on delete cascade
);
alter table public.inventory_receipt_imports enable row level security;
revoke all on public.inventory_receipt_imports from public, anon, authenticated;

create function public.import_receipt_line_stock(
  p_household uuid,p_operation uuid,p_receipt uuid,p_line int,
  p_item uuid,p_unit text,p_quantity text,p_expires_on text default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  req jsonb := jsonb_build_object('receipt',p_receipt,'line',p_line,
    'item',p_item,'unit',p_unit,'quantity',p_quantity,'expires_on',p_expires_on);
  replay uuid;
  batch uuid;
  stock_unit text;
begin
  -- Serializes stock changes and both-device attempts for the same household.
  replay := public.inventory_replay(p_household,p_operation,'import_receipt_line_stock',req);
  if replay is not null then return replay; end if;
  if not exists(select 1 from public.receipt_items i
      join public.expenses e on e.household_id=i.household_id and e.receipt_id=i.receipt_id
      where i.household_id=p_household and i.receipt_id=p_receipt and i.line_number=p_line) then
    raise exception 'confirmed receipt line required' using errcode='22023';
  end if;
  if exists(select 1 from public.inventory_receipt_imports i
      where i.household_id=p_household and i.receipt_id=p_receipt and i.line_number=p_line) then
    raise exception 'receipt_inventory_already_imported' using errcode='23505';
  end if;
  select i.unit into stock_unit from public.inventory_items i
    where i.household_id=p_household and i.id=p_item for key share;
  if not found or stock_unit is distinct from p_unit then
    raise exception 'receipt_inventory_unit_changed' using errcode='22023';
  end if;
  -- Reuse existing invariant checks, movement ledger and change feed. The
  -- generated private operation ID cannot conflict with the client replay ID.
  batch := public.add_inventory_batch(p_household,gen_random_uuid(),
    jsonb_build_object('item_id',p_item,'quantity',p_quantity,'expires_on',p_expires_on));
  insert into public.inventory_receipt_imports values(p_household,p_receipt,p_line,batch);
  insert into public.inventory_operations values
    (p_household,auth.uid(),p_operation,'import_receipt_line_stock',req,batch);
  return batch;
end;
$$;
revoke all on function public.import_receipt_line_stock(uuid,uuid,uuid,int,uuid,text,text,text) from public, anon;
grant execute on function public.import_receipt_line_stock(uuid,uuid,uuid,int,uuid,text,text,text) to authenticated;
