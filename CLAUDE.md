# CLAUDE.md — Chapa App

Instrucciones para Claude Code al trabajar en este repositorio.

---

## Antes de escribir código

1. Leer los archivos relevantes antes de proponer cambios.
2. Presentar un plan (archivos a tocar, decisión técnica) y esperar confirmación.
3. Al terminar cada feature, actualizar `README.md` y el archivo de `docs/` correspondiente.

---

## Stack

- Flutter + Riverpod (FutureProvider, AsyncNotifier, StreamProvider)
- Supabase (PostgreSQL + Auth + RLS + Edge Functions)
- **No hay backend custom** — todo va via Supabase SDK o Edge Functions

---

## Comandos

```bash
# Correr la app (simulador iOS)
flutter run --dart-define-from-file=.env.json

# Correr la app (dispositivo físico)
flutter run --dart-define-from-file=.env.json -d <device-id>

# Listar dispositivos
flutter devices

# Tests
flutter test

# Análisis
flutter analyze
```

---

## Arquitectura

**Roles:** `owner` → `OwnerShell`, `technician` → `TechnicianShell`. El router (`app_router.dart`) decide basándose en `profileProvider`.

**Estructura de features:**
```
lib/features/<feature>/
  domain/   # modelos (fromJson)
  providers/ # FutureProvider + AsyncNotifier (llaman a lib/db/)
  ui/        # pages + widgets
```

**Capa DB:**
```
lib/db/
  supabase_client.dart  # instancia global + authStateProvider + currentUserProvider
  auth_db.dart
  <tabla>/              # un archivo por tabla
```

**Regla clave:** los providers NO llaman a Supabase directamente — llaman a `lib/db/`. Esto mantiene las queries centralizadas y auditables.

---

## Supabase

- El `anon key` se usa desde la app. Es seguro — RLS es el perímetro de seguridad.
- El `service_role key` **nunca** va en la app. Solo en Edge Functions.
- Operaciones que requieren `service_role` → Edge Function (ver `docs/edge-functions.md`).

---

## Auth reactivo

`currentUserProvider` debe derivar de `authStateProvider` (StreamProvider):

```dart
final authStateProvider = StreamProvider<AuthState>((ref) {
  return supabase.auth.onAuthStateChange;
});

final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.whenOrNull(data: (state) => state.session?.user);
});
```

Si se hace un `Provider` simple (no reactivo), el router no se actualiza al loguearse.

---

## RLS — Errores comunes

**Error 42P17 (recursión infinita):** Ocurre cuando una política de `profiles` hace subquery a `profiles` para verificar el rol. Solución: función `security definer is_owner()` (ver `docs/database.md`).

---

## Colores

`ChapaColors` en `lib/shared/theme/chapa_theme.dart`. Todos son `static const` — usar directamente sin `context`.

---

## Logging

Usar el package `logger`. Loggear entrada de cada función de DB con parámetros relevantes. No loggear datos sensibles (passwords, tokens).

---

## Workflow de Git

Ver `docs/workflow.md`. Resumen:
- Rama por feature/fix: `feature/<nombre>`, `fix/<nombre>`
- Commits con formato Conventional Commits: `feat(scope): descripción`
- Nunca trabajar directo en `main`
- Actualizar README y docs en el mismo PR

---

## Al agregar un feature nuevo

1. Crear rama `feature/<nombre>`
2. Implementar: `domain/` → `lib/db/` → `providers/` → `ui/`
3. Actualizar `README.md` tabla de features
4. Actualizar `docs/` si hay decisión técnica nueva
5. Hacer commit con mensaje descriptivo
6. Abrir PR
