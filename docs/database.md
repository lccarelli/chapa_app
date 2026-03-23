# Base de datos: Schema y RLS

---

## Tablas

### `profiles`
Extiende `auth.users`. Todo usuario de la app (owner o técnico) tiene un perfil.

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | uuid (PK, FK → auth.users) | Mismo ID que el usuario de auth |
| `role` | text | `'owner'` o `'technician'` |
| `full_name` | text | Nombre completo |
| `phone` | text? | Teléfono |
| `created_at` | timestamptz | Automático |

### `technicians`
Datos específicos del chapista. Comparte ID con `profiles`.

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | uuid (PK, FK → profiles) | Mismo UUID que el usuario |
| `specialty` | text? | Especialidad (ej: Chapa, Pintura) |
| `rate` | numeric(10,2)? | Tarifa de referencia por trabajo |
| `dni` | text? | DNI del técnico |
| `cbu` | text? | CBU o alias para transferencia |
| `bank_name` | text? | Nombre del banco |
| `notes` | text? | Notas internas |
| `active` | boolean | Si aparece en la lista activa |
| `created_at` | timestamptz | Automático |

### `clients`
Dueños de autos. No tienen acceso a la app (no son auth users).

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | uuid (PK, auto) | |
| `full_name` | text | |
| `phone` | text? | |
| `email` | text? | |
| `dni` | text? | |
| `notes` | text? | |
| `created_at` | timestamptz | |

### `cars`
Autos de los clientes. Un cliente puede tener varios autos.

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | uuid (PK, auto) | |
| `client_id` | uuid (FK → clients) | |
| `plate` | text (unique) | Patente |
| `brand` | text | Marca |
| `model` | text | Modelo |
| `year` | int? | Año |
| `color` | text? | |
| `notes` | text? | |

### `jobs`
Órdenes de trabajo. Un trabajo está asociado a un auto.

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | uuid (PK, auto) | |
| `car_id` | uuid (FK → cars) | |
| `title` | text | Descripción corta del trabajo |
| `description` | text? | Detalle |
| `status` | text | `pending`, `assigned`, `in_progress`, `completed`, `paid` |
| `estimated_price` | numeric? | Precio estimado |
| `final_price` | numeric? | Precio final acordado |
| `created_at` / `updated_at` | timestamptz | `updated_at` se actualiza con trigger |

### `job_assignments`
Asignación de un técnico a un trabajo. Permite múltiples técnicos por trabajo.

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | uuid (PK, auto) | |
| `job_id` | uuid (FK → jobs) | |
| `technician_id` | uuid (FK → technicians) | |
| `assigned_at` | timestamptz | |
| `completed_at` | timestamptz? | Cuándo marcó completado el técnico |
| `technician_payment` | numeric? | Lo que se le paga al técnico por este trabajo |
| `report` | text? | Informe del técnico al completar |
| `notes` | text? | Notas del owner |

### `payments`
Pagos del cliente al taller y del taller al técnico.

| Columna | Tipo | Descripción |
|---------|------|-------------|
| `id` | uuid (PK, auto) | |
| `job_id` | uuid (FK → jobs) | |
| `technician_id` | uuid? (FK → technicians) | Solo para pagos al técnico |
| `amount` | numeric | |
| `payment_type` | text | `'client_payment'` o `'technician_payment'` |
| `method` | text? | `'cash'`, `'transfer'`, `'card'` |
| `status` | text | `'pending'` o `'paid'` |
| `paid_at` | timestamptz? | |
| `notes` | text? | |

---

## Row Level Security (RLS)

Todas las tablas tienen RLS habilitado. Las políticas siguen un patrón simple:

- **Owner**: acceso total (`for all`) a todas las tablas.
- **Technician**: acceso de lectura a sus propios datos, escritura limitada (ej: puede actualizar su asignación al completar un trabajo).

### Fix: Recursión infinita en profiles

**Problema:** La política "Owner can read all profiles" hacía una subquery a `profiles` para verificar si el usuario es owner → consulta la misma tabla que está protegiendo → recursión infinita → error PostgreSQL `42P17`.

**Solución:** Crear una función `security definer` que puede leer `profiles` sin que la política de RLS se aplique a sí misma:

```sql
create or replace function is_owner()
returns boolean
language sql security definer stable as $$
  select exists (
    select 1 from profiles where id = auth.uid() and role = 'owner'
  );
$$;

-- Reemplazar la política problemática:
drop policy if exists "Owner can read all profiles" on profiles;
create policy "Owner can read all profiles" on profiles
  for select using (is_owner());
```

**Aplicar en:** Supabase Dashboard → SQL Editor.

---

## Triggers

### `update_updated_at`
Actualiza `jobs.updated_at` automáticamente antes de cada UPDATE.

```sql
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
```

### `handle_new_user`
Al crearse un nuevo usuario en `auth.users`, crea automáticamente su fila en `profiles`. Lee el rol y nombre del `user_metadata` del invite.

```sql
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
```

---

## Migraciones

Las migraciones están en `supabase/migrations/` ordenadas por número:

| Archivo | Descripción |
|---------|-------------|
| `001_initial_schema.sql` | Schema completo, RLS, triggers |

**Regla:** nunca modificar un archivo de migración ya aplicado en producción. Cada cambio de schema es un archivo nuevo numerado.

---

## Diagrama de relaciones

```
auth.users
    │
    ├─── profiles (1:1)
    │        │
    │        └─── technicians (1:1, solo si role='technician')
    │
clients
    │
    └─── cars (1:N)
             │
             └─── jobs (1:N)
                      │
                      ├─── job_assignments (N:M con technicians)
                      └─── payments (1:N)
```
