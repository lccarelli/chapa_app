# Edge Functions

Las Edge Functions de Supabase son funciones serverless que corren en Deno (TypeScript) en los servidores de Supabase. Se usan cuando necesitamos operaciones que requieren el `service_role key` — que **nunca debe estar en el cliente**.

---

## Por qué usamos Edge Functions

El `anon key` (el que usa la app Flutter) tiene permisos limitados por RLS. Ciertas operaciones de administración requieren el `service_role key`, que bypasea RLS completamente.

| Acción | Requiere service_role | Solución |
|--------|----------------------|----------|
| Invitar usuario por email | ✅ | Edge Function |
| Leer datos propios | ❌ | Directo desde app con anon key |
| Crear trabajo, cliente | ❌ | Directo desde app (owner tiene políticas RLS) |

---

## `invite-technician`

### Qué hace

1. Recibe `email`, `fullName`, `specialty`, `rate`, `dni` desde la app.
2. Verifica que el llamador sea un owner (via JWT del header `Authorization`).
3. Usa el `service_role key` para invitar al usuario por email (`auth.admin.inviteUserByEmail`).
4. Supabase envía el email de invitación automáticamente (requiere SMTP configurado — ver más abajo).
5. Crea la fila en `technicians` con los datos adicionales.

### Código completo

```typescript
// supabase/functions/invite-technician/index.ts
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "No autorizado" }), {
        status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Cliente con el JWT del usuario — para verificar rol
    const userClient = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_ANON_KEY")!,
      { global: { headers: { Authorization: authHeader } } }
    );

    const { data: { user } } = await userClient.auth.getUser();
    if (!user) {
      return new Response(JSON.stringify({ error: "No autorizado" }), {
        status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Verificar que el llamador es owner
    const { data: profile } = await userClient
      .from("profiles")
      .select("role")
      .eq("id", user.id)
      .single();

    if (profile?.role !== "owner") {
      return new Response(JSON.stringify({ error: "Solo el owner puede invitar técnicos" }), {
        status: 403, headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Cliente con service_role — para operaciones de admin
    const adminClient = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    const { email, fullName, specialty, rate, dni } = await req.json();

    // Invitar usuario por email
    const { data: inviteData, error: inviteError } = await adminClient.auth.admin.inviteUserByEmail(
      email,
      { data: { full_name: fullName, role: "technician" } }
    );

    if (inviteError) {
      return new Response(JSON.stringify({ error: inviteError.message }), {
        status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const newUser = inviteData.user;

    // Crear fila en technicians
    const { error: techError } = await adminClient.from("technicians").insert({
      id: newUser!.id,
      specialty: specialty ?? null,
      rate: rate ?? null,
      dni: dni ?? null,
    });

    if (techError) {
      return new Response(JSON.stringify({ error: techError.message }), {
        status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    return new Response(JSON.stringify({ success: true, userId: newUser!.id }), {
      status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" },
    });

  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), {
      status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
```

### Deploy

La función se despliega desde el Supabase Dashboard:

1. Ir a **Edge Functions** en el sidebar.
2. Crear nueva función llamada exactamente `invite-technician`.
3. Pegar el código completo.
4. Deploy.

La variable `SUPABASE_SERVICE_ROLE_KEY` está disponible automáticamente en el entorno de la Edge Function — no hay que configurarla manualmente.

### Configuración de SMTP (para que llegue el email de invitación)

Por defecto, Supabase envía emails de invitación con su propio servidor SMTP, pero con límites en el plan gratuito.

Para configurar SMTP propio:
1. Supabase Dashboard → **Project Settings** → **Auth** → **SMTP Settings**
2. Configurar con tu proveedor (Gmail, SendGrid, Resend, etc.)

**Verificar que funciona:**
- Supabase Dashboard → Edge Functions → `invite-technician` → **Logs**
- Si aparece `AuthApiError: User already registered`, el email ya tiene cuenta.
- Si no hay log de error pero tampoco llega el email → revisar SMTP.

---

## Cómo llamar una Edge Function desde Flutter

```dart
// technicians_db.dart
final response = await supabase.functions.invoke('invite-technician', body: {
  'email':     email,
  'fullName':  fullName,
  'specialty': specialty,
  'rate':      rate,
  'dni':       dni,
});

if (response.status != 200) {
  final msg = response.data?['error'] ?? 'Error (${response.status})';
  throw Exception(msg);
}
```

El SDK de Supabase Flutter agrega automáticamente el JWT del usuario en el header `Authorization`.

---

## Agregar nuevas Edge Functions

Cuando necesitamos una nueva operación que requiere `service_role`:

1. Crear el archivo en `supabase/functions/<nombre>/index.ts`
2. Documentar aquí qué hace, por qué y cómo se llama
3. Hacer deploy desde el dashboard
4. Actualizar `README.md` → tabla de features
