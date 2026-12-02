# Stripe

Payments infrastructure: hosted Checkout, subscriptions, marketplace payouts (Connect) and invoices, with a complete test mode.
Checked 2026-12-01 against the official docs (docs.stripe.com).

## The 3 most demo-able things
1. **Checkout in one call**: a Checkout Session returns a hosted payment page. Pay with `4242 4242 4242 4242` on stage and the app reacts.
2. **Connect**: money flows from a customer to a provider (marketplace, gig, donations) with your platform fee, which makes a two-sided product feel real.
3. **Webhooks driving the product**: `checkout.session.completed` unlocks the feature, sends the receipt or books the slot.

## Key
- `STRIPE_SECRET_KEY` (required): dashboard > Developers > API keys. Use the **test** key (`sk_test_...`) or a restricted test key (`rk_test_...`).
- `STRIPE_WEBHOOK_SECRET` (optional): `whsec_...`, from `stripe listen --forward-to localhost:3000/api/stripe/webhook` or the dashboard.
- `NEXT_PUBLIC_STRIPE_PUBLISHABLE_KEY` (optional): `pk_test_...`, only for embedded Checkout or Elements in the browser.

## Free tier and limits (2026-12-01)
- No monthly fee; test mode is free and unlimited for demos. Live mode charges per transaction (stripe.com/pricing).
- Rate limits: 25 requests a second in test mode (100 in live mode). A 429 carries `Stripe-Rate-Limited-Reason`.
- Test cards: `4242 4242 4242 4242` succeeds, `4000 0025 0000 3155` asks for 3-D Secure, `4000 0000 0000 9995` is declined.

## Quickest load-bearing use
Put payment on the demo path: the user's action (book, unlock, donate) calls `createCheckout()`, Stripe's page takes the test card, and the success URL shows the product doing the paid thing. That's the commercial line in action.

## Add it
`hk kit add stripe` copies `client.ts` (`createCheckout()` with an inline price, no dashboard setup) and, in a Next.js app, `app/api/stripe/route.ts` (POST > `{ url }`).
Smoke test the key: `hk kit check stripe` (reads the balance: free). The snippets use fetch and the standard library. The SDKs are `npm i stripe` and `pip install stripe`; use them for webhook signature checks (`stripe.webhooks.constructEvent`).

## Demo insurance (record, then replay)
- `DEMO_RECORD=1 npm run dev` (or `python app.py`), then click through the demo once: each Stripe response is saved to `.demo-cache/stripe/` (never a key or header; git-ignored).
- `DEMO_REPLAY=1 npm run dev`: the same answers come back with their recorded delay and the network is never touched. Venue wifi down or key dead, the demo looks the same.
- A prompt that wasn't recorded gets the newest recording of the same call; nothing recorded at all is one clear error.
- Off by default. `hk demo-guard` checks the recordings exist before the pitch.

## Gotchas
1. Never put a live key (`sk_live_`) in a hackathon repo or demo. The check warns if it finds one.
2. Amounts are in the smallest unit (`1999` = £19.99) and currencies are lower-case (`gbp`).
3. Verify webhooks against the **raw** body with `Stripe-Signature`. In Next.js read `await req.text()`, not `req.json()`, or the signature fails.

## Docs
- Checkout quickstart: https://docs.stripe.com/checkout/quickstart
- API keys: https://docs.stripe.com/keys
- Testing (cards): https://docs.stripe.com/testing
- Webhooks: https://docs.stripe.com/webhooks
- Rate limits: https://docs.stripe.com/rate-limits
