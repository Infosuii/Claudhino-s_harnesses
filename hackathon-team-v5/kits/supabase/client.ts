// Supabase: insert and list rows over the REST API, server-side (secret key). Uses fetch (Node 18+): nothing to install.
// Realtime or auth in the browser? The official SDK: npm i @supabase/supabase-js
import { demoFetch } from "./replay"; // DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
function cfg() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL || process.env.SUPABASE_URL;
  const key = process.env.SUPABASE_SECRET_KEY;
  if (!url) throw new Error("NEXT_PUBLIC_SUPABASE_URL is not set: add it to .env.local (Project Settings > API)");
  if (!key) throw new Error("SUPABASE_SECRET_KEY is not set: add it to .env.local (Project Settings > API Keys > secret; server only)");
  const headers: Record<string, string> = { apikey: key, "content-type": "application/json" };
  if (key.startsWith("eyJ")) headers.authorization = `Bearer ${key}`; // legacy service_role JWT
  return { rest: `${url.replace(/\/$/, "")}/rest/v1`, headers };
}

async function call(path: string, init: RequestInit = {}) {
  const { rest, headers } = cfg();
  const res = await demoFetch("supabase", rest + path, { ...init, headers: { ...headers, ...(init.headers as Record<string, string>) }, signal: AbortSignal.timeout(10_000) });
  const data = await res.json().catch(() => null);
  if (!res.ok) throw new Error(`Supabase ${res.status}: ${data?.message ?? res.statusText}`);
  return data;
}

export async function insertRow<T extends Record<string, unknown>>(table: string, row: T): Promise<T & { id: unknown }> {
  const rows = await call(`/${encodeURIComponent(table)}`, { method: "POST", body: JSON.stringify(row), headers: { prefer: "return=representation" } });
  return rows[0];
}

export async function listRows(table: string, limit = 20): Promise<Record<string, unknown>[]> {
  return call(`/${encodeURIComponent(table)}?select=*&order=id.desc&limit=${limit}`);
}
