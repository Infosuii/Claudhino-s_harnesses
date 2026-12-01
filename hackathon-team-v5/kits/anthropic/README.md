# Anthropic (Claude)

Claude models over one HTTPS API: chat, vision, tool use and a 1M-token context.
Checked 2026-12-01 against the official docs.

## The 3 most demo-able things
1. **Tool use**: Claude decides which of your functions to call (search, book, pay) and you show each step live.
2. **Vision**: drop a photo, receipt or screenshot and get structured JSON back in seconds.
3. **Long context**: paste a whole contract, codebase or transcript (1M tokens) and ask about it.

## Key
- `ANTHROPIC_API_KEY` (required): console.anthropic.com > Settings > API keys. Add credits under Billing first.
- `ANTHROPIC_MODEL` (optional): defaults to `claude-haiku-5-5`, the cheapest and fastest. Use `claude-sonnet-5-5` or `claude-opus-5-5` for hard reasoning.

## Free tier and limits (2026-12-01)
- No free tier: prepaid credits. Haiku 5.5 costs $0.10 / $0.50 per million input/output tokens.
- New organisations start in the Evaluation tier (low limits), then move to Start: 4,000 RPM for Haiku 5.5 and a $500 monthly spend cap.
- A 429 response has `retry-after`. Load-test before kickoff: `hk preflight model`.

## Quickest load-bearing use
Make Claude the step the demo can't run without: the user's input goes to `askClaude()` and its answer drives what the next screen shows (a plan, a triage, a decision with reasons). A chatbot in the corner is decoration.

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
2. `max_tokens` is required, and a reply that stops early has `stop_reason: "max_tokens"`. Raise it for long JSON.
3. Ask for JSON and parse it defensively. Tell it "reply with JSON only" or use tool use with a schema.

## Docs
- Models: https://platform.claude.com/docs/en/about-claude/models/overview
- Messages API: https://platform.claude.com/docs/en/api/messages
- Rate limits: https://platform.claude.com/docs/en/api/rate-limits
- SDKs: https://platform.claude.com/docs/en/api/client-sdks
