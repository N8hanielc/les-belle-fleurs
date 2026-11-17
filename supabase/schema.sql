-- Les Belle Fleurs: initial schema (from the website plan)

create extension if not exists "pgcrypto";

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  slug text unique not null,
  description text,
  price numeric(10,2) not null,
  size text check (size in ('small','medium','large')),
  dimensions text,
  materials text,
  season text check (season in ('fall','thanksgiving','holiday','winter','spring','summer','everyday')),
  type text check (type in ('door_wreath','door_swag','mantel_garland','centerpiece','other')),
  images text[] not null default '{}',
  status text not null default 'draft' check (status in ('draft','available','reserved','sold','archived')),
  reserved_until timestamptz,
  featured boolean not null default false,
  show_in_past_work boolean not null default true,
  created_at timestamptz not null default now(),
  sold_at timestamptz
);

create table if not exists public.custom_requests (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  email text not null,
  phone text,
  occasion text,
  piece_type text,
  size text,
  door_color text,
  style_notes text,
  inspiration_images text[] not null default '{}',
  gallery_picks jsonb not null default '[]', -- [{product_id, note}]
  budget_range text,
  needed_by date,
  delivery_method text check (delivery_method in ('ship','pickup','local_delivery')),
  zip text,
  reference_product_id uuid references public.products(id) on delete set null,
  status text not null default 'new' check (status in ('new','quoted','deposit_paid','in_progress','ready','completed','declined')),
  quote_amount numeric(10,2),
  deposit_amount numeric(10,2),
  stripe_invoice_id text,
  admin_notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  product_id uuid references public.products(id) on delete set null,
  custom_request_id uuid references public.custom_requests(id) on delete set null,
  customer_name text not null,
  customer_email text not null,
  customer_phone text,
  delivery_method text not null check (delivery_method in ('ship','pickup','local_delivery')),
  shipping_address jsonb,
  subtotal numeric(10,2) not null,
  shipping numeric(10,2) not null default 0,
  tax numeric(10,2) not null default 0,
  total numeric(10,2) not null,
  stripe_session_id text unique,
  payment_status text not null default 'pending' check (payment_status in ('pending','paid','refunded','failed')),
  fulfillment_status text not null default 'paid' check (fulfillment_status in ('paid','preparing','shipped','ready_for_pickup','delivered')),
  tracking_number text,
  created_at timestamptz not null default now()
);

create table if not exists public.subscribers (
  id uuid primary key default gen_random_uuid(),
  email text unique not null,
  phone text,
  sms_opt_in boolean not null default false,
  source text,
  created_at timestamptz not null default now()
);

create table if not exists public.settings (
  id int primary key default 1 check (id = 1),
  announcement_text text,
  announcement_on boolean not null default true,
  order_cutoffs jsonb not null default '[]',
  shipping_rates jsonb not null default '{"small":25,"medium":35,"large":45}',
  local_delivery_fee numeric(10,2) not null default 20,
  local_delivery_zips text[] not null default '{}',
  pickup_instructions text
);
insert into public.settings (id, announcement_text)
values (1, 'Handcrafted in Potomac, Maryland · Now booking custom holiday pieces through December 5')
on conflict (id) do nothing;

create table if not exists public.site_content (
  key text primary key,            -- e.g. 'home.hero', 'story.body', 'faq'
  content jsonb not null default '{}',
  updated_at timestamptz not null default now()
);

-- Row level security: public can read the storefront and submit forms; everything else is admin-only (service role / authenticated owner)
alter table public.products enable row level security;
alter table public.custom_requests enable row level security;
alter table public.orders enable row level security;
alter table public.subscribers enable row level security;
alter table public.settings enable row level security;
alter table public.site_content enable row level security;

drop policy if exists "public read products" on public.products;
create policy "public read products" on public.products for select using (status <> 'draft');
drop policy if exists "public read settings" on public.settings;
create policy "public read settings" on public.settings for select using (true);
drop policy if exists "public read content" on public.site_content;
create policy "public read content" on public.site_content for select using (true);
drop policy if exists "public submit requests" on public.custom_requests;
create policy "public submit requests" on public.custom_requests for insert with check (true);
drop policy if exists "public subscribe" on public.subscribers;
create policy "public subscribe" on public.subscribers for insert with check (true);

drop policy if exists "owner all products" on public.products;
create policy "owner all products" on public.products for all to authenticated using (true) with check (true);
drop policy if exists "owner all requests" on public.custom_requests;
create policy "owner all requests" on public.custom_requests for all to authenticated using (true) with check (true);
drop policy if exists "owner all orders" on public.orders;
create policy "owner all orders" on public.orders for all to authenticated using (true) with check (true);
drop policy if exists "owner all subscribers" on public.subscribers;
create policy "owner all subscribers" on public.subscribers for all to authenticated using (true) with check (true);
drop policy if exists "owner all settings" on public.settings;
create policy "owner all settings" on public.settings for all to authenticated using (true) with check (true);
drop policy if exists "owner all content" on public.site_content;
create policy "owner all content" on public.site_content for all to authenticated using (true) with check (true);

-- Photo storage: public bucket for product and site photos, private bucket for customer inspiration uploads
insert into storage.buckets (id, name, public) values ('product-images','product-images', true) on conflict (id) do nothing;
insert into storage.buckets (id, name, public) values ('inspiration-uploads','inspiration-uploads', false) on conflict (id) do nothing;
