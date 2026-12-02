// Verda Inference: one chat completion (OpenAI-compatible). Uses fetch (Node 18+): nothing to install.
// Prefer the OpenAI SDK? npm i openai, with baseURL "https://inference.verda.com/v1".
import { demoFetch } from "./replay"; // DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
export async function askVerda(prompt: string, opts: { system?: string; maxTokens?: number } = {}): Promise<string> {
  const key = process.env.VERDA_INFERENCE_API_KEY;
  if (!key) throw new Error("VERDA_INFERENCE_API_KEY is not set: add it to .env.local (console.verda.com > Credentials > Inference API Keys)");
  const messages = [...(opts.system ? [{ role: "system", content: opts.system }] : []), { role: "user", content: prompt }];
  const res = await demoFetch("verda", "https://inference.verda.com/v1/chat/completions", {
    method: "POST",
    headers: { authorization: `Bearer ${key}`, "content-type": "application/json" },
    body: JSON.stringify({
      model: process.env.VERDA_MODEL || "kimi-k3-1-pro",
      messages,
      max_tokens: opts.maxTokens ?? 1024,
      reasoning_effort: "none", // fast for a live demo; remove for hard reasoning
    }),
    signal: AbortSignal.timeout(60_000),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`Verda ${res.status}: ${data?.error?.message ?? res.statusText}`);
  return data.choices?.[0]?.message?.content ?? "";
}
