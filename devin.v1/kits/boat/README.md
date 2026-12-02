# boat (boat.dev)

Cloud sandboxes for AI agents: full Ubuntu VMs, started from an API call and billed per second (YC F26, Paris).
Checked 2026-12-01 against the official docs (docs.boat.dev). "boat" is taken to be boat.dev, the only developer company of that name we found.

## The 3 most demo-able things
1. **The agent runs code for real**: Claude writes a script, a boat sandbox runs it and the output (charts, files, test results) comes back to the screen.
2. **One sandbox per user**: each judge who tries the demo gets their own isolated machine in seconds, with no risk to your server.
3. **Long jobs**: a scrape, a build or a data crunch runs in the VM while the UI stays responsive (detached commands, up to 600 s for sync ones).

## Key
- `BOAT_API_KEY` (required): install the CLI (`curl -fsSL https://boat.dev/install | sh`, opens a browser sign-in), then `boat api-key create my-app --preset ci`. Or create one in the dashboard. Keys start with `boat_`, expire after 30 days by default, and are sent as `Authorization: Bearer`.

## Free tier and limits (2026-12-01)
- A 7-day free trial (card required) with 2 sandboxes at once, 25 compute hours, 5 starts a minute, and sandboxes auto-stop after 2 hours at most.
- Then from $20/month (100 sandboxes at once, 555 h included). Default size is 4 vCPU / 8 GB at $0.036/h.
- Sync commands time out after 30 s by default (max 600 s). The API allows 10,000 requests a minute per IP.

## Load-bearing in 60 seconds
**The one feature: the agent runs real code in a fresh sandbox.** Give your agent a `run_code` tool backed by `runInSandbox()`.
- 0-20 s: ask for something that needs computing (analyse this CSV, test this repo, render this chart).
- 20-45 s: the screen shows the code the model wrote and "running in a boat sandbox", then the real stdout.
- 45-60 s: the answer uses that output (a number, a file, a passing test), and the sandbox is stopped.
Without boat the agent can only talk; with it, it acts.

## Add it
`hk kit add boat` copies `client.ts` (`runInSandbox(command)`: create, wait until ready, run, stop) and, in a Next.js app, `app/api/boat/route.ts`.
Smoke test the key: `hk kit check boat` (reads your account: no sandbox started). The snippets use fetch and the standard library. The SDKs are `npm i @boatdev/sdk` and `pip install boat-sdk`.

## Demo insurance (record, then replay)
- `DEMO_RECORD=1 npm run dev` (or `python app.py`), then click through the demo once: each boat response is saved to `.demo-cache/boat/` (never a key or header; git-ignored).
- `DEMO_REPLAY=1 npm run dev`: the same answers come back with their recorded delay and the network is never touched. Venue wifi down or key dead, the demo looks the same.
- A prompt that wasn't recorded gets the newest recording of the same call; nothing recorded at all is one clear error.
- Off by default. `hk demo-guard` checks the recordings exist before the pitch.

## Gotchas
1. Always stop sandboxes (`POST /sandboxes/{id}/stop`, done in `finally`), or they bill until their TTL. Set `ttlSeconds` low for demos.
2. Starting a sandbox takes a few seconds. Warm one up before the demo or reuse it per session; don't start one per click.
3. The trial caps you at 2 sandboxes at once and 5 starts a minute. A crowd of judges clicking at once will hit it, so queue or reuse.

## Docs
- Quickstart: https://docs.boat.dev/quickstart
- HTTP API: https://docs.boat.dev/api/v1
- TypeScript SDK: https://docs.boat.dev/sdks/typescript
- Python SDK: https://docs.boat.dev/sdks/python
- Pricing and limits: https://docs.boat.dev/pricing , https://docs.boat.dev/limits
