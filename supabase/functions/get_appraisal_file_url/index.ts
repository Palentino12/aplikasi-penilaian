// index.ts
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

type Body = { appraisal_id: number; path: string; expires?: number };

const SB_URL = Deno.env.get("SB_URL")!;
const SB_ANON_KEY = Deno.env.get("SB_ANON_KEY")!;
const SB_SERVICE_ROLE_KEY = Deno.env.get("SB_SERVICE_ROLE_KEY")!;

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST,OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Content-Type": "application/json",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    const apikey = req.headers.get("apikey");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "Missing Authorization header" }), { status: 401, headers: CORS_HEADERS });
    }

    const jwt = authHeader.replace("Bearer ", "");

    const { appraisal_id, path, expires = 300 } = (await req.json()) as Body;
    if (!appraisal_id || !path) {
      return new Response(JSON.stringify({ error: "Missing appraisal_id or path" }), { status: 400, headers: CORS_HEADERS });
    }

    // Client pakai JWT user → biar RLS ngecek akses appraisal
    const supaUser = createClient(SB_URL, SB_ANON_KEY, {
      global: { headers: { Authorization: authHeader, apikey: apikey || SB_ANON_KEY } },
    });

    const { data: app, error: appErr } = await supaUser
      .from("appraisal")
      .select("appraisal_id, employee_id")
      .eq("appraisal_id", appraisal_id)
      .maybeSingle();

    if (appErr) {
      return new Response(JSON.stringify({ error: appErr.message }), { status: 400, headers: CORS_HEADERS });
    }
    if (!app) {
      return new Response(JSON.stringify({ error: "Forbidden" }), { status: 403, headers: CORS_HEADERS });
    }

    // Service role untuk generate signed URL
    const supaService = createClient(SB_URL, SB_SERVICE_ROLE_KEY);

    const { data: signed, error: signedErr } = await supaService
      .storage
      .from("appraisal-files")
      .createSignedUrl(path, expires);

    if (signedErr) {
      return new Response(JSON.stringify({ error: signedErr.message }), { status: 400, headers: CORS_HEADERS });
    }

    return new Response(JSON.stringify({ url: signed.signedUrl }), { headers: CORS_HEADERS });

  } catch (err) {
    return new Response(JSON.stringify({ error: err.message }), { status: 500, headers: CORS_HEADERS });
  }
});
