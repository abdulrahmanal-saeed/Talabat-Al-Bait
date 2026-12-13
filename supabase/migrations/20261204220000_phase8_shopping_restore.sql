-- Integrity markers distinguish a missing row from an intentional deletion.
-- Store only a digest of scoped portable fields, never the content itself.
create table public.shopping_recovery_marks (
  household_id uuid not null references public.households(id) on delete cascade,
  kind text not null check(kind in ('product','list','item')),
  id uuid not null,
  digest bytea,
  primary key(household_id,kind,id)
);
alter table public.shopping_recovery_marks enable row level security;
revoke all on public.shopping_recovery_marks from public, anon, authenticated, service_role;

-- Internal transaction+item marker. Callers cannot write this table, set a
-- client-supplied bypass flag, or silence anything outside the exact restore.
create table public.shopping_restore_inserts (
  transaction_id bigint not null,
  household_id uuid not null,
  id uuid not null,
  primary key(transaction_id,household_id,id)
);
alter table public.shopping_restore_inserts enable row level security;
revoke all on public.shopping_restore_inserts from public, anon, authenticated, service_role;

create function public.shopping_recovery_projection(p_kind text,p_row jsonb)
returns jsonb language sql immutable set search_path='' as $$
  select case p_kind when 'product' then (p_row-array['image_url','barcode'])||jsonb_build_object(
      'estimated_price',p_row->>'estimated_price','last_price',p_row->>'last_price')
    when 'item' then p_row||jsonb_build_object('quantity',p_row->>'quantity',
      'estimated_price',p_row->>'estimated_price','actual_price',p_row->>'actual_price')
    else p_row end
$$;
revoke all on function public.shopping_recovery_projection(text,jsonb) from public, anon, authenticated, service_role;

create function public.record_shopping_recovery_mark()
returns trigger language plpgsql security definer set search_path='' set timezone='UTC' as $$
declare
  p_kind text := tg_argv[0];
  p_data jsonb;
  p_household uuid;
  p_id uuid;
  p_digest bytea;
begin
  if tg_op='DELETE' then
    p_household := old.household_id;
    p_id := old.id;
    -- Cascading a household deletion must not recreate a marker for that home.
    if not exists(select 1 from public.households where id=p_household) then return old; end if;
  else
    p_household := new.household_id;
    p_id := new.id;
    p_data := public.shopping_recovery_projection(p_kind,to_jsonb(new));
    p_digest := extensions.digest(convert_to(p_data::text,'UTF8'),'sha256');
  end if;
  insert into public.shopping_recovery_marks(household_id,kind,id,digest)
    values(p_household,p_kind,p_id,p_digest)
    on conflict(household_id,kind,id) do update set digest=excluded.digest;
  if tg_op='DELETE' then return old; end if;
  return new;
end;
$$;
revoke all on function public.record_shopping_recovery_mark() from public, anon, authenticated, service_role;

-- Backfill under the same migration transaction as the trigger install.
-- UTC keeps digest normalization independent of the client timezone.
create function public.backfill_shopping_recovery_marks()
returns void language sql set search_path='' set timezone='UTC' as $$
  insert into public.shopping_recovery_marks(household_id,kind,id,digest)
  select household_id,'product',id,extensions.digest(convert_to(public.shopping_recovery_projection('product',to_jsonb(p))::text,'UTF8'),'sha256') from public.products p
  union all select household_id,'list',id,extensions.digest(convert_to(to_jsonb(l)::text,'UTF8'),'sha256') from public.shopping_lists l
  union all select household_id,'item',id,extensions.digest(convert_to(public.shopping_recovery_projection('item',to_jsonb(i))::text,'UTF8'),'sha256') from public.shopping_items i
  on conflict(household_id,kind,id) do nothing
$$;
create trigger products_recovery_mark after insert or update or delete on public.products
  for each row execute function public.record_shopping_recovery_mark('product');
create trigger shopping_lists_recovery_mark after insert or update or delete on public.shopping_lists
  for each row execute function public.record_shopping_recovery_mark('list');
create trigger shopping_items_recovery_mark after insert or update or delete on public.shopping_items
  for each row execute function public.record_shopping_recovery_mark('item');
