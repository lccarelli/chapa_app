# Arquitectura y decisiones de diseño

Este documento explica las decisiones técnicas tomadas en el proyecto y el razonamiento detrás de cada una. El objetivo es que cualquier persona que se incorpore al proyecto entienda no solo el *qué* sino el *por qué*.

---

## Supabase como backend

**Decisión:** Usar Supabase (BaaS) en lugar de un backend custom (Spring Boot, Node, etc.)

**Razonamiento:**
- El taller es un negocio pequeño. La prioridad es tiempo de desarrollo, no control total del stack.
- Supabase provee autenticación, base de datos PostgreSQL, autorización por fila (RLS), storage y Edge Functions — todo integrado.
- RLS (Row Level Security) garantiza que cada usuario solo accede a sus propios datos directamente desde la base de datos, sin necesidad de lógica de autorización en el servidor.
- El `anon key` puede usarse de forma segura desde la app móvil: las políticas RLS son el perímetro de seguridad real.

**Trade-off aceptado:**
- Menos control sobre la infraestructura.
- Costo mensual del plan Pro si se necesita escalar.
- Vendor lock-in con Supabase.

---

## Riverpod para estado

**Decisión:** Usar `flutter_riverpod` (FutureProvider, AsyncNotifier, StreamProvider) en lugar de BLoC o Provider simple.

**Razonamiento:**
- Riverpod tiene type-safety en tiempo de compilación: si un provider no existe o cambia su tipo, el error aparece en compilación, no en runtime.
- `FutureProvider` maneja automáticamente los estados loading/error/data — evita boilerplate.
- `AsyncNotifier` permite mutar estado (ej: invitar técnico) y luego invalidar el `FutureProvider` correspondiente para refrescar la lista.
- No hay `BuildContext` en los providers — se pueden testear de forma aislada.

---

## Separación de la capa `lib/db/`

**Decisión:** Todas las queries a Supabase viven en `lib/db/`, separadas de los providers de Riverpod y de la UI.

**Razonamiento:**
- Hace explícito dónde está cada query — fácil de encontrar y auditar.
- Si en el futuro se quiere cambiar de Supabase a otro backend, solo hay que tocar `lib/db/`.
- Los providers en `features/*/providers/` llaman a `lib/db/`, no a Supabase directamente.

**Estructura:**
```
lib/db/
├── supabase_client.dart      # Instancia global + authStateProvider
├── auth_db.dart
├── clients/clients_db.dart
├── jobs/jobs_db.dart
└── technicians/technicians_db.dart
```

---

## Dos roles: owner y technician

**Decisión:** El campo `profiles.role` tiene dos valores posibles: `'owner'` y `'technician'`. No hay tabla de roles separada.

**Razonamiento:**
- La app tiene exactamente dos roles con comportamientos muy distintos.
- Un enum en la columna es simple, legible y suficiente para este caso.
- Extender a más roles en el futuro es trivial: agregar el valor al `check` constraint y definir las políticas RLS correspondientes.

**Implementación:**
```dart
// profile.dart
bool get isOwner => role == 'owner';
bool get isTechnician => role == 'technician';
```

El router (`app_router.dart`) lee el rol del perfil y muestra `OwnerShell` o `TechnicianShell`.

---

## authStateProvider como StreamProvider

**Decisión:** `currentUserProvider` deriva del stream de auth de Supabase en lugar de ser un valor estático.

**Razonamiento:**
- Supabase emite eventos en el stream `onAuthStateChange` cada vez que el usuario se loguea, desloguea o el token se renueva.
- Si `currentUserProvider` fuera un `Provider` simple (no reactivo), el router no se actualizaría automáticamente al iniciar sesión y la app quedaría "trabada" en la pantalla de login aunque el auth haya funcionado.
- Con `StreamProvider`, Riverpod reconstruye automáticamente todos los widgets que dependen de `currentUserProvider` cuando cambia el estado de auth.

```dart
// supabase_client.dart
final authStateProvider = StreamProvider<AuthState>((ref) {
  return supabase.auth.onAuthStateChange;
});

final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.whenOrNull(data: (state) => state.session?.user);
});
```

---

## Edge Function para invitar técnicos

**Decisión:** La invitación de nuevos técnicos se hace via una Edge Function de Supabase, no directamente desde la app.

**Razonamiento:**
- `supabase.auth.admin.inviteUserByEmail()` requiere el `service_role key`.
- El `service_role key` **nunca debe estar en el cliente** (app móvil) — bypasea toda la seguridad RLS.
- La Edge Function corre en el servidor de Supabase, puede usar variables de entorno seguras, y verifica que el llamador sea un owner antes de ejecutar la invitación.

Ver detalle completo en `docs/edge-functions.md`.

---

## Técnicos ligados a auth.users

**Decisión:** La tabla `technicians` usa `id uuid references profiles(id)` como primary key, no una ID propia.

**Razonamiento:**
- Un técnico ES un usuario de la app — tiene login, puede ver sus trabajos, cambiar su perfil.
- Al tener el mismo UUID que `auth.users`, las políticas RLS pueden usar `auth.uid() = id` directamente, sin joins adicionales.
- `profiles` contiene los datos básicos (nombre, teléfono), `technicians` contiene los datos específicos del chapista (especialidad, tarifa, CBU, banco, DNI).

---

## Clients sin auth

**Decisión:** Los clientes (dueños de autos) NO tienen acceso a la app. Son solo registros en la tabla `clients`.

**Razonamiento:**
- El taller maneja la relación con sus clientes por teléfono o en persona.
- Agregar un portal de clientes sería una feature nueva, no parte del MVP.
- Mantiene el modelo de roles simple.

---

## Tema con tokens fijos (static const)

**Decisión:** `ChapaColors` usa `static const` para todos los tokens de color, en lugar de `ThemeExtension` o `InheritedWidget`.

**Razonamiento:**
- La app no tiene selector de tema — hay una identidad visual única del taller.
- `static const` permite usar los colores en cualquier lugar sin necesidad de `context`, incluyendo en `const` widgets — más eficiente.
- Si en el futuro se necesita un tema dinámico, se puede migrar a `ThemeExtension` (como en robot_yoga).
