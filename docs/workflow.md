# Workflow de Git y GitHub

Este documento define cómo trabajamos con Git y GitHub en este proyecto. El objetivo es que el historial sea legible, que cada cambio tenga contexto, y que sea fácil volver atrás o entender qué se hizo.

---

## Ramas

| Rama | Propósito |
|------|-----------|
| `main` | Código estable. Lo que está acá funciona. |
| `feature/<nombre>` | Feature nueva en desarrollo |
| `fix/<nombre>` | Corrección de bug |
| `docs/<nombre>` | Solo documentación |
| `chore/<nombre>` | Configuración, dependencias, refactor sin cambio de comportamiento |

### Regla principal

**Nunca trabajar directamente en `main`.** Todo cambio entra via rama + Pull Request.

### Flujo típico

```bash
# 1. Crear rama desde main actualizado
git checkout main
git pull origin main
git checkout -b feature/job-detail

# 2. Desarrollar, hacer commits frecuentes
git add lib/features/jobs/ui/job_detail_page.dart
git commit -m "feat(jobs): add job detail page with status timeline"

# 3. Pushear y abrir PR
git push origin feature/job-detail
# → GitHub → New Pull Request
```

---

## Commits

Usamos **Conventional Commits**. El formato es:

```
<tipo>(<scope>): <descripción corta en minúsculas>

<cuerpo opcional — por qué se hizo el cambio>
```

### Tipos

| Tipo | Cuándo usarlo |
|------|--------------|
| `feat` | Feature nueva |
| `fix` | Corrección de bug |
| `docs` | Solo documentación |
| `chore` | Setup, dependencias, configuración |
| `refactor` | Cambio de código sin cambio de comportamiento |
| `style` | Formato, espacios, colores — sin lógica |
| `test` | Tests |

### Ejemplos buenos

```
feat(technicians): invite technician via edge function
fix(auth): router now reacts to auth state changes
docs: add edge functions setup guide
chore: add .gitignore for supabase temp files
refactor(jobs): extract job card to separate widget
fix(inputs): disable autocorrect on email fields
```

### Scope

El scope entre paréntesis es opcional pero ayuda. Usar el nombre del feature/módulo: `auth`, `jobs`, `technicians`, `clients`, `db`, `theme`, etc.

---

## Pull Requests

Cada PR debe tener:

**Título:** mismo formato que commits — `feat(jobs): add calendar view`

**Descripción:**
```markdown
## Qué hace este PR
- Agrega vista de calendario en la pantalla de trabajos
- El técnico puede marcar un trabajo como completado con informe

## Por qué
El owner necesita ver la distribución de trabajos en el mes.

## Cómo probar
1. Loguearse como owner
2. Ir a Trabajos
3. Verificar que el calendario muestra los trabajos del mes

## Notas
- La Edge Function `invite-technician` debe estar deployada para el test de invitación
- Ver `docs/edge-functions.md` si es la primera vez
```

---

## Qué se documenta en el README

El `README.md` se actualiza en el mismo PR que agrega el feature. Nunca en un PR separado.

**Cuándo actualizar README:**
- Se agrega un feature nuevo → tabla de features
- Se agrega una Edge Function → tabla de features + link a `docs/edge-functions.md`
- Cambia el proceso de setup (nuevo env var, nueva migración)
- Cambia algún comando importante

---

## Qué se documenta en `docs/`

Los archivos en `docs/` explican el *por qué* de las decisiones, no el *qué* (eso está en el código).

| Archivo | Actualizar cuando |
|---------|------------------|
| `architecture.md` | Se toma una decisión técnica relevante (nuevo patrón, nueva dependencia, cambio de arquitectura) |
| `database.md` | Se agrega/modifica una tabla, política RLS, trigger o migración |
| `edge-functions.md` | Se agrega o modifica una Edge Function |
| `workflow.md` | Se acuerda un cambio en la forma de trabajar |

---

## Releases / Tags

Cuando se llega a un hito (versión funcional entregable):

```bash
git tag -a v0.1.0 -m "MVP: auth, jobs, technicians, clients"
git push origin v0.1.0
```

Usar semver: `v<major>.<minor>.<patch>`
- `major`: cambio incompatible (ej: migración de base de datos destructiva)
- `minor`: feature nueva
- `patch`: bugfix

---

## Checklist antes de hacer merge

- [ ] La app corre sin errores (`flutter run`)
- [ ] `flutter analyze` sin warnings nuevos
- [ ] README actualizado si hubo cambio de feature
- [ ] `docs/` actualizado si hubo decisión técnica
- [ ] Si se agregó migración → documentar en `docs/database.md`
- [ ] Si se agregó Edge Function → documentar en `docs/edge-functions.md`
