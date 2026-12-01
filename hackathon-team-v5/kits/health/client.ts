// Health checks (hk kit add health): each added sponsor's cheapest call, 5 s each, all at once.
// -> {"ok": bool, "mode": "live"|"record"|"replay", "checks": [{"name", "ok", "ms", "detail"}]}
// A sponsor that fails but has recorded responses in .demo-cache/ is "ok via replay" (start the app with DEMO_REPLAY=1).
// Plain Node: call runHealth() from your server, e.g. app.get("/api/health", async (_q, r) => r.json(await runHealth())).
import { readdir } from "node:fs/promises";
import path from "node:path";

export const KITS: string[] = []; // hk kit add <sponsor> keeps this list

type Check = { name: string; ok: boolean; ms: number; detail: string };
type Probe = { need: string[]; url: () => string; headers: () => Record<string, string>; body?: () => string };
const env = (n: string) => process.env[n] || "";
const bearer = (n: string) => () => ({ authorization: `Bearer ${env(n)}` });
const PROBES: Record<string, Probe> = { // the cheapest call that proves the key works (most list something, for free)
  anthropic: { need: ["ANTHROPIC_API_KEY"], url: () => `${env("ANTHROPIC_BASE_URL") || "https://api.anthropic.com"}/v1/models?limit=1`,
    headers: () => ({ "x-api-key": env("ANTHROPIC_API_KEY"), "anthropic-version": "2026-10-21" }) },
  "aws-bedrock": { need: ["AWS_BEARER_TOKEN_BEDROCK"], // one token of output
    url: () => `https://bedrock-runtime.${env("AWS_REGION") || "us-east-1"}.amazonaws.com/model/${encodeURIComponent(env("BEDROCK_MODEL_ID") || "global.anthropic.claude-opus-5-5")}/converse`,
    headers: () => ({ ...bearer("AWS_BEARER_TOKEN_BEDROCK")(), "content-type": "application/json" }),
    body: () => JSON.stringify({ messages: [{ role: "user", content: [{ text: "hi" }] }], inferenceConfig: { maxTokens: 16 } }) },
  boat: { need: ["BOAT_API_KEY"], url: () => "https://boat.dev/api/v1/me", headers: bearer("BOAT_API_KEY") },
  creem: { need: ["CREEM_API_KEY"], url: () => `https://${env("CREEM_API_KEY").startsWith("creem_test_") ? "test-api" : "api"}.creem.io/v1/products/search`,
    headers: () => ({ "x-api-key": env("CREEM_API_KEY") }) },
  elevenlabs: { need: ["ELEVENLABS_API_KEY"], url: () => "https://api.elevenlabs.io/v1/models", headers: () => ({ "xi-api-key": env("ELEVENLABS_API_KEY") }) },
  keenable: { need: ["KEENABLE_API_KEY"], url: () => "https://api.keenable.ai/v1/auth/user", headers: () => ({ "x-api-key": env("KEENABLE_API_KEY") }) },
  stripe: { need: ["STRIPE_SECRET_KEY"], url: () => "https://api.stripe.com/v1/balance", headers: bearer("STRIPE_SECRET_KEY") },
  supabase: { need: ["NEXT_PUBLIC_SUPABASE_URL", "SUPABASE_SECRET_KEY"], url: () => `${env("NEXT_PUBLIC_SUPABASE_URL").replace(/\/$/, "")}/rest/v1/`,
    headers: () => ({ apikey: env("SUPABASE_SECRET_KEY"), ...(env("SUPABASE_SECRET_KEY").startsWith("eyJ") ? bearer("SUPABASE_SECRET_KEY")() : {}) }) },
  vercel: { need: ["AI_GATEWAY_API_KEY"], url: () => "https://ai-gateway.vercel.sh/v1/chat/completions", // one token of output
    headers: () => ({ ...bearer("AI_GATEWAY_API_KEY")(), "content-type": "application/json" }),
    body: () => JSON.stringify({ model: env("AI_GATEWAY_MODEL") || "anthropic/claude-opus-5.5", max_tokens: 16, messages: [{ role: "user", content: "hi" }] }) },
  verda: { need: ["VERDA_INFERENCE_API_KEY"], url: () => "https://inference.verda.com/v1/models", headers: bearer("VERDA_INFERENCE_API_KEY") },
  framer: { need: ["FRAMER_API_KEY", "FRAMER_PROJECT_URL"], url: () => "", headers: () => ({}) }, // framer-api connects on use: keys only
};

async function recorded(name: string): Promise<number> {
  const dir = path.join(process.cwd(), ".demo-cache", name);
  return (await readdir(dir).catch(() => [] as string[])).filter((f) => f.endsWith(".json")).length;
}

async function probe(name: string): Promise<Check> {
  const t0 = Date.now(), p = PROBES[name], done = (ok: boolean, detail: string): Check => ({ name, ok, ms: Date.now() - t0, detail });
  if (!p) return done(true, "no check for this kit");
  const missing = p.need.filter((n) => !env(n));
  if (missing.length) return done(false, `${missing.join(", ")} not set`);
  if (!p.url()) return done(true, "keys set");
  try {
    const res = await fetch(p.url(), { method: p.body ? "POST" : "GET", headers: p.headers(), body: p.body?.(), signal: AbortSignal.timeout(5000), cache: "no-store" });
    if (res.ok) return done(true, `answered ${res.status}`);
    return done(false, res.status === 401 || res.status === 403 ? `key refused (${res.status})` : res.status === 429 ? "rate limited (429)" : `HTTP ${res.status}`);
  } catch (e) {
    return done(false, e instanceof Error && e.name === "TimeoutError" ? "no answer in 5 s" : `unreachable (${e instanceof Error ? e.message : e})`);
  }
}

export async function runHealth(kits: string[] = KITS) {
  const mode = process.env.DEMO_REPLAY === "1" ? "replay" : process.env.DEMO_RECORD === "1" ? "record" : "live";
  const checks: Check[] = [{ name: "app", ok: true, ms: 0, detail: `up, mode ${mode}` }];
  checks.push(...(await Promise.all(kits.map(async (k): Promise<Check> => {
    const n = await recorded(k);
    if (mode === "replay") return { name: k, ok: n > 0, ms: 0, detail: n ? `replay (${n} recorded)` : "replay is on but nothing is recorded: run the demo once with DEMO_RECORD=1" };
    const c = await probe(k);
    return !c.ok && n ? { ...c, ok: true, detail: `ok via replay (${c.detail}; ${n} recorded: restart with DEMO_REPLAY=1)` } : c;
  }))));
  return { ok: checks.every((c) => c.ok), mode, checks };
}
