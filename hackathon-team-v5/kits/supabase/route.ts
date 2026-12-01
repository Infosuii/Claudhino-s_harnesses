// Next.js route handler for the "items" table: GET /api/supabase -> latest rows; POST {"title": "..."} -> the new row.
import { insertRow, listRows } from "./client";

export const runtime = "nodejs";
const TABLE = "items";

export async function GET() {
  try {
    return Response.json(await listRows(TABLE));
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
