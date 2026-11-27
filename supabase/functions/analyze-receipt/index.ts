// Supabase Edge Function: analyze-receipt
// Requiere secretos AZURE_DOCUMENT_INTELLIGENCE_ENDPOINT y AZURE_DOCUMENT_INTELLIGENCE_KEY.
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
serve(async (req) => {
  if (req.method !== "POST") return new Response("Method not allowed", { status: 405 });
  const auth = req.headers.get("Authorization");
  if (!auth) return new Response("Unauthorized", { status: 401 });
  const endpoint = Deno.env.get("AZURE_DOCUMENT_INTELLIGENCE_ENDPOINT");
  const key = Deno.env.get("AZURE_DOCUMENT_INTELLIGENCE_KEY");
  if (!endpoint || !key) return Response.json({ error: "OCR_NOT_CONFIGURED" }, { status: 503 });
  const form = await req.formData();
  const file = form.get("file");
  if (!(file instanceof File)) return Response.json({ error: "FILE_REQUIRED" }, { status: 400 });
  const allowed = ["image/jpeg","image/png","image/webp","application/pdf"];
  if (!allowed.includes(file.type) || file.size > 10 * 1024 * 1024) return Response.json({ error: "INVALID_FILE" }, { status: 400 });
  // TODO productivo: validar JWT con Supabase, guardar en Storage privado, calcular SHA-256,
  // crear desafío idempotente, enviar a Azure prebuilt-layout/read, consultar resultado,
  // normalizar importes argentinos y persistir extracción + confianza por campo.
  return Response.json({ error: "IMPLEMENT_PROVIDER_POLLING" }, { status: 501 });
});
