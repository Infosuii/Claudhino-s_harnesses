# Keenable

A web search and page-fetch API built for AI agents: ranked results with snippets, and any page returned as clean markdown.
Checked 2026-12-01 against the official docs (docs.keenable.ai).

## The 3 most demo-able things
1. **Grounded answers**: search, then hand the top results to Claude, so every claim on screen has a source link judges can click.
2. **Fresh data**: `mode: "realtime"` and `published_after: "7d"` give today's news, prices or events, which a model alone can't.
3. **Fetch with a schema**: `/v1/fetch` with a `prompt` or JSON `schema` turns any page (menu, timetable, product page) into structured data.

## Key
- `KEENABLE_API_KEY` (required here): app.keenable.ai > Console > API keys. Keys start with `keen_`, go in the `X-API-Key` header, and the SDKs read this variable.
- Keyless use exists (`/v1/search/public` with an `X-Keenable-Title` header), but it's capped per IP, and a venue shares one IP. Use a key on the day.

## Free tier and limits (2026-12-01)
- With a key: 100,000 requests a month free, then $4 per 1,000 from a prepaid balance (minimum top-up $5).
- 10 requests per second per organisation, no hourly cap. Keyless: 1,000 an hour and 10 a second per IP.
- 402 `insufficient_credits` means stop and top up (don't retry). 429 includes `Retry-After`.

## Load-bearing in 60 seconds
**The one feature: live web search grounding the answer, with sources.** User question > `keenableSearch()` > top 3 results into the model prompt > answer with citations as links.
- 0-20 s: ask something that happened this week (the model alone can't know it).
- 20-45 s: the screen shows the 3 sources Keenable found, then the answer citing them.
- 45-60 s: click a citation: the page is real and says what the answer claims.
Without the search the answer is stale or made up, and that is what makes it load-bearing.

## Add it
`hk kit add keenable` copies `client.ts` (`keenableSearch(query)`) and, in a Next.js app, `app/api/keenable/route.ts`.
Smoke test the key: `hk kit check keenable` (reads your account: free). The snippets use fetch and the standard library, so nothing to install. The SDKs are `npm i keenable` and `pip install keenable`.

## Demo insurance (record, then replay)
- `DEMO_RECORD=1 npm run dev` (or `python app.py`), then click through the demo once: each Keenable response is saved to `.demo-cache/keenable/` (never a key or header; git-ignored).
- `DEMO_REPLAY=1 npm run dev`: the same answers come back with their recorded delay and the network is never touched. Venue wifi down or key dead, the demo looks the same.
- A prompt that wasn't recorded gets the newest recording of the same call; nothing recorded at all is one clear error.
- Off by default. `hk demo-guard` checks the recordings exist before the pitch.

## Gotchas
1. Unknown body fields return 400. The API is strict: use snake_case (`max_results`, not `maxResults`) in raw HTTP.
2. `max_results` is 1 to 50 (default 10). Ask for 3 to 5 for an LLM prompt, or the context fills with noise.
3. A fetch call succeeds even when some pages fail. Check each result for an `error` object.

## Docs
- API reference: https://docs.keenable.ai/api-reference
- Authentication: https://docs.keenable.ai/authentication
- Rate limits: https://docs.keenable.ai/rate-limits
- Credits: https://docs.keenable.ai/credits
- SDKs: https://docs.keenable.ai/sdks
