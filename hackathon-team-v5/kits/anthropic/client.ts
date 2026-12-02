// Anthropic (Claude): one message, server-side only. Uses fetch (Node 18+): nothing to install.
// Need streaming or tools later? The official SDK: npm i @anthropic-ai/sdk
import { demoFetch } from "./replay"; // DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
const API_URL = `${process.env.ANTHROPIC_BASE_URL || "https://api.anthropic.com"}/v1/messages`;

export async function askClaude(prompt: string, opts: { system?: string; maxTokens?: number } = {}): Promise<string> {
  const key = process.env.ANTHROPIC_API_KEY;
  if (!key) throw new Error("ANTHROPIC_API_KEY is not set: add it to .env.local (key: https://console.anthropic.com/settings/keys)");
  const model = process.env.ANTHROPIC_MODEL || "claude-opus-5-5";
  const fallback = /^claude-(opus-5|fable-5|sonnet-5-5)/.test(model); // a refused request is retried on a fallback model by the API
  const res = await demoFetch("anthropic", API_URL, {
    method: "POST",
    headers: { "x-api-key": key, "anthropic-version": "2026-10-21", "content-type": "application/json",
      ...(fallback ? { "anthropic-beta": "server-side-fallback-2026-07-01" } : {}) },
    body: JSON.stringify({
      model,
      max_tokens: opts.maxTokens ?? 16_000, // thinking counts toward it
      output_config: { effort: process.env.ANTHROPIC_EFFORT || "medium" }, // low = faster answers
      system: opts.system,
      messages: [{ role: "user", content: prompt }],
      ...(fallback ? { fallbacks: "default" } : {}),
    }),
    signal: AbortSignal.timeout(120_000),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`Anthropic ${res.status}: ${data?.error?.message ?? res.statusText}`);
  if (data.stop_reason === "refusal") throw new Error(`Claude declined this request (${data.stop_details?.category ?? "refusal"}): rephrase it`);
  return (data.content ?? [])
    .filter((b: { type: string }) => b.type === "text")
    .map((b: { text: string }) => b.text)
    .join("");
}
