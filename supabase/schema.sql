-- ============================================================================
-- JoCleanCare PostgreSQL Schema + Row-Level Security (RBAC) + Seed Data
-- Jalankan 1x di Supabase Dashboard -> SQL Editor -> New Query -> Run
-- ============================================================================

-- 1. PROFILES & ROLE-BASED ACCESS CONTROL (RBAC)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique not null,
  full_name text not null default 'Pengguna JoClean',
  phone_number text default '',
  city_area text default 'Sleman, DI Yogyakarta',
  role text not null default 'customer' check (role in ('customer', 'mitra', 'admin')),
  is_active boolean not null default true,
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select
    lower(coalesce(auth.jwt() ->> 'email', '')) = 'alfarezeljopalino1@gmail.com'
    or exists (
      select 1 from public.profiles
      where id = auth.uid() and role = 'admin'
    );
$$;

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  user_email text;
  user_role text;
  display_name text;
begin
  user_email := lower(coalesce(new.email, ''));
  if user_email = 'alfarezeljopalino1@gmail.com' then
    user_role := 'admin';
  else
    user_role := coalesce(nullif(new.raw_user_meta_data ->> 'role', ''), 'customer');
    if user_role not in ('customer', 'mitra') then
      user_role := 'customer';
    end if;
  end if;

  display_name := coalesce(
    nullif(new.raw_user_meta_data ->> 'full_name', ''),
    nullif(new.raw_user_meta_data ->> 'name', ''),
    split_part(user_email, '@', 1),
    'Pengguna JoClean'
  );

  insert into public.profiles (id, email, full_name, phone_number, city_area, role, avatar_url)
  values (
    new.id,
    user_email,
    display_name,
    coalesce(new.raw_user_meta_data ->> 'phone_number', ''),
    coalesce(new.raw_user_meta_data ->> 'city_area', 'Sleman, DI Yogyakarta'),
    user_role,
    new.raw_user_meta_data ->> 'avatar_url'
  )
  on conflict (id) do update set
    email = excluded.email,
    full_name = coalesce(nullif(excluded.full_name, ''), public.profiles.full_name),
    avatar_url = coalesce(excluded.avatar_url, public.profiles.avatar_url),
    updated_at = now();

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_auth_user();

