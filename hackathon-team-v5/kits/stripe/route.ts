// Next.js route handler: POST /api/stripe -> {"url": "<Stripe Checkout>"}; send the browser there.
// Price and product are set here on the server: never trust an amount sent by the browser.
import { createCheckout } from "./client";

export const runtime = "nodejs";

export async function POST(req: Request) {
  try {
    const origin = new URL(req.url).origin;
    const session = await createCheckout({ name: "Demo plan", amount: 999, successUrl: `${origin}/?paid=1`, cancelUrl: `${origin}/` });
    return Response.json(session);
  } catch (e) {
    return Response.json({ error: e instanceof Error ? e.message : String(e) }, { status: 500 });
  }
}
