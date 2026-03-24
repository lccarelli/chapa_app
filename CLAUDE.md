# CLAUDE.md — Chapa App

Instrucciones para Claude Code al trabajar en este repositorio.
Este archivo define cómo trabajamos juntos: las reglas, los patrones, los razonamientos detrás de cada decisión.
**Todo lo que está acá tiene un "por qué"** — no solo el "qué".

---

## Antes de escribir código

1. **Leer los archivos relevantes** antes de proponer cualquier cambio. Nunca proponer modificaciones a código que no se haya leído.
2. **Presentar un plan** (archivos a tocar, decisión técnica) y esperar confirmación.
3. **Al terminar cada feature**, actualizar `README.md` (tabla de features) y el archivo de `docs/` correspondiente.
4. **Consultar `docs/development-plan.md`** para entender el contexto del feature en curso y la deuda técnica conocida.

---

## Stack

- Flutter + Riverpod (FutureProvider, AsyncNotifier, StreamProvider)
- Supabase (PostgreSQL + Auth + RLS + Edge Functions)
- **No hay backend custom** — todo va via Supabase SDK o Edge Functions

**Por qué este stack para un taller de chapa:**
El taller es un negocio pequeño con 1 owner y pocos técnicos. La prioridad es velocidad de desarrollo y bajo costo de infraestructura — no escalabilidad masiva. Supabase provee todo lo necesario (auth, DB, RLS, serverless functions) sin mantener servidores. Flutter permite una sola base de código para iOS y Android, y además compila a web para el ambiente de test.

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

# Análisis estático (correr siempre antes de commitear)
flutter analyze

# Build web (para deploy de test)
flutter build web \
  --dart-define=SUPABASE_URL=<url> \
  --dart-define=SUPABASE_ANON_KEY=<key>
```

---

## Arquitectura

**Roles:** `owner` → `OwnerShell`, `technician` → `TechnicianShell`.
El router (`app_router.dart`) decide basándose en `profileProvider`.

**Por qué dos roles hardcodeados y no una tabla de roles:**
El taller tiene exactamente dos roles con comportamientos muy distintos. Una tabla de roles sería ingeniería en exceso para este caso. Si en el futuro se necesita un tercer rol, agregar el valor al `check` constraint de PostgreSQL y definir las políticas RLS toma menos de una hora. La simplicidad actual es la decisión correcta para el tamaño del negocio.

**Estructura de features:**
```
lib/features/<feature>/
  domain/   # modelos (fromJson) — sin lógica de negocio
  providers/ # FutureProvider + AsyncNotifier (llaman a lib/db/)
  ui/        # pages + widgets (solo presentación)
```

**Capa DB:**
```
lib/db/
  supabase_client.dart  # instancia global + authStateProvider + currentUserProvider
  auth_db.dart
  <tabla>/              # un archivo por tabla
```

---

## Regla clave de arquitectura: providers → lib/db/ → Supabase

```
UI → Provider → lib/db/<tabla>_db.dart → supabase
```

**Por qué esta separación:**
- Hace explícito dónde está cada query — fácil de auditar
- Si en el futuro se cambia de Supabase a otro backend, solo hay que tocar `lib/db/`
- Los providers quedan limpios: solo orquestan el estado, no escriben queries

**Violación conocida (deuda técnica):**
`myAssignedJobsProvider` en `my_jobs_page.dart` llama a Supabase directamente.
Al refactorizar este feature, mover la query a `lib/db/jobs/jobs_db.dart`.

---

## Patrones de código con ejemplos reales

### Patrón 1: Modelo de dominio

```dart
// lib/features/clients/domain/client.dart
class Client {
  final String id;
  final String fullName;
  final String? phone; // campos opcionales con ?

  const Client({required this.id, required this.fullName, this.phone});

  // fromJson: único punto de mapeo de la DB al dominio
  factory Client.fromJson(Map<String, dynamic> json) => Client(
    id:       json['id'] as String,
    fullName: json['full_name'] as String, // snake_case DB → camelCase Dart
    phone:    json['phone'] as String?,
  );

