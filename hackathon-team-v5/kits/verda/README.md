# Verda (formerly DataCrunch)

A European GPU cloud with Verda Inference: an OpenAI-compatible API for open models (Kimi, DeepSeek) on GPUs in Europe.
Checked 2026-12-01 against the official docs (docs.verda.com). Inference is in **preview**: limits and details may change.

## The 3 most demo-able things
1. **Open frontier models, OpenAI-shaped**: swap the base URL and key and your existing OpenAI code runs on Kimi K3.1 Pro (1M context, image input).
2. **EU data residency**: GPUs in Europe, and prompts aren't stored or used for training. A strong line for health, finance and public-sector ideas.
3. **Raw GPUs** when you need them: H100/B200 instances or serverless containers for your own model (set up before the event; it takes longer).

## Key
- `VERDA_INFERENCE_API_KEY` (required): console.verda.com > Inference > Models > Enable a model (shows a key once), or Credentials > Inference API Keys > Create. Inference keys aren't Cloud API credentials.
- `VERDA_MODEL` (optional): defaults to `kimi-k3-1-pro`. Also `deepseek-4-1-flash-1017`.

## Free tier and limits (2026-12-01)
- No free tier: pay per token from the project balance. Enabling a model needs at least $1 of balance, the minimum top-up is $20, and inference pauses when the balance runs low. Ask the sponsor for a credit coupon (Billing & settings).
- Tier 1: 60 requests a minute and 3M tokens a minute per model. 429 means `rate_limit_exceeded`. Failed requests aren't charged.

## Load-bearing in 60 seconds
**The one feature: an open model hosted in the EU, with no data retention.** Run the product's main model call on Verda (`askVerda()`).
- 0-20 s: the user's sensitive input (health, legal, finance) goes in.
- 20-45 s: the answer comes back, with "open model (kimi-k3-1-pro) on Verda, EU" on the screen.
- 45-60 s: the pitch line: "your data never leaves the EU and isn't kept", the sovereignty or privacy story the idea depends on.
Another chat call with no reason to be on Verda is not load-bearing.

## Add it
`hk kit add verda` copies `client.ts` (`askVerda(prompt)`) and, in a Next.js app, `app/api/verda/route.ts`.
Smoke test the key: `hk kit check verda` (lists models: free). The snippets use fetch and the standard library, so nothing to install. To use the OpenAI SDK instead (`npm i openai` / `pip install openai`), set its base URL to `https://inference.verda.com/v1`.

## Demo insurance (record, then replay)
- `DEMO_RECORD=1 npm run dev` (or `python app.py`), then click through the demo once: each Verda response is saved to `.demo-cache/verda/` (never a key or header; git-ignored).
- `DEMO_REPLAY=1 npm run dev`: the same answers come back with their recorded delay and the network is never touched. Venue wifi down or key dead, the demo looks the same.
- A prompt that wasn't recorded gets the newest recording of the same call; nothing recorded at all is one clear error.
- Off by default. `hk demo-guard` checks the recordings exist before the pitch.

## Gotchas
1. Kimi reasons at full effort by default, which is slow for a live demo. The snippet sends `reasoning_effort: "none"`; remove it for hard problems.
2. The base URL for OpenAI clients is `https://inference.verda.com/v1` (with `/v1`). Prices per model show only in the Console.
3. A balance of zero pauses inference without warning mid-demo. Top up before the event and check the balance at the feature stop.

## Docs
- Inference: https://docs.verda.com/inference
- Quickstart: https://docs.verda.com/inference/quickstart/
- Models: https://docs.verda.com/inference/models/
- Rate limits: https://docs.verda.com/inference/rate-limits/
