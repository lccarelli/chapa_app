# Chapa App

Aplicación móvil para gestión de trabajos de chapa y pintura. Permite al dueño del taller administrar trabajos, técnicos y clientes. Los técnicos acceden a su vista propia con los trabajos asignados y su perfil de cobro.

---

## Stack

| Capa | Tecnología |
|------|-----------|
| Frontend | Flutter + Riverpod |
| Backend | Supabase (PostgreSQL + Auth + RLS + Edge Functions) |
| Fonts | Google Fonts (Inter) |
| Estado | Riverpod (FutureProvider, AsyncNotifier, StreamProvider) |

---

## Roles

| Rol | Acceso |
|-----|--------|
| `owner` | Dashboard, trabajos, técnicos, clientes, pagos |
| `technician` | Solo sus trabajos asignados + su perfil |

El rol se determina en el campo `profiles.role` y persiste en Supabase. El router de la app decide qué shell mostrar al iniciar sesión.

---

## Estructura del proyecto

```
lib/
├── db/                          # Capa de acceso a Supabase (queries)
│   ├── supabase_client.dart     # Cliente, authStateProvider, currentUserProvider
│   ├── auth_db.dart             # signIn, signOut, getProfile
│   ├── clients/clients_db.dart
│   ├── jobs/jobs_db.dart
│   └── technicians/technicians_db.dart
│
├── features/
│   ├── auth/
│   │   ├── domain/profile.dart
│   │   ├── providers/auth_providers.dart
│   │   └── ui/
│   │       ├── app_router.dart  # Decide qué shell mostrar
│   │       └── login_page.dart
│   │
│   ├── owner/                   # Shell + Dashboard del owner
│   ├── technician/              # Shell + Mis trabajos + Mi perfil (chapista)
│   ├── technicians/             # Lista y gestión de técnicos (vista owner)
│   ├── clients/                 # Lista y gestión de clientes
│   └── jobs/                    # Trabajos (calendario + listado + crear)
│
└── shared/
    ├── config/app_config.dart   # SUPABASE_URL y SUPABASE_ANON_KEY desde dart-define
    └── theme/chapa_theme.dart   # Tokens de color (ChapaColors)

supabase/
├── migrations/
│   └── 001_initial_schema.sql  # Schema completo + RLS + triggers
└── functions/
    └── invite-technician/      # Edge Function (ver docs/edge-functions.md)

docs/
├── architecture.md             # Decisiones de diseño
├── database.md                 # Schema, RLS y migraciones
├── edge-functions.md           # Setup y lógica de las Edge Functions
└── workflow.md                 # Cómo trabajamos con Git y GitHub
```

---

## Setup local

### Requisitos
- Flutter SDK ≥ 3.10
- Cuenta Supabase con proyecto creado
- Xcode (para iOS)

### 1. Clonar y dependencias

```bash
git clone <repo-url>
cd chapa_app
flutter pub get
```

### 2. Variables de entorno

Crear `.env.json` en la raíz (NO commitear — está en .gitignore):

```json
{
  "SUPABASE_URL": "https://tu-proyecto.supabase.co",
  "SUPABASE_ANON_KEY": "eyJ..."
}
```

Obtener estos valores en: Supabase Dashboard → Project Settings → API.

### 3. Aplicar migración de base de datos

En Supabase Dashboard → SQL Editor, ejecutar el contenido de:
```
supabase/migrations/001_initial_schema.sql
```

**Importante:** también aplicar el fix de RLS (ver `docs/database.md` → Sección "Fix recursión infinita").

### 4. Crear usuario owner

En Supabase Dashboard → Authentication → Users → Add user, crear el usuario owner.
Luego en SQL Editor:
```sql
update profiles set role = 'owner', full_name = 'Tu Nombre' where id = '<user-uuid>';
```

### 5. Deploy de Edge Functions

Ver `docs/edge-functions.md` para el proceso completo.

### 6. Correr la app

```bash
# Simulador iOS
flutter run --dart-define-from-file=.env.json

# Dispositivo físico
flutter run --dart-define-from-file=.env.json -d <device-id>

# Ver dispositivos disponibles
flutter devices
```

---

## Features implementados

| Feature | Descripción | Estado |
|---------|-------------|--------|
| Auth | Login/logout con Supabase, routing por rol | ✅ |
| Dashboard | Stats: trabajos activos, pendientes, técnicos, clientes | ✅ |
| Trabajos | Calendario + listado + crear trabajo (cliente nuevo o existente) | ✅ |
| Técnicos | Lista + invitar técnico por email (Edge Function) | ✅ |
| Clientes | Lista + crear cliente con auto | ✅ |
| Mis trabajos | Vista del técnico: trabajos asignados + marcar completado + informe | ✅ |
| Mi perfil | El técnico edita teléfono, especialidad, CBU, banco + cambia password | ✅ |
| Pagos | Módulo en construcción | 🔄 |

---

## Comandos útiles

```bash
flutter pub get          # instalar dependencias
flutter run --dart-define-from-file=.env.json   # correr app
flutter test             # correr tests
flutter analyze          # análisis estático
```

---

## Variables de entorno

| Variable | Dónde obtenerla |
|----------|----------------|
| `SUPABASE_URL` | Supabase → Project Settings → API → Project URL |
| `SUPABASE_ANON_KEY` | Supabase → Project Settings → API → anon public |

El `anon key` es público y seguro de usar en el cliente. No usar el `service_role key` en la app — solo en Edge Functions del lado servidor.

---

## Documentación adicional

- [Arquitectura y decisiones de diseño](docs/architecture.md)
- [Base de datos: schema y RLS](docs/database.md)
- [Edge Functions: setup y lógica](docs/edge-functions.md)
- [Workflow de Git y GitHub](docs/workflow.md)