  // Computed properties van acá, no en la UI
  String get initials { ... }
}
```

**Reglas:**
- Siempre `const` constructor
- Todos los campos `final`
- `fromJson` es el único lugar que conoce los nombres de columna de la DB
- Computed properties (como `initials`, `isOwner`) van en el dominio, no en la UI

---

### Patrón 2: Capa DB

```dart
// lib/db/clients/clients_db.dart
final _log = Logger();

class ClientsDb {
  Future<List<Client>> getAll() async {
    _log.d('[ClientsDb] getAll'); // loggear entrada con parámetros relevantes
    final data = await supabase
        .from('clients')
        .select()
        .order('full_name');
    return (data as List).map((e) => Client.fromJson(e)).toList();
  }

  Future<Client> create({
    required String fullName,
    String? phone,    // parámetros opcionales con ?
  }) async {
    _log.d('[ClientsDb] create fullName=$fullName');
    final data = await supabase.from('clients').insert({
      'full_name': fullName,
      'phone':     phone,    // Supabase ignora nulls automáticamente
    }).select().single();    // .select().single() para obtener el registro creado
    return Client.fromJson(data);
  }
}
```

**Reglas:**
- Logger en cada función con parámetros relevantes (no loggear passwords, tokens, CBU)
- Siempre devolver el modelo de dominio, nunca `Map<String, dynamic>` crudo
- `.select().single()` después de insert para devolver el registro completo
- Joins se escriben como strings de PostgREST: `select('*, cars(plate, brand)')`

---

### Patrón 3: Provider (FutureProvider + AsyncNotifier)

```dart
// lib/features/clients/providers/client_providers.dart

// Provider de acceso a la capa DB — permite testear inyectando un mock
final clientsDbProvider = Provider<ClientsDb>((ref) => ClientsDb());

// FutureProvider: solo lectura, sin efectos secundarios
final clientsProvider = FutureProvider<List<Client>>((ref) {
  return ref.watch(clientsDbProvider).getAll();
});

// AsyncNotifier: para mutaciones (create, update, delete)
class ClientNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {} // estado inicial vacío

  Future<Client?> create({required String fullName, String? phone}) async {
    state = const AsyncLoading();
    Client? result;
    state = await AsyncValue.guard(() async {
      result = await ref.read(clientsDbProvider).create(
        fullName: fullName, phone: phone,
      );
    });
    // Invalidar el FutureProvider para refrescar la lista
    if (!state.hasError) ref.invalidate(clientsProvider);
    return result; // devolver el objeto creado si la UI lo necesita
  }
}

final clientNotifierProvider =
    AsyncNotifierProvider<ClientNotifier, void>(ClientNotifier.new);
```

**Por qué `ref.invalidate()` y no `ref.refresh()`:**
`invalidate()` marca el provider como sucio y lo recalcula la próxima vez que alguien lo observe. `refresh()` lo recalcula inmediatamente aunque nadie lo esté mirando. Para listas que se muestran en pantalla, `invalidate()` es suficiente y más eficiente.

**Por qué `AsyncValue.guard()` y no try/catch:**
`guard()` convierte cualquier excepción en `AsyncError` automáticamente, manteniendo el estado del notifier consistente. Con try/catch manual es fácil olvidar setear `state = AsyncError(...)`.

---

### Patrón 4: UI con Riverpod

```dart
// En un ConsumerWidget o ConsumerStatefulWidget
final clients = ref.watch(clientsProvider);

