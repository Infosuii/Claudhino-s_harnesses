// Vercel AI Gateway: one chat completion (OpenAI-compatible), any provider by slug. Uses fetch (Node 18+): nothing to install.
// The AI SDK reads the same key: npm i ai
import { demoFetch } from "./replay"; // DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
export async function askGateway(prompt: string, opts: { model?: string; maxTokens?: number } = {}): Promise<string> {
  const key = process.env.AI_GATEWAY_API_KEY;
  if (!key) throw new Error("AI_GATEWAY_API_KEY is not set: add it to .env.local (Vercel dashboard > AI Gateway > API keys)");
  const res = await demoFetch("vercel", "https://ai-gateway.vercel.sh/v1/chat/completions", {
    method: "POST",
    headers: { authorization: `Bearer ${key}`, "content-type": "application/json" },
    body: JSON.stringify({
      model: opts.model || process.env.AI_GATEWAY_MODEL || "anthropic/claude-opus-5.5",
      messages: [{ role: "user", content: prompt }],
      max_tokens: opts.maxTokens ?? 16_000,
    }),
    signal: AbortSignal.timeout(120_000),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`AI Gateway ${res.status}: ${data?.error?.message ?? res.statusText}`);
  return data.choices?.[0]?.message?.content ?? "";
}
