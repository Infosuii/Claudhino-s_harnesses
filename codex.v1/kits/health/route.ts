// Next.js route handler: GET /api/health -> {"ok", "mode", "checks": [{"name", "ok", "ms", "detail"}]} (503 when not ok)
import { runHealth } from "./client";

export async function GET(req: Request) {
  void req.url; // reading the request keeps the route dynamic
  const h = await runHealth();
  return Response.json(h, { status: h.ok ? 200 : 503, headers: { "cache-control": "no-store" } });
}
