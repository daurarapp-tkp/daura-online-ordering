-- Daura POS v1 schema. Apply only after the existing Supabase project is restored.
-- Uses separate pos_* tables so the existing customer online-ordering tables are not changed.
create extension if not exists pgcrypto;

create table if not exists public.pos_staff_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  role text not null check (role in ('admin','cashier','waiter')),
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create table if not exists public.pos_tables (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);
create table if not exists public.pos_menu_items (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null,
  price numeric(12,2) not null check(price>=0),
  active boolean not null default true,
  station text not null default 'kitchen' check(station in ('kitchen','bar')),
  created_at timestamptz not null default now()
);
create table if not exists public.pos_orders (
  id uuid primary key default gen_random_uuid(),
  table_id uuid references public.pos_tables(id),
  waiter_id uuid not null references auth.users(id),
  status text not null default 'new' check(status in ('new','accepted','preparing','ready','served','paid','cancelled')),
  total numeric(12,2) not null default 0 check(total>=0),
  notes text,
  payment_method text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.pos_order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.pos_orders(id) on delete cascade,
  menu_item_id uuid references public.pos_menu_items(id),
  item_name text not null,
  category text not null,
  quantity integer not null check(quantity>0),
  unit_price numeric(12,2) not null check(unit_price>=0),
  line_total numeric(12,2) not null check(line_total>=0),
  notes text
);
create index if not exists pos_orders_created_idx on public.pos_orders(created_at desc);
create index if not exists pos_orders_waiter_idx on public.pos_orders(waiter_id,created_at desc);
create index if not exists pos_items_order_idx on public.pos_order_items(order_id);

alter table public.pos_staff_profiles enable row level security;
alter table public.pos_tables enable row level security;
alter table public.pos_menu_items enable row level security;
alter table public.pos_orders enable row level security;
alter table public.pos_order_items enable row level security;

-- Role is stored in Supabase Auth app_metadata (not user-editable user_metadata).
create policy "staff read own profile" on public.pos_staff_profiles for select to authenticated using(user_id=auth.uid());
create policy "staff read active tables" on public.pos_tables for select to authenticated using(active=true);
create policy "staff read active menu" on public.pos_menu_items for select to authenticated using(active=true);
create policy "waiter create own orders" on public.pos_orders for insert to authenticated with check(waiter_id=auth.uid());
create policy "waiter read own and managers read all orders" on public.pos_orders for select to authenticated using(waiter_id=auth.uid() or (auth.jwt()->'app_metadata'->>'role' in ('admin','cashier')));
create policy "managers update orders" on public.pos_orders for update to authenticated using(auth.jwt()->'app_metadata'->>'role' in ('admin','cashier')) with check(auth.jwt()->'app_metadata'->>'role' in ('admin','cashier'));
create policy "waiter add items to own order" on public.pos_order_items for insert to authenticated with check(exists(select 1 from public.pos_orders o where o.id=order_id and o.waiter_id=auth.uid()));
create policy "read own order items or manager items" on public.pos_order_items for select to authenticated using(exists(select 1 from public.pos_orders o where o.id=order_id and (o.waiter_id=auth.uid() or auth.jwt()->'app_metadata'->>'role' in ('admin','cashier'))));

-- Managers may maintain menu and tables; configure their Auth app_metadata.role='admin'.
create policy "admin manage tables" on public.pos_tables for all to authenticated using(auth.jwt()->'app_metadata'->>'role'='admin') with check(auth.jwt()->'app_metadata'->>'role'='admin');
create policy "admin manage menu" on public.pos_menu_items for all to authenticated using(auth.jwt()->'app_metadata'->>'role'='admin') with check(auth.jwt()->'app_metadata'->>'role'='admin');

-- Starter table set. Edit/add as required; all are independent of Restrонp table limits.
insert into public.pos_tables(name,sort_order) values
('Table 1',1),('Table 2',2),('Table 3',3),('Table 4',4),('Table 5',5),
('Table 6',6),('Table 7',7),('Table 8',8),('Table 9',9),('Table 10',10)
on conflict(name) do nothing;

-- Enable realtime updates for cashier order board if not already added.
do $$ begin
  alter publication supabase_realtime add table public.pos_orders;
exception when duplicate_object then null; when undefined_object then null; end $$;