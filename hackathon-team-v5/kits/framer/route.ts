// Next.js route handler: POST /api/framer -> publishes the Framer site -> {"project": "...", "deploymentId": "..."}
import { publishFramerSite } from "./client";

export const runtime = "nodejs";
export const maxDuration = 120;

export async function POST() {
  try {
    return Response.json(await publishFramerSite());
  } catch (e) {
    return Response.json({ error: e instanceof Error ? e.message : String(e) }, { status: 500 });
  }
}
