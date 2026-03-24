import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const json = (body: object, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    // ── 1. Verificar que viene un JWT de usuario ──────────────────────────────
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) return json({ error: "No autorizado" }, 401);

    // El token viene como "Bearer <jwt>" — necesitamos solo el jwt
    const userJwt = authHeader.replace("Bearer ", "");

    // ── 2. Validar el JWT usando el adminClient (service role) ────────────────
    // Nota: crear un cliente anon con el JWT del usuario como header global
    // falla con JWTs ES256 (algoritmo que usa Supabase hoy). El patrón correcto
    // es pasarle el token directamente a adminClient.auth.getUser(token).
    const adminClient = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const { data: { user }, error: authError } = await adminClient.auth.getUser(userJwt);
    if (authError || !user) return json({ error: "No autorizado" }, 401);

    // ── 3. Verificar que el usuario es owner ──────────────────────────────────
    const { data: callerProfile } = await adminClient
      .from("profiles")
      .select("role")
      .eq("id", user.id)
      .single();

    if (callerProfile?.role !== "owner") {
      return json({ error: "Solo el owner puede invitar técnicos" }, 403);
    }

    // ── 4. Invitar al técnico por email ───────────────────────────────────────
    const { email, fullName, specialty, rate, dni } = await req.json();

    const { data: inviteData, error: inviteError } =
      await adminClient.auth.admin.inviteUserByEmail(email, {
        data: { full_name: fullName, role: "technician" },
      });

    if (inviteError) return json({ error: inviteError.message }, 400);

    const newUserId = inviteData.user!.id;

    // ── 5. Crear fila en technicians con los datos del taller ─────────────────
    const { error: techError } = await adminClient.from("technicians").insert({
      id:        newUserId,
      specialty: specialty ?? null,
      rate:      rate ?? null,
      dni:       dni ?? null,
    });

    if (techError) return json({ error: techError.message }, 400);

    return json({ success: true, userId: newUserId });

  } catch (err) {
    return json({ error: String(err) }, 500);
  }
});