select public.backfill_shopping_recovery_marks();
drop function public.backfill_shopping_recovery_marks();

create or replace function public.notify_item_added()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
begin
  if exists(select 1 from public.shopping_restore_inserts i where i.transaction_id=txid_current()
    and i.household_id=new.household_id and i.id=new.id) then return new; end if;
  select p.display_name into v_name
  from public.profiles p where p.id = NEW.requested_by;
  perform public.enqueue_notification(
    NEW.household_id, m.user_id, 'shopping_item_added',
    'طلب جديد في السوق',
    coalesce(nullif(v_name, ''), 'حد') || ' ضاف: ' || NEW.name,
    jsonb_build_object('item_id', NEW.id, 'list_id', NEW.list_id),
    'item:' || NEW.id::text
  )
  from public.household_members m
  left join public.notification_preferences p
    on p.household_id = m.household_id and p.user_id = m.user_id
  where m.household_id = NEW.household_id
    and m.user_id <> NEW.requested_by
    and not ('shopping_item_added' = any (coalesce(p.muted_types, '{}')));
  return NEW;
end;
$$;

create or replace function public.enforce_shopping_item_buyer()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'pending' then
    if new.purchased_by is not null or new.purchased_at is not null then
      raise exception 'pending item cannot carry buyer attribution';
    end if;
  else
    if new.purchased_by is null then
      raise exception 'purchased item requires purchased_by';
    end if;
    if tg_op = 'INSERT' then
      if new.purchased_by is distinct from auth.uid() and not exists(
        select 1 from public.shopping_restore_inserts i where i.transaction_id=txid_current()
          and i.household_id=new.household_id and i.id=new.id) then
        raise exception 'purchased_by must be the caller';
      end if;
    elsif old.status = 'purchased' then
      if new.purchased_by is distinct from old.purchased_by then
        raise exception 'original buyer is immutable until purchase is undone';
      end if;
    elsif new.purchased_by is distinct from auth.uid() then
      raise exception 'purchased_by must be the caller';
    end if;
  end if;
  return new;
end;
$$;

revoke all on function public.enforce_shopping_item_buyer() from public,anon,authenticated,service_role;

create function public.shopping_recovery_rows(p_household uuid)
returns table(kind text,id uuid,data jsonb) language sql stable set search_path='' set timezone='UTC' as $$
  select 'product',p.id,public.shopping_recovery_projection('product',to_jsonb(p))
      from public.products p where p.household_id=p_household
  union all
  select 'list',l.id,to_jsonb(l) from public.shopping_lists l where l.household_id=p_household
  union all
  select 'item',i.id,public.shopping_recovery_projection('item',to_jsonb(i))
      from public.shopping_items i where i.household_id=p_household and i.recurring_rule_id is null
    and not exists(select 1 from public.recurring_runs r where r.item_id=i.id and r.household_id=p_household)
$$;
revoke all on function public.shopping_recovery_rows(uuid) from public,anon,authenticated,service_role;

create function public.export_household_shopping_backup(p_household uuid)
returns jsonb language plpgsql stable security definer set search_path='' set timezone='UTC' as $$
declare v_body jsonb; v_key bytea;
begin
  if auth.uid() is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'shopping backup owner required' using errcode='42501';
  end if;
  select jsonb_build_object('format','talabat-household-shopping','version',1,
    'household_id',p_household,'created_at',statement_timestamp(),
    'records',coalesce(jsonb_agg(jsonb_build_object('kind',kind,'data',data) order by kind,id),'[]'::jsonb))
    into v_body from (select * from public.shopping_recovery_rows(p_household) limit 501) rows;
  if jsonb_array_length(v_body->'records')>500 or octet_length(v_body::text)>1000000 then
    raise exception 'shopping backup exceeds supported limit' using errcode='22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  return v_body||jsonb_build_object('signature',encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex'));
end;
$$;
revoke all on function public.export_household_shopping_backup(uuid) from public,anon;
grant execute on function public.export_household_shopping_backup(uuid) to authenticated;

