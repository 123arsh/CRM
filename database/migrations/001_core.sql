create table businesses(id uuid primary key default gen_random_uuid(), name text not null, created_at timestamptz not null default now());
create table stores(id uuid primary key default gen_random_uuid(), business_id uuid not null references businesses, name text not null,
  state_code char(2) not null, gstin char(15), active boolean not null default true, unique(business_id,name));
create table products(id uuid primary key default gen_random_uuid(), business_id uuid not null references businesses, name text not null);
create table product_variants(id uuid primary key default gen_random_uuid(), product_id uuid not null references products,
  sku text not null unique, barcode text unique, hsn text not null, price numeric(14,2) not null check(price>=0),
  gst_rate numeric(5,2) not null check(gst_rate between 0 and 100));
create table inventory(store_id uuid references stores, variant_id uuid references product_variants,
  on_hand int not null default 0, reserved int not null default 0, primary key(store_id,variant_id),
  check(reserved>=0 and on_hand>=reserved));
create table inventory_movements(id uuid primary key default gen_random_uuid(), store_id uuid not null references stores,
  variant_id uuid not null references product_variants, qty int not null check(qty<>0), reason text not null,
  reference uuid, created_at timestamptz not null default now());
create table sales(id uuid primary key, store_id uuid not null references stores, idempotency_key text not null unique,
  payload jsonb not null, created_at timestamptz not null default now());
create table sale_items(id uuid primary key default gen_random_uuid(), sale_id uuid not null references sales,
  variant_id uuid not null references product_variants, qty int not null check(qty>0));
create table sync_conflicts(id uuid primary key default gen_random_uuid(), idempotency_key text not null,
  reason text not null, payload jsonb not null, created_at timestamptz not null default now());
create index on inventory_movements(store_id,variant_id,created_at);
create index on sales(store_id,created_at);

-- Returns synced | duplicate | conflict. A sale is applied completely or not at all.
-- The API must check the caller's store access before calling this.
create function apply_sale(p_id uuid, p_store uuid, p_key text, p_items jsonb) returns text language plpgsql as $$
declare old sales; r record; body jsonb := jsonb_build_object('id',p_id,'store',p_store,'items',p_items); why text;
begin
  perform pg_advisory_xact_lock(hashtextextended(p_key,0));
  select * into old from sales where idempotency_key=p_key;
  if found then
    if old.payload=body then return 'duplicate'; end if;
    why := 'key reused with different content';
  else
    begin
      if coalesce(jsonb_array_length(p_items),0)=0 then raise exception 'empty sale'; end if;
      insert into sales(id,store_id,idempotency_key,payload) values(p_id,p_store,p_key,body);
      for r in select variant_id, sum(qty)::int qty from jsonb_to_recordset(p_items) x(variant_id uuid, qty int)
               group by 1 order by 1 loop
        if r.qty is null or r.qty<=0 then raise exception 'invalid quantity'; end if;
        update inventory set on_hand=on_hand-r.qty
          where store_id=p_store and variant_id=r.variant_id and on_hand-reserved>=r.qty;
        if not found then raise exception 'insufficient stock for %', r.variant_id; end if;
        insert into sale_items(sale_id,variant_id,qty) values(p_id,r.variant_id,r.qty);
        insert into inventory_movements(store_id,variant_id,qty,reason,reference)
          values(p_store,r.variant_id,-r.qty,'sale',p_id);
      end loop;
      return 'synced';
    exception when others then why := sqlerrm;
    end;
  end if;
  insert into sync_conflicts(idempotency_key,reason,payload) values(p_key,why,body);
  return 'conflict';
end $$;
