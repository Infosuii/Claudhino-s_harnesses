// Next.js route handler: POST /api/keenable {"query": "..."} -> {"results": [{title, url, snippet}]}
import { keenableSearch } from "./client";

export const runtime = "nodejs";

export async function POST(req: Request) {
  try {
    const { query } = await req.json().catch(() => ({}));
    if (typeof query !== "string" || !query.trim()) return Response.json({ error: 'send {"query": "..."}' }, { status: 400 });
    return Response.json({ results: await keenableSearch(query) });
  } catch (e) {
    return Response.json({ error: e instanceof Error ? e.message : String(e) }, { status: 500 });
  }
}
