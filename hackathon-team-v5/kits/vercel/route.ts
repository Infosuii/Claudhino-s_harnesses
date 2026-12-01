// Next.js route handler: POST /api/vercel {"prompt": "...", "model"?: "openai/gpt-5-nano"} -> {"text": "..."}
import { askGateway } from "./client";

export const runtime = "nodejs";

export async function POST(req: Request) {
  try {
    const { prompt, model } = await req.json().catch(() => ({}));
    if (typeof prompt !== "string" || !prompt.trim()) return Response.json({ error: 'send {"prompt": "..."}' }, { status: 400 });
    return Response.json({ text: await askGateway(prompt, { model: typeof model === "string" ? model : undefined }) });
  } catch (e) {
    return Response.json({ error: e instanceof Error ? e.message : String(e) }, { status: 500 });
  }
}
