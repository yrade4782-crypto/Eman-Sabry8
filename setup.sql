create table products (
  id bigint generated always as identity primary key,
  title text not null, category text not null, description text default '',
  price numeric(10,2) not null check (price > 0),
  image_url text, in_stock boolean not null default true
);
insert into products (title, category, description, price, image_url) values
 ('بيجامة قطيفة لبني مشجرة','بيجامات قطيفة','بيجامة قطيفة هايدي وشين، تلبيس ٧٥ كيلو',600,'img/blue.jpg'),
 ('بيجامة قطيفة كحلي بورد وفيونكات','بيجامات قطيفة','بيجامة قطيفة هايدي وشين، تلبيس ٧٥ كيلو',600,'img/navy.jpg'),
 ('بيجامة قطيفة كافيه بورد نبيتي','بيجامات قطيفة','بيجامة قطيفة هايدي وشين، تلبيس ٧٥ كيلو',600,'img/rose.jpg'),
 ('بيجامة قطيفة مقلمة وردي بفيونكات','بيجامات قطيفة','بيجامة قطيفة هايدي وشين، تلبيس ٧٥ كيلو',600,'img/stripes.jpg'),
 ('إسدال فسكوز بيج مشجر بدانتيل','إسدالات فسكوز','إسدال فسكوز معالج، تلبيس لـ ١١٠ كيلو، ويلبس طول ١٧٥ سم',650,'img/isdal-beige.jpg'),
 ('إسدال فسكوز بنفسجي مشجر بدانتيل','إسدالات فسكوز','إسدال فسكوز معالج، تلبيس لـ ١١٠ كيلو، ويلبس طول ١٧٥ سم',650,'img/isdal-purple.jpg'),
 ('إسدال فسكوز أسود مشجر بدانتيل','إسدالات فسكوز','إسدال فسكوز معالج، تلبيس لـ ١١٠ كيلو، ويلبس طول ١٧٥ سم',600,'img/isdal-black.jpg'),
 ('بلانكت بولار زيبرا أسود','بلانكت بولار','بلانكت بولار، الطول من الكتف للأرض ١٤٠ سم، بجيب وكابيشو',450,'img/blanket-black.jpg'),
 ('بلانكت بولار زيبرا بني','بلانكت بولار','بلانكت بولار، الطول من الكتف للأرض ١٤٠ سم، بجيب وكابيشو',450,'img/blanket-brown.jpg');

create table orders (
  id bigint generated always as identity primary key,
  name text not null check (length(name) between 2 and 80),
  phone text not null check (phone ~ '^01[0-9]{9}$'),
  address text not null check (length(address) between 5 and 300),
  items jsonb not null, total numeric(12,2) not null,
  receipt_path text not null unique,
  status text not null default 'بانتظار تأكيد الدفع'
    check (status in ('بانتظار تأكيد الدفع','تم تأكيد الدفع','تم الشحن','مرفوض')), created_at timestamptz not null default now()
);
create table admins (user_id uuid primary key references auth.users);

create function is_admin() returns boolean language sql security definer stable
set search_path = public as $$ select exists(select 1 from admins where user_id = auth.uid()) $$;

alter table products enable row level security;
alter table orders enable row level security;
alter table admins enable row level security;
create policy read_products on products for select using (true);
create policy admin_products on products for all using (is_admin()) with check (is_admin());
create policy admin_orders on orders for select using (is_admin());
create policy admin_order_status on orders for update using (is_admin()) with check (is_admin());

-- السعر يُحسب هنا، فلا يستطيع العميل تغييره
create function place_order(p_name text, p_phone text, p_address text, p_receipt text, p_items jsonb)
returns bigint language plpgsql security definer set search_path = public as $$
declare item jsonb; p products; q int; lines jsonb := '[]'; sum_total numeric := 0; new_id bigint;
begin
  if jsonb_array_length(p_items) not between 1 and 50 then raise exception 'bad cart'; end if;
  if not exists (select 1 from storage.objects where bucket_id = 'receipts' and name = p_receipt)
    then raise exception 'no receipt'; end if;
  for item in select * from jsonb_array_elements(p_items) loop
    q := (item->>'qty')::int;
    select * into p from products where id = (item->>'id')::bigint and in_stock;
    if not found or q is null or q not between 1 and 20 then raise exception 'bad item'; end if;
    lines := lines || jsonb_build_object('title', p.title, 'qty', q, 'price', p.price);
    sum_total := sum_total + p.price * q;
  end loop;
  insert into orders (name, phone, address, items, total, receipt_path)
  values (p_name, p_phone, p_address, lines, sum_total, p_receipt) returning id into new_id;
  return new_id;
end $$;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
 ('images', 'images', true, 5242880, '{image/jpeg,image/png,image/webp}'),
 ('receipts', 'receipts', false, 5242880, '{image/jpeg,image/png,image/webp}');
create policy admin_images on storage.objects for all
  using (bucket_id = 'images' and is_admin()) with check (bucket_id = 'images' and is_admin());
create policy upload_receipt on storage.objects for insert with check (bucket_id = 'receipts');
create policy admin_receipts on storage.objects for select
  using (bucket_id = 'receipts' and is_admin());
