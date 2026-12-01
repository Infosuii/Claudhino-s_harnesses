// Next.js route handler for the "items" table: GET /api/supabase[?limit=20] -> latest rows; POST {"title": "..."} -> the new row.
import { insertRow, listRows } from "./client";

const TABLE = "items";

export async function GET(req: Request) {
  try {
    const limit = Math.min(100, Number(new URL(req.url).searchParams.get("limit")) || 20); // reading the request keeps it dynamic
    return Response.json(await listRows(TABLE, limit));
  } catch (e) {
    return Response.json({ error: e instanceof Error ? e.message : String(e) }, { status: 500 });
  }
}

export async function POST(req: Request) {
  try {
    const { title } = await req.json().catch(() => ({}));
    if (typeof title !== "string" || !title.trim()) return Response.json({ error: 'send {"title": "..."}' }, { status: 400 });
    return Response.json(await insertRow(TABLE, { title }));
  } catch (e) {
    return Response.json({ error: e instanceof Error ? e.message : String(e) }, { status: 500 });
  }
}
