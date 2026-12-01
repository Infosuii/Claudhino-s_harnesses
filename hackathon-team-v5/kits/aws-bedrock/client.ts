// AWS Bedrock: one Converse call with a Bedrock API key (bearer token). Uses fetch (Node 18+): nothing to install.
// Using IAM credentials instead? The official SDK: npm i @aws-sdk/client-bedrock-runtime
import { demoFetch } from "./replay"; // DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
export async function askBedrock(prompt: string, opts: { system?: string; maxTokens?: number } = {}): Promise<string> {
  const key = process.env.AWS_BEARER_TOKEN_BEDROCK;
  if (!key) throw new Error("AWS_BEARER_TOKEN_BEDROCK is not set: add it to .env.local (Bedrock console > API keys > Generate)");
  const region = process.env.AWS_REGION || "us-east-1";
  const model = process.env.BEDROCK_MODEL_ID || "global.anthropic.claude-opus-5-5";
  const res = await demoFetch("aws-bedrock", `https://bedrock-runtime.${region}.amazonaws.com/model/${encodeURIComponent(model)}/converse`, {
    method: "POST",
    headers: { authorization: `Bearer ${key}`, "content-type": "application/json" },
    body: JSON.stringify({
      messages: [{ role: "user", content: [{ text: prompt }] }],
      system: opts.system ? [{ text: opts.system }] : undefined,
      inferenceConfig: { maxTokens: opts.maxTokens ?? 16_000 },
    }),
    signal: AbortSignal.timeout(120_000),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`Bedrock ${res.status}: ${data?.message ?? res.statusText}`);
  return (data.output?.message?.content ?? []).map((c: { text?: string }) => c.text ?? "").join("");
}
