# Supabase

A Postgres backend in minutes: database with a REST API, auth, realtime, file storage and edge functions.
Checked 2026-12-01 against the official docs (supabase.com/docs).

## The 3 most demo-able things
1. **Realtime**: a row written on one phone appears on the dashboard instantly (two screens, one demo). Our Build Circuit map ran on it.
2. **Auth in an afternoon**: magic link or OAuth sign-in, with row-level security so each user sees only their own data.
3. **Storage and vectors**: uploads (photos, PDFs) and `pgvector` search in the same database.

## Key
- `NEXT_PUBLIC_SUPABASE_URL` (required): Project Settings > API (`https://<ref>.supabase.co`). Python and servers can use `SUPABASE_URL`.
- `SUPABASE_SECRET_KEY` (required, server only): Project Settings > API Keys > `sb_secret_...`. It bypasses row-level security, so never put it in a `NEXT_PUBLIC_` variable.
- `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` (optional, browser): `sb_publishable_...`. Safe in the browser with RLS on.
- Legacy `anon` / `service_role` JWT keys (`eyJ...`) still work until 2027; the snippets accept them.

## Free tier and limits (2026-12-01)
- Free: 2 active projects, 500 MB database each, 50,000 monthly active users, 1 GB storage, 5 GB egress.
- **Free projects pause after 1 week without activity.** Open the dashboard the day before. Pro is $25/month and never pauses.

## Quickest load-bearing use
Keep the product's state (the thing the demo creates: a report, an order, a check-in) in a Supabase table, and render the second screen from it with realtime. The demo then shows data moving between people, not a page reload.
Give testers their own project or schema, so rehearsals don't corrupt the live demo data.

## Add it
`hk kit add supabase` copies `client.ts` (`insertRow(table, row)` and `listRows(table)`, server-side over the REST API) and, in a Next.js app, `app/api/supabase/route.ts`.
Make a table first (SQL editor): `create table items (id bigint generated always as identity primary key, created_at timestamptz default now(), title text);`
Smoke test the keys: `hk kit check supabase` (auth health and the REST API: free). The snippets use fetch and the standard library. For realtime and auth in the browser, install the SDK: `npm i @supabase/supabase-js`. Python: `pip install supabase`.

## Demo insurance (record, then replay)
- `DEMO_RECORD=1 npm run dev` (or `python app.py`), then click through the demo once: each Supabase response is saved to `.demo-cache/supabase/` (never a key or header; git-ignored).
- `DEMO_REPLAY=1 npm run dev`: the same answers come back with their recorded delay and the network is never touched. Venue wifi down or key dead, the demo looks the same.
- A prompt that wasn't recorded gets the newest recording of the same call; nothing recorded at all is one clear error.
- Off by default. `hk demo-guard` checks the recordings exist before the pitch.

## Gotchas
1. New-style keys go in the `apikey` header only. A `sb_secret_` key sent as `Authorization: Bearer` is refused (legacy JWTs need both).
2. Row-level security is on by default for new tables: inserts with the publishable key fail until you add a policy.
3. Realtime only sends changes for tables added to the `supabase_realtime` publication (Database > Replication).

## Docs
- API keys: https://supabase.com/docs/guides/api/api-keys
- REST API: https://supabase.com/docs/guides/api
- Realtime: https://supabase.com/docs/guides/realtime
- Pricing: https://supabase.com/pricing
