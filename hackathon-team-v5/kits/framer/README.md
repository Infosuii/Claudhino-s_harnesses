# Framer

A visual website builder with a Server API (`framer-api`, JavaScript only): your code can read a Framer project, change its CMS and publish it.
Checked 2026-12-01 against the official docs.

## The 3 most demo-able things
1. **Your product publishes a real website**: the app generates content and one call publishes and deploys the Framer site, live in front of the judges.
2. **CMS from code**: write items (listings, reports, profiles) into a CMS collection the site renders. The plugin API's `collection.addItems()`, which the Server API shares.
3. **A landing page that looks designed**: the pitch site, built in Framer in an hour, with your live data in it.

## Key
- `FRAMER_API_KEY` (required): in the Framer project, Site Settings > General > API key. A key is bound to one project and acts as the person who made it; it's shown once.
- `FRAMER_PROJECT_URL` (required): the project's URL (`https://framer.com/projects/<id>`) or its ID.
- Install in the project: `npm i framer-api` (no Python SDK).

## Free tier and limits (2026-12-01)
- The Server API is in open beta and free to use. Framer says it will charge per use later, with a monthly free allowance.
- No rate limits are published. Publishing a site takes a few seconds; don't call it on every keystroke.
- Custom domains and some CMS limits depend on the site's Framer plan.

## Quickest load-bearing use
The product's output **is** a Framer page: when a user finishes the core flow, your server writes the result into the CMS and calls `publishFramerSite()`, and the demo opens the freshly published URL. A Framer landing page with nothing driven by your app is decoration.

## Add it
`hk kit add framer` copies `client.ts` (`publishFramerSite()`) and, in a Next.js app, `app/api/framer/route.ts` (POST publishes).
Smoke test: `hk kit check framer`. It needs `framer-api` installed in the project and connects, reads the project's name, then disconnects.

## Demo insurance (record, then replay)
- `DEMO_RECORD=1 npm run dev`, then click through the demo once: the publish result is saved to `.demo-cache/framer/` (never a key or header; git-ignored).
- `DEMO_REPLAY=1 npm run dev`: the same answers come back with their recorded delay and the network is never touched. Venue wifi down or key dead, the demo looks the same.
- A prompt that wasn't recorded gets the newest recording of the same call; nothing recorded at all is one clear error.
- Off by default. `hk demo-guard` checks the recordings exist before the pitch.

## Gotchas
1. The Server API keeps a WebSocket open. Always `disconnect()` (the snippet does it in `finally`), or serverless functions hang until their timeout.
2. Only **managed** collections (made by a plugin or the API) take writes. Collections made in the editor are read-only to code.
3. `publish()` makes a preview deployment; `deploy(id)` promotes it to production. Forget the second call and the live site doesn't change.

## Docs
- Server API intro: https://www.framer.com/developers/server-api-introduction
- Quick start: https://www.framer.com/developers/server-api-quick-start
- Reference: https://www.framer.com/developers/server-api-reference
- Examples: https://github.com/framer/server-api-examples
