// OK, done: sorterar okända varor med Claude. Tar emot {prompt, tier} från appen och svarar med JSON.
// Nyckeln ANTHROPIC_API_KEY läggs som secret i Supabase (Edge Functions > Secrets), aldrig i appen.
import Anthropic from "npm:@anthropic-ai/sdk@1.23.0";
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

const anthropic = new Anthropic({ apiKey: Deno.env.get("ANTHROPIC_API_KEY") });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "method" }, 405);

  // Bara medlemmar i ett hushåll får använda AI-sorteringen.
  const auth = req.headers.get("Authorization") ?? "";
  const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: auth } },
  });
  const { data: me } = await sb.auth.getUser();
  if (!me?.user) return json({ error: "auth" }, 401);
  const { count } = await sb.from("members").select("user_id", { count: "exact", head: true }).eq("user_id", me.user.id);
  if (!count) return json({ error: "member" }, 403);

  let body: { prompt?: unknown; tier?: unknown };
  try { body = await req.json(); } catch { return json({ error: "body" }, 400); }
  const prompt = typeof body.prompt === "string" ? body.prompt : "";
  if (!prompt || prompt.length > 12000) return json({ error: "prompt" }, 400);
  const big = body.tier === "default";

  try {
    const msg = await anthropic.beta.messages.create({
      model: "claude-opus-5-5",
      max_tokens: big ? 8000 : 1000,
      output_config: { effort: "low" },
      betas: ["server-side-fallback-2026-07-01"],
      fallbacks: "default",
      system: "Svara alltid med enbart giltig JSON, utan förklaringar eller kodstaket.",
      messages: [{ role: "user", content: prompt }],
    });
    if (msg.stop_reason === "refusal") return json({ error: "refusal" }, 422);
    const text = msg.content.filter((b) => b.type === "text").map((b) => (b as { text: string }).text).join("");
    const m = text.match(/[\[{][\s\S]*[\]}]/);
    if (!m) return json({ error: "parse" }, 502);
    return json({ result: JSON.parse(m[0]) });
  } catch (e) {
    console.error(e);
    return json({ error: "ai" }, 502);
  }
});
