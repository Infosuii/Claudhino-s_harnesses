# Creem

A Merchant of Record for SaaS and digital products: hosted checkout, subscriptions, license keys, and it handles global VAT and sales tax for you.
Checked 2026-12-01 against the official docs (docs.creem.io).

## The 3 most demo-able things
1. **Real checkout in one call**: `POST /v1/checkouts` returns a `checkout_url`. Pay with a test card on stage and the app unlocks.
2. **Subscriptions and trials**: `trial_period_days`, plus webhooks that grant or revoke access. This makes the business model visible.
3. **License keys**: a paid desktop app or API gets a key issued by Creem on purchase.

## Key
- `CREEM_API_KEY` (required): dashboard > Developers. Use **test mode**: test keys start with `creem_test_` and only work on `https://test-api.creem.io`. The snippets pick the host from the key.
- `CREEM_PRODUCT_ID` (required): create a product in the dashboard (test mode) and copy its ID (`prod_...`).
- `CREEM_WEBHOOK_SECRET` (optional): to verify the `creem-signature` header (HMAC-SHA256 of the raw body).

## Free tier and limits (2026-12-01)
- No monthly fee: Creem takes a fee per transaction (see creem.io/pricing; the API docs don't state it). Test mode is free.
- Test cards: `4111 1111 1111 1111` succeeds; `4507 9900 0000 0028` is declined. Any future expiry, any CVC.
- No published rate limits. Webhooks retry 5 times (up to 6 h) and need a 2xx within 15 s.

## Load-bearing in 60 seconds
**The one feature: a working paywall, tax handled.** The free result shows; "Unlock" calls `createCheckout()`; Creem's hosted page takes a test card; `success_url` brings the user back unlocked.
- 0-20 s: show the free result and the locked part.
- 20-45 s: click Unlock, pay with the test card on Creem's page (VAT added for the country).
- 45-60 s: back in the app, the feature is unlocked. Pitch line: "Creem is merchant of record, so we sell worldwide from day one."
That is the commercial line in action, not a logo in the footer.

## Add it
`hk kit add creem` copies `client.ts` (`createCheckout()`) and, in a Next.js app, `app/api/creem/route.ts` (POST > `{ url }`; redirect the browser to it).
Smoke test the key: `hk kit check creem` (reads your product: free). The snippets use fetch and the standard library. Creem's SDK is `npm i creem` (webhook helpers in `creem/webhooks`).

## Demo insurance (record, then replay)
- `DEMO_RECORD=1 npm run dev` (or `python app.py`), then click through the demo once: each Creem response is saved to `.demo-cache/creem/` (never a key or header; git-ignored).
- `DEMO_REPLAY=1 npm run dev`: the same answers come back with their recorded delay and the network is never touched. Venue wifi down or key dead, the demo looks the same.
- A prompt that wasn't recorded gets the newest recording of the same call; nothing recorded at all is one clear error.
- Off by default. `hk demo-guard` checks the recordings exist before the pitch.

## Gotchas
1. Test and live keys only work on their own host (`test-api.creem.io` vs `api.creem.io`). A 401 with a good key usually means the wrong host.
2. Prices are in cents and currencies are upper-case ISO codes (`1000` = $10.00, `USD`). `custom_price` works only on one-time products.
3. Don't unlock on the `success_url` alone (anyone can open it). Unlock on the `checkout.completed` webhook, or fetch the checkout status first.

## Docs
- API introduction: https://docs.creem.io/api-reference/introduction
- Create checkout: https://docs.creem.io/api-reference/endpoint/create-checkout
- Quickstart: https://docs.creem.io/getting-started/quickstart
- Webhooks: https://docs.creem.io/code/webhooks
