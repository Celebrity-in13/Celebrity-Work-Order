-- Work Order Suite: Supabase PostgreSQL schema
-- Run this entire file once in Supabase Dashboard -> SQL Editor -> New query.
-- Then create Auth users and add corresponding rows to public.profiles (README explains).

create extension if not exists pgcrypto;
create schema if not exists private;

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('manager','worker')),
  display_name text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.work_orders (
  order_no text primary key,
  notification_no text,
  scheduled_start date,
  scheduled_finish date,
  system_status text,
  order_type text,
  work_center text,
  planner_group text,
  planned_cost numeric(16,2) not null default 0,
  actual_cost numeric(16,2) not null default 0,
  data jsonb not null default '{}'::jsonb,
  updated_by uuid references auth.users(id),
  updated_at timestamptz not null default now()
);

-- Worker-visible projection: contains only fields used by the Worker portal.
create table if not exists public.worker_work_orders (
  order_no text primary key,
  notification_no text,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.maintenance_expenses (
  id uuid primary key default gen_random_uuid(),
  expense_date date not null,
  order_no text,
  category text not null default 'Other',
  amount numeric(16,2) not null check (amount >= 0),
  description text not null default '',
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.worker_updates (
  id uuid primary key default gen_random_uuid(),
  order_no text not null,
  worker_name text not null,
  update_type text not null,
  note text not null,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create index if not exists work_orders_notification_idx on public.work_orders(notification_no);
create index if not exists work_orders_scheduled_idx on public.work_orders(scheduled_start);
create index if not exists worker_work_orders_notification_idx on public.worker_work_orders(notification_no);
create index if not exists maintenance_expenses_date_idx on public.maintenance_expenses(expense_date);
create index if not exists worker_updates_order_idx on public.worker_updates(order_no, created_at desc);
create index if not exists worker_updates_creator_idx on public.worker_updates(created_by);

-- Role helper functions live in a non-exposed schema and read profiles as their owner.
create or replace function private.is_manager()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.user_id = (select auth.uid()) and p.role = 'manager'
  );
$$;

create or replace function private.is_authorized_user()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.user_id = (select auth.uid()) and p.role in ('manager','worker')
  );
$$;

revoke all on schema private from public, anon;
grant usage on schema public to authenticated;
revoke all on function private.is_manager() from public;
revoke all on function private.is_authorized_user() from public;
grant usage on schema private to authenticated;
grant execute on function private.is_manager() to authenticated;
grant execute on function private.is_authorized_user() to authenticated;

-- Enable RLS on every exposed table.
alter table public.profiles enable row level security;
alter table public.work_orders enable row level security;
alter table public.worker_work_orders enable row level security;
alter table public.maintenance_expenses enable row level security;
alter table public.worker_updates enable row level security;

-- Tighten grants: no anonymous/public access.
revoke all on table public.profiles, public.work_orders, public.worker_work_orders,
  public.maintenance_expenses, public.worker_updates from anon, authenticated;
grant select on table public.profiles to authenticated;
grant select, insert, update, delete on table public.work_orders to authenticated;
grant select, insert, update, delete on table public.worker_work_orders to authenticated;
grant select, insert, update, delete on table public.maintenance_expenses to authenticated;
grant select, insert, update, delete on table public.worker_updates to authenticated;

-- Profiles: each signed-in user may read only their own role row.
drop policy if exists "profile_read_self" on public.profiles;
create policy "profile_read_self" on public.profiles
for select to authenticated
using (user_id = (select auth.uid()));

-- Full work-order dataset is Manager-only.
drop policy if exists "manager_read_work_orders" on public.work_orders;
create policy "manager_read_work_orders" on public.work_orders
for select to authenticated using ((select private.is_manager()));
drop policy if exists "manager_insert_work_orders" on public.work_orders;
create policy "manager_insert_work_orders" on public.work_orders
for insert to authenticated with check ((select private.is_manager()));
drop policy if exists "manager_update_work_orders" on public.work_orders;
create policy "manager_update_work_orders" on public.work_orders
for update to authenticated using ((select private.is_manager())) with check ((select private.is_manager()));
drop policy if exists "manager_delete_work_orders" on public.work_orders;
create policy "manager_delete_work_orders" on public.work_orders
for delete to authenticated using ((select private.is_manager()));

-- Worker-safe work-order projection: all authorized users can read; Managers can write.
drop policy if exists "authorized_read_worker_work_orders" on public.worker_work_orders;
create policy "authorized_read_worker_work_orders" on public.worker_work_orders
for select to authenticated using ((select private.is_authorized_user()));
drop policy if exists "manager_insert_worker_work_orders" on public.worker_work_orders;
create policy "manager_insert_worker_work_orders" on public.worker_work_orders
for insert to authenticated with check ((select private.is_manager()));
drop policy if exists "manager_update_worker_work_orders" on public.worker_work_orders;
create policy "manager_update_worker_work_orders" on public.worker_work_orders
for update to authenticated using ((select private.is_manager())) with check ((select private.is_manager()));
drop policy if exists "manager_delete_worker_work_orders" on public.worker_work_orders;
create policy "manager_delete_worker_work_orders" on public.worker_work_orders
for delete to authenticated using ((select private.is_manager()));

-- Maintenance expenses are visible and editable only by Managers.
drop policy if exists "manager_all_maintenance_expenses" on public.maintenance_expenses;
create policy "manager_all_maintenance_expenses" on public.maintenance_expenses
for all to authenticated
using ((select private.is_manager()))
with check ((select private.is_manager()));

-- Workers may add updates and read their own; Managers may read/manage all updates.
drop policy if exists "manager_read_worker_updates" on public.worker_updates;
create policy "manager_read_worker_updates" on public.worker_updates
for select to authenticated using ((select private.is_manager()));
drop policy if exists "worker_read_own_updates" on public.worker_updates;
create policy "worker_read_own_updates" on public.worker_updates
for select to authenticated using (created_by = (select auth.uid()));
drop policy if exists "authorized_insert_worker_updates" on public.worker_updates;
create policy "authorized_insert_worker_updates" on public.worker_updates
for insert to authenticated
with check (created_by = (select auth.uid()) and (select private.is_authorized_user()));
drop policy if exists "manager_delete_worker_updates" on public.worker_updates;
create policy "manager_delete_worker_updates" on public.worker_updates
for delete to authenticated using ((select private.is_manager()));

-- Enable Realtime for shared tables (safe to re-run).
do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='work_orders') then
    alter publication supabase_realtime add table public.work_orders;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='worker_work_orders') then
    alter publication supabase_realtime add table public.worker_work_orders;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='maintenance_expenses') then
    alter publication supabase_realtime add table public.maintenance_expenses;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='worker_updates') then
    alter publication supabase_realtime add table public.worker_updates;
  end if;
end $$;

-- Helpful verification: should show all five tables with RLS enabled.
select schemaname, tablename, rowsecurity
from pg_tables
where schemaname='public'
  and tablename in ('profiles','work_orders','worker_work_orders','maintenance_expenses','worker_updates')
order by tablename;
