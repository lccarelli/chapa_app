-- ============================================================
-- CHAPA APP — Schema inicial
-- ============================================================

-- Extensiones
create extension if not exists "uuid-ossp";

-- ────────────────────────────────────────────────────────────
-- PROFILES (extiende auth.users de Supabase)
-- ────────────────────────────────────────────────────────────
create table profiles (
  id         uuid references auth.users(id) on delete cascade primary key,
  role       text not null check (role in ('owner', 'technician')),
  full_name  text not null,
  phone      text,
  created_at timestamptz not null default now()
);

alter table profiles enable row level security;
create policy "Users can read own profile" on profiles for select using (auth.uid() = id);
create policy "Users can update own profile" on profiles for update using (auth.uid() = id);
-- Owner puede ver todos los perfiles
create policy "Owner can read all profiles" on profiles for select
  using (exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'owner'));

-- ────────────────────────────────────────────────────────────
-- TECHNICIANS (ficha del chapista)
-- ────────────────────────────────────────────────────────────
create table technicians (
  id           uuid references profiles(id) on delete cascade primary key,
  specialty    text,
  rate         numeric(10,2),  -- tarifa por trabajo (referencia)
  dni          text,
  notes        text,
  active       boolean not null default true,
  created_at   timestamptz not null default now()
);

alter table technicians enable row level security;
create policy "Owner full access on technicians" on technicians for all
  using (exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'owner'));
create policy "Technician reads own record" on technicians for select using (auth.uid() = id);

-- ────────────────────────────────────────────────────────────
-- CLIENTS (dueños de autos)
-- ────────────────────────────────────────────────────────────
create table clients (
  id         uuid primary key default gen_random_uuid(),
  full_name  text not null,
  phone      text,
  email      text,
  dni        text,
  notes      text,
  created_at timestamptz not null default now()
);

alter table clients enable row level security;
create policy "Owner full access on clients" on clients for all
  using (exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'owner'));

-- ────────────────────────────────────────────────────────────
-- CARS (autos de los clientes)
-- ────────────────────────────────────────────────────────────
create table cars (
  id         uuid primary key default gen_random_uuid(),
  client_id  uuid references clients(id) on delete cascade not null,
  plate      text not null unique,
  brand      text not null,
  model      text not null,
  year       int,
  color      text,
  notes      text,
  created_at timestamptz not null default now()
);

alter table cars enable row level security;
create policy "Owner full access on cars" on cars for all
  using (exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'owner'));

-- ────────────────────────────────────────────────────────────
-- JOBS (órdenes de trabajo)
-- ────────────────────────────────────────────────────────────
create table jobs (
  id               uuid primary key default gen_random_uuid(),
  car_id           uuid references cars(id) not null,
  title            text not null,
  description      text,
  status           text not null default 'pending'
                   check (status in ('pending', 'assigned', 'in_progress', 'completed', 'paid')),
  estimated_price  numeric(10,2),
  final_price      numeric(10,2),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

alter table jobs enable row level security;
create policy "Owner full access on jobs" on jobs for all
  using (exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'owner'));
create policy "Technician reads assigned jobs" on jobs for select
  using (exists (
    select 1 from job_assignments ja
    join profiles p on p.id = auth.uid()
    where ja.job_id = jobs.id and ja.technician_id = auth.uid() and p.role = 'technician'
  ));

-- ────────────────────────────────────────────────────────────
-- JOB ASSIGNMENTS (técnico asignado a un trabajo)
-- ────────────────────────────────────────────────────────────
create table job_assignments (
  id                  uuid primary key default gen_random_uuid(),
  job_id              uuid references jobs(id) on delete cascade not null,
  technician_id       uuid references technicians(id) not null,
  assigned_at         timestamptz not null default now(),
  completed_at        timestamptz,
  technician_payment  numeric(10,2),  -- lo que se le paga al técnico por este trabajo
  notes               text
);

alter table job_assignments enable row level security;
create policy "Owner full access on job_assignments" on job_assignments for all
  using (exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'owner'));
create policy "Technician reads own assignments" on job_assignments for select
  using (technician_id = auth.uid());
create policy "Technician updates own assignments" on job_assignments for update
  using (technician_id = auth.uid());

-- ────────────────────────────────────────────────────────────
-- PAYMENTS (pagos del cliente al taller y del taller al técnico)
-- ────────────────────────────────────────────────────────────
create table payments (
  id             uuid primary key default gen_random_uuid(),
  job_id         uuid references jobs(id) not null,
  technician_id  uuid references technicians(id),
  amount         numeric(10,2) not null,
  payment_type   text not null check (payment_type in ('client_payment', 'technician_payment')),
  method         text check (method in ('cash', 'transfer', 'card')),
  status         text not null default 'pending' check (status in ('pending', 'paid')),
  paid_at        timestamptz,
  notes          text,
  created_at     timestamptz not null default now()
);

alter table payments enable row level security;
create policy "Owner full access on payments" on payments for all
  using (exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'owner'));
create policy "Technician reads own payments" on payments for select
  using (technician_id = auth.uid());

-- ────────────────────────────────────────────────────────────
-- TRIGGER: updated_at en jobs
-- ────────────────────────────────────────────────────────────
create or replace function update_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger jobs_updated_at
  before update on jobs
  for each row execute function update_updated_at();

-- ────────────────────────────────────────────────────────────
-- TRIGGER: crear profile automáticamente al registrarse
-- ────────────────────────────────────────────────────────────
create or replace function handle_new_user()
returns trigger as $$
begin
  insert into profiles (id, role, full_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'role', 'technician'),
    coalesce(new.raw_user_meta_data->>'full_name', new.email)
  );
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_user();