-- 2. SERVICES CATALOG
create table if not exists public.services (
  id text primary key,
  title text not null,
  category text not null,
  base_price integer not null,
  price_unit text not null default 'per paket',
  estimated_hours numeric(4,2) not null default 1.5,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- 3. CLEANERS / MITRA ARMADA
create table if not exists public.cleaners (
  id text primary key,
  email text unique,
  name text not null,
  role_title text not null default 'Mitra Kebersihan',
  phone_number text default '',
  sub_cluster text not null default 'sleman',
  zone_detail text default 'Sleman',
  is_on_duty boolean not null default false,
  verification_status text not null default 'pending' check (verification_status in ('pending', 'verified', 'suspended')),
  rating numeric(3,2) not null default 0.0,
  total_jobs integer not null default 0,
  experience_years integer not null default 1,
  completion_rate numeric(5,2) not null default 100.0,
  wallet_balance integer not null default 0,
  bank_account text default 'Belum diisi',
  is_verified_police_record boolean not null default false,
  is_health_check_passed boolean not null default false,
  avatar_initials text not null default 'JC',
  created_at timestamptz not null default now()
);

-- 4. ORDERS & BOOKINGS (TERMASUK PREDIKSI ML)
create table if not exists public.orders (
  order_id text primary key,
  user_id text,
  customer_name text not null,
  customer_email text,
  customer_phone text default '-',
  service_title text not null,
  property_label text not null default 'Order Reguler',
  schedule_time text not null default 'Hari ini',
  address text not null default 'DI Yogyakarta',
  zone text not null default 'sleman',
  total_price integer not null default 0,
  cleaner_id text default 'cleaner_default',
  cleaner_name text default 'Menunggu Penugasan',
  cleaner_snapshot jsonb not null default '{}'::jsonb,
  status text not null default 'confirmed',
  payment_status text not null default 'paid',
  payment_method text not null default 'QRIS Real-Time',
  xendit_ref text,
  is_assigned boolean not null default false,
  is_cancelled boolean not null default false,
  warranty_status text not null default 'none',
  inspection_passed boolean not null default false,
  photos_count integer not null default 0,
  notes text,
  discount_code text,
  chat_messages jsonb not null default '[]'::jsonb,
  ml_predicted_duration_min integer,
  ml_cancel_risk_score numeric(5,4),
  ml_cancel_risk_label text,
  created_at timestamptz not null default now()
);

-- 5. CUSTOMERS DIRECTORY CACHE (UNTUK ANALITIK & TARGET PROMO)
create table if not exists public.customers (
  uid text primary key,
  full_name text not null,
  email text not null,
  phone_number text default '',
  city_area text default 'DI Yogyakarta',
  total_orders integer not null default 0,
  total_spent integer not null default 0,
  joined_at text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- 6. VOUCHERS, REWARDS, PAYOUTS, BULK ORDERS, INCIDENTS, TICKETS, AUDIT LOGS
create table if not exists public.vouchers (
  id text primary key,
  code text unique not null,
  title text not null,
  is_percentage boolean not null default true,
  discount_value integer not null default 10,
  min_order integer not null default 0,
  usage_count integer not null default 0,
  usage_limit integer not null default 100,
  is_active boolean not null default true,
  expires_at text default '2026-12-31',
  target_segment text default 'Semua Pengguna',
  target_customer_email text,
  created_at timestamptz not null default now()
);

create table if not exists public.rewards (
  id text primary key,
  title text not null,
  points_required integer not null default 100,
  is_active boolean not null default true,
  raw_data jsonb not null default '{}'::jsonb
);

create table if not exists public.payouts (
  id text primary key,
  cleaner_id text not null,
  cleaner_name text not null,
  gross_amount integer not null,
  platform_fee_pct integer not null default 0,
  net_amount integer not null,
  destination text not null,
  requested_at text not null,
  status text not null default 'pending',
  created_at timestamptz not null default now()
);

create table if not exists public.bulk_orders (
  id text primary key,
  property_name text not null,
  owner_name text not null,
  owner_phone text default '-',
  zone text not null default 'sleman',
  room_count integer not null default 5,
  turnover_date text,
  discount_pct integer not null default 20,
  net_total integer not null,
  assigned_cleaners integer not null default 0,
  status text not null default 'pending',
  created_at timestamptz not null default now()
);

create table if not exists public.incidents (
  id text primary key,
  property_name text not null,
  room text default '-',
  issue text not null,
  reported_by text default 'Mitra',
  priority text default 'Sedang',
  status text not null default 'waiting',
  reported_at text,
  assigned_technician text,
  created_at timestamptz not null default now()
);

create table if not exists public.tickets (
  id text primary key,
  customer_name text not null,
  customer_email text,
  subject text not null,
  status text not null default 'open',
  admin_reply text,
  ml_category text,
  ml_confidence numeric(5,4),
  messages jsonb not null default '[]'::jsonb,
  updated_at text,
  created_at timestamptz not null default now()
);

create table if not exists public.audit_logs (
  id text primary key,
  timestamp_label text not null,
  admin_name text not null,
  action text not null,
  target_id text,
  details text,
  level text not null default 'info',
  created_at timestamptz not null default now()
);

create table if not exists public.app_state_meta (
  id integer primary key default 1,
  version bigint not null default 2,
  aqi_config jsonb not null default '{"isEnabled":false,"zoneLabel":"","aqiScore":0,"humidityPct":0,"recommendedService":"","headline":""}'::jsonb,
  updated_at timestamptz not null default now()
);

-- 7. DATASET TRAINING MACHINE LEARNING (DURASI & RISIKO PEMBATALAN)
create table if not exists public.ml_training_orders (
  id serial primary key,
  area_m2 numeric(6,2) not null,
  property_type_idx integer not null,
  stain_level_idx integer not null,
  furnishing_idx integer not null,
  has_bathroom integer not null,
  cleaners_count integer not null default 1,
  lead_time_hours numeric(6,2) not null default 12.0,
  price_idr integer not null default 65000,
  is_weekend integer not null default 0,
  actual_duration_min integer not null,
  was_cancelled integer not null default 0,
  source text not null default 'historical_diy',
  created_at timestamptz not null default now()
);

-- ============================================================================
-- SEED DATA RESMI: 7 LAYANAN + META + 32 RECORD HISTORIS ML YOGYAKARTA
-- ============================================================================
insert into public.app_state_meta (id, version)
values (1, 2)
on conflict (id) do nothing;

insert into public.services (id, title, category, base_price, price_unit, estimated_hours, is_active) values
  ('cat_kos', 'Pembersihan Kamar Kos', 'Mahasiswa / Kos', 35000, 'per kamar', 1.5, true),
  ('cat_rumah', 'Pembersihan Rumah Tingkat / Keluarga', 'Harian / Rutin', 85000, 'per paket', 3.5, true),
  ('cat_deep', 'Deep Cleaning Ekstra Higienis', 'Intensif', 120000, 'per ruang', 4.5, true),
  ('cat_pindahan', 'Pindahan Kos / Rumah (Move-in / Move-out)', 'Pindahan', 120000, 'per unit', 5.0, true),
  ('cat_ac', 'Cuci AC & Alat Elektronik Rumah', 'Perawatan Elektronik', 65000, 'per unit', 1.5, true),
  ('cat_setrika', 'Setrika Rapi Express', 'Perawatan Pakaian', 30000, 'per keranjang', 1.5, true),
  ('cat_kasur', 'Vakum Hydro Tungau Kasur & Sofa', 'Sanitasi Kasur & Sofa', 60000, 'per item', 1.5, true)
on conflict (id) do nothing;

insert into public.ml_training_orders
  (area_m2, property_type_idx, stain_level_idx, furnishing_idx, has_bathroom, cleaners_count, lead_time_hours, price_idr, is_weekend, actual_duration_min, was_cancelled)
select * from (values
  (12, 0, 0, 0, 0, 1, 24.0, 35000, 0, 42, 0),
  (14, 0, 0, 1, 1, 1, 18.0, 55000, 0, 68, 0),
  (16, 0, 1, 1, 1, 1, 10.0, 65000, 1, 82, 0),
  (18, 0, 1, 2, 1, 1, 2.0,  75000, 1, 98, 1),
  (20, 1, 0, 1, 1, 1, 36.0, 65000, 0, 80, 0),
  (22, 1, 1, 1, 1, 1, 12.0, 80000, 0, 96, 0),
  (24, 1, 2, 2, 1, 1, 3.0,  110000, 1, 134, 1),
  (28, 1, 1, 2, 1, 1, 48.0, 90000, 0, 118, 0),
  (32, 1, 2, 1, 1, 1, 2.5,  115000, 0, 138, 1),
  (35, 2, 0, 1, 1, 1, 72.0, 85000, 0, 112, 0),
  (42, 2, 1, 1, 1, 1, 20.0, 110000, 1, 145, 0),
  (48, 2, 1, 2, 1, 1, 4.0,  125000, 1, 168, 1),
  (54, 2, 2, 2, 1, 2, 24.0, 160000, 0, 185, 0),
  (60, 2, 1, 1, 1, 2, 16.0, 145000, 0, 172, 0),
  (68, 3, 1, 1, 1, 2, 30.0, 170000, 0, 198, 0),
  (75, 3, 2, 2, 1, 2, 1.5,  210000, 1, 248, 1),
  (82, 3, 1, 2, 1, 2, 40.0, 195000, 0, 232, 0),
  (90, 3, 2, 2, 1, 2, 5.0,  235000, 1, 276, 1),
  (15, 0, 2, 1, 1, 1, 6.0,  75000, 0, 94, 0),
  (19, 0, 1, 0, 0, 1, 30.0, 45000, 0, 56, 0),
  (26, 1, 0, 2, 1, 1, 14.0, 80000, 1, 95, 0),
  (30, 1, 2, 2, 1, 1, 1.0,  115000, 1, 146, 1),
  (40, 2, 0, 0, 1, 1, 28.0, 90000, 0, 108, 0),
  (46, 2, 2, 1, 1, 1, 12.0, 140000, 0, 166, 0),
  (52, 2, 1, 2, 0, 2, 3.0,  120000, 1, 134, 1),
  (65, 3, 0, 1, 1, 2, 48.0, 150000, 0, 174, 0),
  (72, 3, 1, 2, 1, 2, 2.0,  185000, 1, 218, 1),
  (85, 3, 2, 1, 1, 2, 22.0, 215000, 0, 245, 0),
  (10, 0, 0, 0, 0, 1, 16.0, 30000, 0, 38, 0),
  (25, 0, 2, 2, 1, 1, 2.5,  95000, 0, 124, 1),
  (50, 2, 2, 2, 1, 2, 26.0, 155000, 0, 180, 0),
  (95, 3, 2, 2, 1, 2, 1.5,  250000, 1, 290, 1)
) as v(area_m2, property_type_idx, stain_level_idx, furnishing_idx, has_bathroom, cleaners_count, lead_time_hours, price_idr, is_weekend, actual_duration_min, was_cancelled)
where not exists (select 1 from public.ml_training_orders limit 1);

-- ============================================================================
-- AKTIFKAN ROW LEVEL SECURITY (RLS) & POLICIES HAK AKSES
-- ============================================================================
alter table public.profiles enable row level security;
alter table public.services enable row level security;
alter table public.cleaners enable row level security;
alter table public.orders enable row level security;
alter table public.customers enable row level security;
alter table public.vouchers enable row level security;
alter table public.rewards enable row level security;
alter table public.payouts enable row level security;
alter table public.bulk_orders enable row level security;
alter table public.incidents enable row level security;
alter table public.tickets enable row level security;
alter table public.audit_logs enable row level security;
alter table public.app_state_meta enable row level security;
alter table public.ml_training_orders enable row level security;

-- Profiles: user hanya kelola profil sendiri (kecuali admin)
drop policy if exists "profiles_select_own_or_admin" on public.profiles;
create policy "profiles_select_own_or_admin" on public.profiles
  for select using (auth.uid() = id or public.is_admin());

drop policy if exists "profiles_update_own_or_admin" on public.profiles;
create policy "profiles_update_own_or_admin" on public.profiles
  for update using (auth.uid() = id or public.is_admin())
  with check (auth.uid() = id or public.is_admin());

-- Public / Authenticated read catalogs & ML dataset
drop policy if exists "services_read_all" on public.services;
create policy "services_read_all" on public.services for select using (true);
drop policy if exists "services_admin_write" on public.services;
create policy "services_admin_write" on public.services for all using (public.is_admin());

drop policy if exists "vouchers_read_all" on public.vouchers;
create policy "vouchers_read_all" on public.vouchers for select using (true);
drop policy if exists "vouchers_admin_write" on public.vouchers;
create policy "vouchers_admin_write" on public.vouchers for all using (public.is_admin());

drop policy if exists "rewards_read_all" on public.rewards;
create policy "rewards_read_all" on public.rewards for select using (true);
drop policy if exists "rewards_admin_write" on public.rewards;
create policy "rewards_admin_write" on public.rewards for all using (public.is_admin());

drop policy if exists "ml_training_read_all" on public.ml_training_orders;
create policy "ml_training_read_all" on public.ml_training_orders for select using (true);
drop policy if exists "ml_training_admin_write" on public.ml_training_orders;
create policy "ml_training_admin_write" on public.ml_training_orders for all using (public.is_admin());

drop policy if exists "meta_read_all" on public.app_state_meta;
create policy "meta_read_all" on public.app_state_meta for select using (true);
drop policy if exists "meta_admin_write" on public.app_state_meta;
create policy "meta_admin_write" on public.app_state_meta for all using (public.is_admin());

-- Cleaners: verified visible; mitra can register own pending row; admin controls all
drop policy if exists "cleaners_read_verified_or_own" on public.cleaners;
create policy "cleaners_read_verified_or_own" on public.cleaners
  for select using (
    verification_status = 'verified'
    or lower(coalesce(email, '')) = lower(coalesce(auth.jwt() ->> 'email', ''))
    or public.is_admin()
  );

drop policy if exists "cleaners_insert_self_pending" on public.cleaners;
create policy "cleaners_insert_self_pending" on public.cleaners
  for insert with check (
    public.is_admin()
    or (auth.uid() is not null and verification_status = 'pending')
  );

drop policy if exists "cleaners_admin_manage" on public.cleaners;
create policy "cleaners_admin_manage" on public.cleaners
  for update using (public.is_admin());

-- Orders: Customer sees own orders; Verified Mitra & Admin see orders
drop policy if exists "orders_role_select" on public.orders;
create policy "orders_role_select" on public.orders
  for select using (
    public.is_admin()
    or user_id = auth.uid()::text
    or lower(coalesce(customer_email, '')) = lower(coalesce(auth.jwt() ->> 'email', ''))
    or exists (
      select 1 from public.cleaners c
      where lower(coalesce(c.email, '')) = lower(coalesce(auth.jwt() ->> 'email', ''))
        and c.verification_status = 'verified'
    )
  );

drop policy if exists "orders_customer_insert" on public.orders;
create policy "orders_customer_insert" on public.orders
  for insert with check (auth.uid() is not null or public.is_admin());

drop policy if exists "orders_role_update" on public.orders;
create policy "orders_role_update" on public.orders
  for update using (
    public.is_admin()
    or user_id = auth.uid()::text
    or exists (
      select 1 from public.cleaners c
      where lower(coalesce(c.email, '')) = lower(coalesce(auth.jwt() ->> 'email', ''))
        and c.verification_status = 'verified'
    )
  );

-- Tickets, customers, payouts, bulk_orders, incidents, audit_logs
drop policy if exists "tickets_own_or_admin" on public.tickets;
create policy "tickets_own_or_admin" on public.tickets
  for select using (
    public.is_admin()
    or lower(coalesce(customer_email, '')) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
drop policy if exists "tickets_insert_auth" on public.tickets;
create policy "tickets_insert_auth" on public.tickets for insert with check (auth.uid() is not null);
drop policy if exists "tickets_admin_update" on public.tickets;
create policy "tickets_admin_update" on public.tickets for update using (public.is_admin());

drop policy if exists "customers_own_or_admin" on public.customers;
create policy "customers_own_or_admin" on public.customers
  for select using (public.is_admin() or uid = auth.uid()::text);
drop policy if exists "customers_admin_write" on public.customers;
create policy "customers_admin_write" on public.customers for all using (public.is_admin());

drop policy if exists "payouts_mitra_or_admin" on public.payouts;
create policy "payouts_mitra_or_admin" on public.payouts for all using (public.is_admin());

drop policy if exists "bulk_orders_admin" on public.bulk_orders;
create policy "bulk_orders_admin" on public.bulk_orders for all using (public.is_admin());

drop policy if exists "incidents_admin" on public.incidents;
create policy "incidents_admin" on public.incidents for all using (public.is_admin());

drop policy if exists "audit_logs_admin" on public.audit_logs;
create policy "audit_logs_admin" on public.audit_logs for select using (public.is_admin());

-- ============================================================================
-- EXPLICIT POSTGRES SCHEMA & TABLE PRIVILEGES (WAJIB UNTUK SERVICE_ROLE/AUTH)
-- ============================================================================
grant usage on schema public to anon, authenticated, service_role;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant select on public.services, public.vouchers, public.rewards, public.ml_training_orders, public.app_state_meta to anon, authenticated;
grant select, insert, update on public.profiles, public.cleaners, public.orders, public.tickets, public.customers to authenticated;