return clients.when(
  loading: () => const Center(child: CircularProgressIndicator()),
  error: (e, _) => Center(
    child: Text('Error: $e', style: const TextStyle(color: ChapaColors.error)),
  ),
  data: (list) => ListView.builder(...),
);
```

**Por qué `.when()` y no `if (clients.isLoading)` etc.:**
`.when()` es exhaustivo — el compilador obliga a manejar los tres estados. Con ifs manuales es fácil olvidar el estado de error o mostrar datos stale mientras carga.

**Por qué `ref.watch()` en build y `ref.read()` en handlers:**
- `watch()` suscribe el widget al provider — se reconstruye cuando cambia
- `read()` obtiene el valor actual sin suscribirse — para uso en callbacks/handlers donde no queremos reconstrucciones

---

## Supabase

- El `anon key` se usa desde la app. Es seguro — RLS es el perímetro de seguridad real.
- El `service_role key` **nunca va en la app**. Solo en Edge Functions.
- Operaciones que requieren `service_role` → Edge Function (ver `docs/edge-functions.md`).

**Por qué el anon key es seguro en el cliente:**
El anon key solo identifica el proyecto de Supabase. Sin RLS, cualquiera podría leer todos los datos. Con RLS, PostgreSQL evalúa políticas por fila antes de devolver cualquier dato. El anon key sin RLS es un problema; el anon key con RLS correctamente configurado es el diseño oficial de Supabase.

**Reglas de RLS en este proyecto:**
- `owner`: acceso total a todas las tablas (puede leer/escribir todo)
- `technician`: solo puede leer y modificar sus propios datos
- `clients`, `cars`, `jobs`, `payments`: solo el owner puede crear/modificar

---

## Auth reactivo

`currentUserProvider` debe derivar de `authStateProvider` (StreamProvider):

```dart
// lib/db/supabase_client.dart
final authStateProvider = StreamProvider<AuthState>((ref) {
  return supabase.auth.onAuthStateChange;
});

final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.whenOrNull(data: (state) => state.session?.user);
});
```

**Por qué StreamProvider y no un Provider simple:**
Supabase emite eventos cada vez que el usuario se loguea, desloguea o el token se renueva. Con un `Provider` simple, el router no se actualiza al iniciar sesión y la app queda trabada en login aunque el auth haya funcionado. Con `StreamProvider`, Riverpod reconstruye automáticamente todo lo que depende de `currentUserProvider`.

**Por qué `authStateProvider` en `supabase_client.dart` y no en `auth_providers.dart`:**
Es una dependencia transversal — el router, el profileProvider y potencialmente cualquier otro provider necesitan saber si hay un usuario logueado. Ponerlo en `supabase_client.dart` junto al cliente global evita imports circulares.

---

## RLS — Errores comunes

**Error 42P17 (recursión infinita):**
Ocurre cuando una política de `profiles` hace subquery a `profiles` para verificar el rol → consulta la misma tabla que está protegiendo → recursión infinita.

**Solución ya aplicada:** función `security definer is_owner()` (ver `docs/database.md`).

**Cómo detectarlo:** si el login funciona pero `profileProvider` siempre devuelve error, revisar los logs de Supabase. El error 42P17 aparece claramente.

---

## Colores y tema

`ChapaColors` en `lib/shared/theme/chapa_theme.dart`. Todos son `static const` — usar directamente sin `context`.

```dart
// CORRECTO — no necesita context
color: ChapaColors.textPrimary
color: ChapaColors.defaultTheme.primary  // color de marca (gris azulado industrial)

// MAL — innecesariamente complejo para este proyecto
color: Theme.of(context).extension<ChapaColors>()!.primary
```

**Por qué static const y no ThemeExtension dinámica:**
El taller tiene una identidad visual única — no hay modo oscuro, no hay selector de tema. `static const` permite usar colores en widgets `const` (más eficientes) y en cualquier lugar sin necesidad de `context`. Si en el futuro se necesita tema dinámico, migrar a `ThemeExtension` es sencillo porque toda la definición ya está en `ChapaColors`.

**Tokens disponibles:**
- `background` / `surface` / `border` / `borderMid` / `borderStrong` — estructura
- `textPrimary` / `textSecondary` / `textMuted` — jerarquía de texto
- `success` / `warning` / `error` / `info` — semánticos (con variantes `Light` y `Border`)
- `statusPending` / `statusAssigned` / `statusInProgress` / `statusCompleted` / `statusPaid` — estados de trabajo
- `defaultTheme.primary` / `primaryDark` / `primaryLight` — color de marca

---

## Logging

Usar el package `logger`. Instancia por archivo:

```dart
final _log = Logger();

// En cada función de DB:
_log.d('[ClientsDb] create fullName=$fullName');
_log.e('[ClientsDb] getAll ERROR', error: e);
```

**Qué loggear:**
- Entrada de cada función pública de `lib/db/` con parámetros relevantes
- Errores con `_log.e()` incluyendo el objeto de error

**Qué NO loggear:**
- Passwords, tokens, CBU, números de tarjeta
- Datos personales sensibles (DNI, nombre completo en debug) — solo IDs

**Por qué loggear en lib/db/ y no en los providers:**
La capa DB es el punto donde se ejecutan las queries. Loggear ahí permite trazar exactamente qué query se ejecutó, con qué parámetros y cuándo. Los providers son orquestadores — su lógica es visible en el código.

---

## Workflow de Git

Ver `docs/workflow.md`. Resumen:

```bash
# 1. Siempre arrancar desde main actualizado
git checkout main && git pull

