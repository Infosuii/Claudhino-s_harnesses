# Vercel

The frontend cloud: git-push deploys for Next.js with preview URLs, plus **AI Gateway**, one key and one OpenAI-compatible endpoint for hundreds of models.
Checked 2026-12-01 against the official docs (vercel.com/docs).

## The 3 most demo-able things
1. **AI Gateway model switch**: the same call routed to Claude, GPT or an open model by changing one string.
2. **A preview URL per branch**: judges and teammates open the exact build that's on stage, from any phone.
3. **v0**: generate a UI from a prompt and pull it into the Next.js repo (design-locked tokens first).

## Key
- `AI_GATEWAY_API_KEY` (required for the snippet): Vercel dashboard > AI Gateway > API keys. On a Vercel deployment, OIDC auth works without a key.
- `AI_GATEWAY_MODEL` (optional): defaults to `anthropic/claude-haiku-5.5`. Slugs are `provider/model` (for example `openai/gpt-5-nano`).
- Deploying needs a Vercel login and the folder linked on the deploying machine: `npx vercel login && npx vercel link` (`hk preflight deploy` checks it).

## Free tier and limits (2026-12-01)
- AI Gateway: free monthly credit on every team (the docs don't state the amount), starting at your first request, on a subset of models with per-model rate limits. After that, provider list prices with no markup.
- Hobby: functions run up to 300 s, 100 deployments a day, and runtime logs are kept 1 hour. Hobby is for non-commercial use; check the event's rules.

## Quickest load-bearing use
Run the product's model calls through AI Gateway (`askGateway()`) and show the switch: the same request answered by two providers side by side (`model` in the body), so the judges see you picked the best model for the job. Hosting on Vercel alone is decoration.

## Add it
`hk kit add vercel` copies `client.ts` (`askGateway(prompt)`) and, in a Next.js app, `app/api/vercel/route.ts`.
Smoke test the key: `hk kit check vercel` (a 1-token completion, under a thousandth of a cent). The snippets use fetch and the standard library. The AI SDK (`npm i ai`) reads `AI_GATEWAY_API_KEY` by itself; with the OpenAI SDK (`pip install openai`), set its base URL to `https://ai-gateway.vercel.sh/v1`.

## Demo insurance (record, then replay)
- `DEMO_RECORD=1 npm run dev` (or `python app.py`), then click through the demo once: each Vercel response is saved to `.demo-cache/vercel/` (never a key or header; git-ignored).
- `DEMO_REPLAY=1 npm run dev`: the same answers come back with their recorded delay and the network is never touched. Venue wifi down or key dead, the demo looks the same.
- A prompt that wasn't recorded gets the newest recording of the same call; nothing recorded at all is one clear error.
- Off by default. `hk demo-guard` checks the recordings exist before the pitch.

## Gotchas
1. Anthropic slugs use a dot (`anthropic/claude-haiku-5.5`), not the API's dash (`claude-haiku-5-5`).
2. Env vars added in the dashboard reach only **new** deployments. Redeploy after changing a key.
3. The deploy that sat blocked 46 minutes at Oxford was a missing login or team grant on the deploying machine. Link it before kickoff.

## Docs
- AI Gateway: https://vercel.com/docs/ai-gateway
- OpenAI-compatible API: https://vercel.com/docs/ai-gateway/openai-compat
- AI Gateway pricing: https://vercel.com/docs/ai-gateway/pricing
- Limits: https://vercel.com/docs/limits