create function public.restore_household_shopping_backup(p_household uuid,p_backup jsonb,p_preview text default null)
returns jsonb language plpgsql security definer set search_path='' set timezone='UTC' set jit=off as $$
declare
  v_actor uuid := auth.uid(); v_body jsonb := p_backup-'signature'; v_key bytea;
  v_signature text; v_token text; v_state jsonb;
  v_missing int; v_same int; v_conflicts int; v_unavailable int;
  v_products int; v_lists int; v_items int;
begin
  if v_actor is null or public.household_member_role(p_household) is distinct from 'owner' then
    raise exception 'shopping backup owner required' using errcode='42501';
  end if;
  if jsonb_typeof(p_backup) is distinct from 'object' or octet_length(p_backup::text)>1000100
    or p_backup->>'format' is distinct from 'talabat-household-shopping' or p_backup->'version' is distinct from '1'::jsonb
    or p_backup->>'household_id' is distinct from p_household::text
    or jsonb_typeof(p_backup->'records') is distinct from 'array'
    or coalesce(p_backup->>'signature','') !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid or wrong-household shopping backup' using errcode='22023';
  end if;
  select secret into strict v_key from public.task_backup_signing_key;
  v_signature := encode(extensions.hmac(convert_to(v_body::text,'UTF8'),v_key,'sha256'),'hex');
  if v_signature is distinct from p_backup->>'signature' then
    raise exception 'shopping backup integrity check failed' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('shopping-recovery:'||p_household::text,0));
  perform 1 from public.household_members where household_id=p_household and user_id=v_actor and role='owner' for share;
  if not found then raise exception 'shopping backup owner required' using errcode='42501'; end if;

  -- Existing live rows first. Row locks defer ordinary item changes and the
  -- paired markers are then locked against concurrent deletes/tombstones.
  perform 1 from public.products p where p.household_id=p_household and exists(
    select 1 from jsonb_array_elements(v_body->'records') a where a->>'kind'='product' and a#>>'{data,id}'=p.id::text)
    order by p.id for share;
  perform 1 from public.shopping_lists l where l.household_id=p_household and exists(
    select 1 from jsonb_array_elements(v_body->'records') a where a->>'kind'='list' and a#>>'{data,id}'=l.id::text)
    order by l.id for share;
  perform 1 from public.shopping_items i where i.household_id=p_household and exists(
    select 1 from jsonb_array_elements(v_body->'records') a where a->>'kind'='item' and a#>>'{data,id}'=i.id::text)
    order by i.id for share;
  perform 1 from public.shopping_recovery_marks m where m.household_id=p_household and exists(
    select 1 from jsonb_array_elements(v_body->'records') a where a->>'kind'=m.kind and a#>>'{data,id}'=m.id::text)
    order by m.kind,m.id for update;

  with source as (
    select a->>'kind' kind,a->'data' data,(a#>>'{data,id}')::uuid id from jsonb_array_elements(v_body->'records') a
  ), classified as (
    select a.kind,a.id,l.data=a.data identical,l.data existing_row,
      (a.kind='product' and exists(select 1 from public.products p where p.id=a.id or
        (p.household_id=p_household and lower(btrim(p.name))=lower(btrim(a.data->>'name')))))
      or (a.kind='list' and exists(select 1 from public.shopping_lists p where p.id=a.id))
      or (a.kind='item' and exists(select 1 from public.shopping_items p where p.id=a.id)) occupied,
      a.data->>'recurring_rule_id' is not null
      or m.digest is distinct from extensions.digest(convert_to(a.data::text,'UTF8'),'sha256')
      or exists(select 1 from unnest(array[a.data->>'created_by',a.data->>'requested_by',a.data->>'purchased_by']) u(id)
        where u.id is not null and not exists(select 1 from auth.users h where h.id=u.id::uuid))
      or (a.kind='item' and (
        not exists(select 1 from source b where b.kind='list' and b.id=(a.data->>'list_id')::uuid)
        or (a.data->>'product_id' is not null and not exists(select 1 from source b where b.kind='product' and b.id=(a.data->>'product_id')::uuid))
        or exists(select 1 from public.recurring_runs r where r.household_id=p_household and r.item_id=a.id)
      )) unavailable
    from source a left join public.shopping_recovery_rows(p_household) l on l.kind=a.kind and l.id=a.id
      left join public.shopping_recovery_marks m on m.household_id=p_household and m.kind=a.kind and m.id=a.id
  ) select count(*) filter(where existing_row is null and not occupied),count(*) filter(where identical),
    count(*) filter(where occupied and identical is not true),
    count(*) filter(where existing_row is null and not occupied and unavailable),
    coalesce(jsonb_agg(jsonb_build_array(kind,id,existing_row,occupied,unavailable) order by kind,id),'[]'::jsonb)
    into v_missing,v_same,v_conflicts,v_unavailable,v_state from classified;
  v_token := encode(extensions.hmac(convert_to(jsonb_build_array(v_actor,p_household,'shopping',v_signature,v_state)::text,'UTF8'),v_key,'sha256'),'hex');
  if p_preview is null then
    return jsonb_build_object('missing',v_missing,'unchanged',v_same,'conflicts',v_conflicts,
      'unavailable',v_unavailable,'restored',0,'preview',v_token);
  end if;
  if p_preview is distinct from v_token then raise exception 'shopping restore preview changed' using errcode='40001'; end if;
  if v_conflicts>0 or v_unavailable>0 then raise exception 'shopping restore has conflicts or missing references' using errcode='22023'; end if;

  insert into public.products(household_id,id,name,category,default_unit,brand,store,estimated_price,times_purchased,last_price,created_by,created_at,updated_at)
    select p_household,p.id,p.name,p.category,p.default_unit,p.brand,p.store,p.estimated_price,p.times_purchased,p.last_price,p.created_by,p.created_at,p.updated_at
    from jsonb_array_elements(v_body->'records') a cross join lateral jsonb_populate_record(null::public.products,a->'data') p
    where a->>'kind'='product' and not exists(select 1 from public.products t where t.household_id=p_household and t.id=p.id);
  get diagnostics v_products=row_count;
  insert into public.shopping_lists(household_id,id,name,is_archived,created_by,created_at,updated_at)
    select p_household,p.id,p.name,p.is_archived,p.created_by,p.created_at,p.updated_at
    from jsonb_array_elements(v_body->'records') a cross join lateral jsonb_populate_record(null::public.shopping_lists,a->'data') p
    where a->>'kind'='list' and not exists(select 1 from public.shopping_lists t where t.household_id=p_household and t.id=p.id);
  get diagnostics v_lists=row_count;
  insert into public.shopping_restore_inserts(transaction_id,household_id,id)
    select txid_current(),p_household,(a#>>'{data,id}')::uuid from jsonb_array_elements(v_body->'records') a
    where a->>'kind'='item' and not exists(select 1 from public.shopping_items t where t.household_id=p_household and t.id=(a#>>'{data,id}')::uuid);
  insert into public.shopping_items(household_id,id,list_id,product_id,name,category,quantity,unit,brand,store,
    estimated_price,actual_price,notes,priority,status,sort_order,requested_by,purchased_by,purchased_at,created_at,updated_at)
    select p_household,p.id,p.list_id,p.product_id,p.name,p.category,p.quantity,p.unit,p.brand,p.store,
      p.estimated_price,p.actual_price,p.notes,p.priority,p.status,p.sort_order,p.requested_by,p.purchased_by,p.purchased_at,p.created_at,p.updated_at
    from jsonb_array_elements(v_body->'records') a cross join lateral jsonb_populate_record(null::public.shopping_items,a->'data') p
    join public.shopping_restore_inserts r on r.transaction_id=txid_current() and r.household_id=p_household and r.id=p.id
    where a->>'kind'='item';
  get diagnostics v_items=row_count;
  delete from public.shopping_restore_inserts where transaction_id=txid_current() and household_id=p_household;
  if v_products+v_lists+v_items<>v_missing then raise exception 'shopping restore preview changed' using errcode='40001'; end if;
  return jsonb_build_object('missing',v_missing,'unchanged',v_same,'conflicts',v_conflicts,
    'unavailable',v_unavailable,'restored',v_products+v_lists+v_items,'preview',v_token);
end;
$$;
revoke all on function public.restore_household_shopping_backup(uuid,jsonb,text) from public,anon;
grant execute on function public.restore_household_shopping_backup(uuid,jsonb,text) to authenticated;
