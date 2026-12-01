// Next.js route handler: GET /api/elevenlabs?text=Hello -> audio/mpeg. In the page: new Audio("/api/elevenlabs?text=Hello").play()
import { speak } from "./client";

export const runtime = "nodejs";

export async function GET(req: Request) {
  const text = new URL(req.url).searchParams.get("text")?.slice(0, 1000);
  if (!text) return Response.json({ error: "add ?text=..." }, { status: 400 });
  try {
    return new Response(await speak(text), { headers: { "content-type": "audio/mpeg", "cache-control": "public, max-age=3600" } });
  } catch (e) {
    return Response.json({ error: e instanceof Error ? e.message : String(e) }, { status: 500 });
  }
}
