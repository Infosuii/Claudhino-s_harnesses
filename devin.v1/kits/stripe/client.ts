// Stripe: create a hosted Checkout Session with an inline price; returns its URL. Uses fetch (Node 18+): nothing to install.
// Webhooks and more: the official SDK, npm i stripe
import { demoFetch } from "./replay"; // DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
export async function createCheckout(opts: {
  name: string; amount: number; currency?: string; successUrl: string; cancelUrl?: string; email?: string;
}): Promise<{ id: string; url: string }> {
  const key = process.env.STRIPE_SECRET_KEY;
  if (!key) throw new Error("STRIPE_SECRET_KEY is not set: add your sk_test_ key to .env.local (dashboard > Developers > API keys)");
  const form = new URLSearchParams({
    mode: "payment",
    success_url: opts.successUrl,
    cancel_url: opts.cancelUrl ?? opts.successUrl,
    "line_items[0][quantity]": "1",
    "line_items[0][price_data][currency]": opts.currency ?? "gbp",
    "line_items[0][price_data][unit_amount]": String(Math.round(opts.amount)), // smallest unit: 1999 = 19.99
    "line_items[0][price_data][product_data][name]": opts.name,
  });
  if (opts.email) form.set("customer_email", opts.email);
  const res = await demoFetch("stripe", "https://api.stripe.com/v1/checkout/sessions", {
    method: "POST",
    headers: { authorization: `Bearer ${key}`, "content-type": "application/x-www-form-urlencoded" },
    body: form,
    signal: AbortSignal.timeout(15_000),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`Stripe ${res.status}: ${data?.error?.message ?? res.statusText}`);
  return { id: data.id, url: data.url };
}
