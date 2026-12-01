// Anthropic (Claude): one message, server-side only. Uses fetch (Node 18+): nothing to install.
// Need streaming or tools later? The official SDK: npm i @anthropic-ai/sdk
import { demoFetch } from "./replay"; // DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
const API_URL = `${process.env.ANTHROPIC_BASE_URL || "https://api.anthropic.com"}/v1/messages`;

export async function askClaude(prompt: string, opts: { system?: string; maxTokens?: number } = {}): Promise<string> {
  const key = process.env.ANTHROPIC_API_KEY;
  if (!key) throw new Error("ANTHROPIC_API_KEY is not set: add it to .env.local (key: https://console.anthropic.com/settings/keys)");
  const res = await demoFetch("anthropic", API_URL, {
    method: "POST",
    headers: { "x-api-key": key, "anthropic-version": "2023-06-01", "content-type": "application/json" },
    body: JSON.stringify({
      model: process.env.ANTHROPIC_MODEL || "claude-haiku-5-5",
      max_tokens: opts.maxTokens ?? 1024,
      system: opts.system,
      messages: [{ role: "user", content: prompt }],
    }),
    signal: AbortSignal.timeout(30_000),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`Anthropic ${res.status}: ${data?.error?.message ?? res.statusText}`);
  return (data.content ?? [])
    .filter((b: { type: string }) => b.type === "text")
    .map((b: { text: string }) => b.text)
    .join("");
}
