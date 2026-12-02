// Creem: create a hosted checkout and return its URL. Uses fetch (Node 18+): nothing to install. Official SDK: npm i creem
// Test keys (creem_test_...) go to the test host automatically.
import { demoFetch } from "./replay"; // DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
export async function createCheckout(opts: { successUrl: string; email?: string; productId?: string; metadata?: Record<string, string> }): Promise<{ id: string; url: string }> {
  const key = process.env.CREEM_API_KEY;
  if (!key) throw new Error("CREEM_API_KEY is not set: add it to .env.local (Creem dashboard > Developers, test mode)");
  const productId = opts.productId || process.env.CREEM_PRODUCT_ID;
  if (!productId) throw new Error("CREEM_PRODUCT_ID is not set: create a product in the Creem dashboard and add its id to .env.local");
  const base = key.startsWith("creem_test_") ? "https://test-api.creem.io" : "https://api.creem.io";
  const res = await demoFetch("creem", `${base}/v1/checkouts`, {
    method: "POST",
    headers: { "x-api-key": key, "content-type": "application/json" },
    body: JSON.stringify({
      product_id: productId,
      success_url: opts.successUrl,
      customer: opts.email ? { email: opts.email } : undefined,
      metadata: opts.metadata,
    }),
    signal: AbortSignal.timeout(15_000),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`Creem ${res.status}: ${data?.message ?? data?.error ?? res.statusText}`);
  return { id: data.id, url: data.checkout_url };
}
