// Next.js route handler: POST /api/aws-bedrock {"prompt": "..."} -> {"text": "..."}
import { askBedrock } from "./client";

export const runtime = "nodejs";

export async function POST(req: Request) {
  try {
    const { prompt } = await req.json().catch(() => ({}));
    if (typeof prompt !== "string" || !prompt.trim()) return Response.json({ error: 'send {"prompt": "..."}' }, { status: 400 });
    return Response.json({ text: await askBedrock(prompt) });
  } catch (e) {
    return Response.json({ error: e instanceof Error ? e.message : String(e) }, { status: 500 });
  }
}
