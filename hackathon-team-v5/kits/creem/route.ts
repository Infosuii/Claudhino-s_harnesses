// Next.js route handler: POST /api/creem {"email"?: "..."} -> {"url": "<Creem checkout>"}; send the browser there.
import { createCheckout } from "./client";

export const runtime = "nodejs";

export async function POST(req: Request) {
  try {
    const { email } = await req.json().catch(() => ({}));
    const origin = new URL(req.url).origin;
    const checkout = await createCheckout({ successUrl: `${origin}/?paid=1`, email: typeof email === "string" ? email : undefined });
    return Response.json(checkout);
  } catch (e) {
    return Response.json({ error: e instanceof Error ? e.message : String(e) }, { status: 500 });
  }
}
