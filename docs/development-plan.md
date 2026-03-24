# Plan de Desarrollo — Chapa App

Este documento es el mapa de ruta del proyecto. Se actualiza con cada feature terminado.

---

## Estado actual

| Feature | Estado |
|---------|--------|
| Auth (login/logout, routing por rol) | ✅ completo |
| Dashboard owner (stats) | ✅ completo |
| Trabajos (calendario + listado + crear) | ✅ completo |
| Técnicos (lista + invitar via Edge Function) | ✅ completo |
| Clientes (lista + crear con auto) | ✅ completo |
| Mis trabajos (vista técnico + marcar completado) | ✅ completo |
| Mi perfil (técnico: editar datos + cambiar password) | ✅ completo |
| **Pagos** | 🔄 en construcción |

---

## Próximo: Módulo de Pagos

### Objetivo
El owner puede registrar pagos del cliente al taller y del taller al técnico, directamente desde un trabajo.

### Flujo
1. Owner toca un trabajo completado
2. Ve botón "Registrar pago del cliente"
3. Ingresa monto, método (efectivo / transferencia / tarjeta), notas
4. Puede también registrar el pago al técnico (`technician_payment`)
5. Al registrar ambos pagos, el trabajo pasa a status `paid`

### Archivos a crear / modificar
```
lib/features/payments/
  domain/payment.dart          # modelo Payment con fromJson
  providers/payment_providers.dart
  ui/payments_page.dart        # vista owner: lista de pagos pendientes

lib/db/payments/
  payments_db.dart             # getByJob(), create()
```

Modificar:
- `lib/features/owner/ui/owner_shell.dart` → reemplazar `_PagosPlaceholder` con `PaymentsPage`

### Rama
```bash
git checkout -b feature/payments
```

---

## Deuda técnica

| Problema | Archivo | Prioridad |
|----------|---------|-----------|
| `myAssignedJobsProvider` llama a Supabase directo (violación arquitectura) | `my_jobs_page.dart:8` | Media |
| Al tocar un trabajo en `JobsPage` no pasa nada — sin detalle | `jobs_page.dart` | Alta |
| No hay UI para asignar técnico a trabajo | `jobs_page.dart` | Alta |
| Sin filtros en listado de trabajos | `jobs_page.dart` | Media |

---

## Backlog (post-MVP)

Ordenado por valor:
1. Detalle de trabajo — abrir sheet con todo el contexto al tocar un `_JobCard`
2. Asignar técnico a trabajo desde la UI del owner
3. Filtros en listado de trabajos (por status)
4. Búsqueda de clientes / patentes
5. Historial de trabajos por auto o cliente
6. Fotos del trabajo (Supabase Storage)
7. Notificaciones push
8. Exportar informe de pagos (PDF)

---

## Workflow de Git

### Ramas
```bash
# Nueva feature
git checkout main
git pull
git checkout -b feature/<nombre>

# Fix
git checkout -b fix/<nombre>
```

### Commits (Conventional Commits)
```
feat(payments): agregar registro de pago del cliente
feat(jobs): mostrar detalle del trabajo al tocar la card
fix(auth): corregir recursion en profileProvider al hacer logout
refactor(db): mover myAssignedJobsProvider a jobs_db
docs: actualizar README con feature de pagos
```

### PR
1. `git push -u origin feature/<nombre>`
2. Abrir PR en GitHub: título descriptivo, body con qué cambia y cómo probar
3. Actualizar README.md tabla de features en el mismo PR
4. Actualizar este archivo si hay cambio de estado

---

## Deployment — Ambiente de test

### Objetivo
URL pública accesible desde cualquier dispositivo para compartir y testear.

### Estrategia: Flutter Web + Netlify (o Firebase Hosting)

Flutter compila a web. Supabase funciona en web (mismo SDK).

#### Pasos para armar el pipeline

**1. Verificar soporte web**
```bash
flutter config --enable-web
flutter build web --dart-define=SUPABASE_URL=<url> --dart-define=SUPABASE_ANON_KEY=<key>
# El output queda en build/web/
```

**2. Netlify (opción más simple)**
- Crear cuenta en [netlify.com](https://netlify.com)
- Conectar el repo de GitHub
- Build command: `flutter build web --dart-define=SUPABASE_URL=$SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY`
- Publish directory: `build/web`
- Agregar las variables de entorno en Netlify Dashboard → Site settings → Environment variables

**3. Firebase Hosting (alternativa)**
```bash
npm install -g firebase-tools
firebase login
firebase init hosting
# public directory: build/web
# single-page app: yes
firebase deploy
```

#### Variables de entorno para CI
Nunca commitear `.env.json`. En Netlify/Firebase: configurar como variables de entorno del proyecto.

#### Limitaciones del build web
- `table_calendar` funciona en web
- `supabase_flutter` funciona en web
- Verificar que no haya plugins con dependencias nativas incompatibles con web

#### URL resultante
- Netlify: `https://<nombre-proyecto>.netlify.app`
- Firebase: `https://<proyecto>.web.app`

Se puede configurar dominio custom después si se necesita.
