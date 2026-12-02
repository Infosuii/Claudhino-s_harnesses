# Anthropic (Claude)

Claude models over one HTTPS API: chat, vision, tool use and a 1M-token context.
Checked 2026-12-01 against the official docs.

## The 3 most demo-able things
1. **Tool use**: Claude decides which of your functions to call (search, book, pay) and you show each step live.
2. **Vision**: drop a photo, receipt or screenshot and get structured JSON back in seconds.
3. **Long context**: paste a whole contract, codebase or transcript (1M tokens) and ask about it.

## Key
- `ANTHROPIC_API_KEY` (required): console.anthropic.com > Settings > API keys. Add credits under Billing first.
- `ANTHROPIC_MODEL` (optional): defaults to `claude-opus-5-5`. `claude-haiku-5-5` is the fastest and cheapest; `claude-sonnet-5-5` sits between.
- `ANTHROPIC_EFFORT` (optional): `medium` by default; `low` answers faster for chat-like steps.

## Free tier and limits (2026-12-01)
- No free tier: prepaid credits. Per million input/output tokens: Opus 5.5 $4 / $20, Sonnet 5.5 $2 / $10, Haiku 5.5 $0.10 / $0.50.
- New organisations start in the Evaluation tier (low limits), then move to Start with a $500 monthly spend cap.
- A 429 response has `retry-after`. Load-test before kickoff: `hk preflight model`.

## Load-bearing in 60 seconds
**The one feature: tool use that changes the screen.** Give Claude 2-3 of your app's own functions (search stock, book a slot, file a ticket) and let it decide which to call.
- 0-20 s: the user types one messy, real request ("my mum needs a GP appointment near the station this week").
- 20-45 s: the screen shows each step Claude chose (which function, with what arguments) as it happens.
- 45-60 s: the result is a real record in your app, with Claude's one-line reason next to it.
Take Claude out and nothing happens: there is no fixed script for it to fall back to. A chatbot in the corner is decoration.

## Add it
`hk kit add anthropic` copies `client.ts` (`askClaude(prompt)`) and, in a Next.js app, `app/api/anthropic/route.ts`.
Try it: `curl -s localhost:3000/api/anthropic -H 'content-type: application/json' -d '{"prompt":"hi"}'`
Smoke test the key: `hk kit check anthropic`. The snippets use fetch (TypeScript) and the standard library (Python), so nothing to install. For streaming or tools, install the SDK: `npm i @anthropic-ai/sdk` or `pip install anthropic`.

## Demo insurance (record, then replay)
- `DEMO_RECORD=1 npm run dev` (or `python app.py`), then click through the demo once: each Anthropic response is saved to `.demo-cache/anthropic/` (never a key or header; git-ignored).
- `DEMO_REPLAY=1 npm run dev`: the same answers come back with their recorded delay and the network is never touched. Venue wifi down or key dead, the demo looks the same.
- A prompt that wasn't recorded gets the newest recording of the same call; nothing recorded at all is one clear error.
- Off by default. `hk demo-guard` checks the recordings exist before the pitch.

## Gotchas
1. Server-side only. Never put the key in client code or a `NEXT_PUBLIC_` variable.
2. Thinking is always on for Opus 5.5 and counts toward `max_tokens` (the snippet sends 16,000). A refused request has `stop_reason: "refusal"`: the snippet throws a clear error, and on Opus it asks the API to retry on a fallback model (`fallbacks: "default"`). It sends API version `2026-10-21`: `temperature`, `top_p` and `top_k` are rejected there, so don't add them.
3. For JSON, use structured outputs (`output_config: { format: { type: "json_schema", schema } }`) and still parse defensively.

## Docs
- Models: https://platform.claude.com/docs/en/about-claude/models/overview
- Messages API: https://platform.claude.com/docs/en/api/messages
- Rate limits: https://platform.claude.com/docs/en/api/rate-limits
- SDKs: https://platform.claude.com/docs/en/api/client-sdks
