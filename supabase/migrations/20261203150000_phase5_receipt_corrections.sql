-- Receipt metadata corrections never mutate original receipts, amounts,
-- expenses, or the purchase date used to group the spending ledger.
create table public.receipt_metadata_corrections (
  household_id uuid not null,
  receipt_id uuid not null,
  revision int not null check (revision > 0),
  store text check (char_length(store) between 1 and 120),
  receipt_date date not null check (isfinite(receipt_date)),
  reason text not null check (char_length(reason) between 1 and 300),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (household_id, receipt_id, revision),
  foreign key (household_id, receipt_id)
    references public.receipts(household_id, id) on delete cascade
);
alter table public.receipt_metadata_corrections enable row level security;
revoke all on public.receipt_metadata_corrections from public, anon, authenticated;

create function public.correct_receipt_metadata(
  p_household uuid, p_operation uuid, p_receipt uuid, p_expected_revision int,
  p_store text, p_receipt_date date, p_reason text
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  request jsonb := jsonb_build_object('receipt',p_receipt,'revision',p_expected_revision,
    'store',p_store,'date',p_receipt_date,'reason',p_reason);
  replay uuid;
  original public.receipts;
  current_revision int;
  new_store text := nullif(btrim(p_store), '');
  reason text := nullif(btrim(p_reason), '');
begin
  replay := public.finance_replay(p_household, p_operation, 'correct_receipt_metadata', request);
  if replay is not null then return replay; end if;
  if p_expected_revision is null or p_expected_revision < 0 or p_receipt_date is null
     or not isfinite(p_receipt_date) or reason is null or char_length(reason) > 300
     or char_length(new_store) > 120 then
    raise exception 'invalid_receipt_metadata' using errcode = '22023';
  end if;
  select * into original from public.receipts where household_id=p_household and id=p_receipt;
  if not found then raise exception 'receipt_unavailable' using errcode = '22023'; end if;
  select coalesce(max(c.revision),0) into current_revision from public.receipt_metadata_corrections c
    where c.household_id=p_household and c.receipt_id=p_receipt;
  if current_revision <> p_expected_revision then
    raise exception 'receipt_metadata_changed' using errcode = '22023';
  end if;
  insert into public.receipt_metadata_corrections(household_id,receipt_id,revision,store,receipt_date,reason,created_by)
    values (p_household,p_receipt,current_revision+1,new_store,p_receipt_date,reason,auth.uid());
  perform public.finance_emit(p_household,'receipt',p_receipt,
    (to_jsonb(original)-'total') || jsonb_build_object(
      'total_minor',(original.total*100)::bigint,'store',new_store,'receipt_date',p_receipt_date,
      'metadata_revision',current_revision+1,'original_store',original.store,
      'corrections',(select jsonb_agg(jsonb_build_object('revision',c.revision,'store',c.store,
        'receipt_date',c.receipt_date,'reason',c.reason,'created_by',c.created_by,'created_at',c.created_at)
        order by c.revision) from public.receipt_metadata_corrections c
        where c.household_id=p_household and c.receipt_id=p_receipt),
      'items',coalesce((select jsonb_agg((to_jsonb(i)-array['line_total','quantity']) ||
        jsonb_build_object('total_minor',(i.line_total*100)::bigint,'quantity',i.quantity::text)
        order by i.line_number) from public.receipt_items i
        where i.household_id=p_household and i.receipt_id=p_receipt),'[]'::jsonb)));
  insert into public.finance_operations values
    (p_household,auth.uid(),p_operation,'correct_receipt_metadata',request,p_receipt);
  return p_receipt;
end;
$$;
revoke all on function public.correct_receipt_metadata(uuid,uuid,uuid,int,text,date,text) from public, anon;
grant execute on function public.correct_receipt_metadata(uuid,uuid,uuid,int,text,date,text) to authenticated;