# 2. Crear rama para el feature
git checkout -b feature/<nombre>   # ej: feature/payments, feature/job-detail
git checkout -b fix/<nombre>       # ej: fix/profile-loading

# 3. Commits atómicos con Conventional Commits
git commit -m "feat(payments): agregar modelo Payment con fromJson"
git commit -m "feat(payments): crear PaymentsDb con getByJob y create"
git commit -m "feat(payments): agregar PaymentsPage al OwnerShell"
git commit -m "docs: actualizar README con feature de pagos"

# 4. Push y PR
git push -u origin feature/<nombre>
# Abrir PR en GitHub con descripción de qué cambia y cómo probar
```

**Scopes de Conventional Commits para este proyecto:**
- `feat(payments)` / `feat(jobs)` / `feat(auth)` / `feat(clients)` / `feat(technicians)`
- `fix(rls)` / `fix(router)` / `fix(profile)`
- `refactor(db)` — para mover queries al lugar correcto
- `docs` — README, docs/, CLAUDE.md
- `chore` — pubspec, gitignore, configuración

**Regla de commits atómicos:**
Cada commit debe poder revertirse sin romper el resto. Un commit no debe mezclar un feature nuevo con un refactor no relacionado. Si al hacer un feature encontramos deuda técnica, la anotamos en `docs/development-plan.md` y la hacemos en un commit/PR separado.

---

## Al agregar un feature nuevo

1. Crear rama `feature/<nombre>`
2. Consultar `docs/development-plan.md` — ¿está definido el diseño?
3. Implementar en orden: `domain/` → `lib/db/` → `providers/` → `ui/`
4. `flutter analyze` — 0 warnings antes de commitear
5. Actualizar `README.md` tabla de features
6. Actualizar `docs/development-plan.md` si hay decisión técnica nueva
7. Commits descriptivos durante el desarrollo (no un commit gigante al final)
8. Abrir PR con descripción de qué cambia y cómo probar

---

## Próximo feature: Pagos

La tabla `payments` ya existe en la DB. El `OwnerShell` tiene un `_PagosPlaceholder`.

**Diseño acordado:**
- Owner puede registrar pago del cliente al taller (`payment_type: 'client_payment'`)
- Owner puede registrar pago del taller al técnico (`payment_type: 'technician_payment'`)
- Métodos: efectivo, transferencia, tarjeta (`method: 'cash' | 'transfer' | 'card'`)
- Al registrar ambos pagos de un trabajo, el job pasa a `status: 'paid'`

**Archivos a crear:**
```
lib/features/payments/domain/payment.dart
lib/db/payments/payments_db.dart
lib/features/payments/providers/payment_providers.dart
lib/features/payments/ui/payments_page.dart
```

**Modificar:**
- `lib/features/owner/ui/owner_shell.dart` → reemplazar `_PagosPlaceholder` con `PaymentsPage`

**Rama:** `feature/payments`

---

## Decisiones técnicas resumidas

Ver `docs/architecture.md` para el análisis completo. Resumen rápido para referencia:

| Decisión | Alternativa descartada | Por qué esta decisión |
|----------|----------------------|----------------------|
| Supabase como backend | Node/Spring Boot custom | Velocidad de desarrollo, bajo costo, RLS incluido |
| Riverpod | BLoC / Provider simple | Type-safety en compilación, menos boilerplate, testeable sin context |
| `lib/db/` separado | Queries en providers | Centralización, auditabilidad, intercambiabilidad |
| Dos roles hardcodeados | Tabla de roles | YAGNI — el taller tiene exactamente 2 roles |
| `StreamProvider` para auth | `Provider` simple | El router debe reaccionar al cambio de estado de auth |
| Edge Function para invitar | `service_role` en app | La clave service_role nunca debe estar en el cliente |
| `static const` para colores | `ThemeExtension` dinámica | No hay tema dinámico, permite widgets `const` |
