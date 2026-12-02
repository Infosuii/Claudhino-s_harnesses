# Health route (not a sponsor)

`GET /api/health` answers one question before a rehearsal or the pitch: is every sponsor this app calls up, with a working key?
No key of its own. It reads the keys the sponsor kits already use.

## Add it
`hk kit add health` copies, by framework:
- **Next.js**: `app/api/health/route.ts` + `client.ts` (the checks).
- **Plain Node**: `src/health/client.ts`: serve `await runHealth()` as JSON from your server (Express: `app.get("/api/health", async (_q, r) => r.json(await runHealth()))`).
- **Python**: `src/health/client.py`: serve `run_health()` (FastAPI or Flask: two lines, at the top of the file). `python3 src/health/client.py` prints it.

`hk kit add <sponsor>` adds each sponsor to the `KITS` list in that file, so it checks what the app really uses.

## What it returns
```json
{"ok": true, "mode": "live", "checks": [
  {"name": "app", "ok": true, "ms": 0, "detail": "up, mode live"},
  {"name": "anthropic", "ok": true, "ms": 212, "detail": "answered 200"}]}
```
- Each check is the sponsor's cheapest call (listing models or the account, free), 5 s at most, all at once. Bedrock and Vercel AI Gateway have no free call, so they ask for one output token.
- A sponsor that fails but has recorded responses in `.demo-cache/` is `"ok via replay"`: restart the app with `DEMO_REPLAY=1` and the demo runs without it.
- With `DEMO_REPLAY=1` nothing goes to the network: each sponsor is ok when it has recordings.
- HTTP 503 when anything is not ok (uptime monitors can watch it). `mode` is `live`, `record` or `replay`.

## Gotchas
1. Don't show it to judges. It names your sponsors and response times, never a key.
2. Framer is checked for its keys only (framer-api connects when you use it).
3. `hk demo-guard` reads this route. Run it before every rehearsal.

## Docs
- Next.js route handlers: https://nextjs.org/docs/app/api-reference/file-conventions/route
