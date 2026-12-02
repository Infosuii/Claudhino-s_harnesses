// Demo insurance (hk kit). Off unless one of these is set when the app starts:
//   DEMO_RECORD=1  each sponsor response is saved to .demo-cache/<sponsor>/<hash>.json (never a key or header)
//   DEMO_REPLAY=1  the saved response comes back with its recorded delay; the network is never touched
// No exact match (a different prompt)? The newest recording of the same call is used instead.
import { createHash } from "node:crypto";
import { mkdir, readdir, readFile, stat, writeFile } from "node:fs/promises";
import path from "node:path";

export const demoMode = (): "replay" | "record" | "live" =>
  process.env.DEMO_REPLAY === "1" ? "replay" : process.env.DEMO_RECORD === "1" ? "record" : "live";

type Saved = { call: string; status: number; type: string; ms: number; body?: string; base64?: string; value?: unknown };
const SECRET = /key|token|secret|sig|auth|password/i;
function callId(method: string, url: string): string { // the host is left out, so a base URL change still replays
  const u = new URL(url);
  for (const k of [...u.searchParams.keys()]) if (SECRET.test(k)) u.searchParams.set(k, "x");
  return `${method.toUpperCase()} ${u.pathname}${u.search}`;
}
const hash = (s: string) => createHash("sha256").update(s).digest("hex").slice(0, 16);
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

async function load(sponsor: string, call: string, h: string): Promise<Saved> {
  const dir = path.join(process.cwd(), ".demo-cache", sponsor);
  try { return JSON.parse(await readFile(path.join(dir, `${h}.json`), "utf8")); } catch {}
  let best: Saved | undefined, bestT = -1;
  for (const f of await readdir(dir).catch(() => [] as string[])) {
    if (!f.endsWith(".json")) continue;
    try { const s: Saved = JSON.parse(await readFile(path.join(dir, f), "utf8")); const t = (await stat(path.join(dir, f))).mtimeMs;
      if (s.call === call && t > bestT) { best = s; bestT = t; } } catch {}
  }
  if (!best) throw new Error(`DEMO_REPLAY: nothing recorded for ${sponsor} ${call}: run the demo once with DEMO_RECORD=1`);
  return best;
}
async function save(sponsor: string, h: string, s: Saved) {
  await mkdir(path.join(process.cwd(), ".demo-cache", sponsor), { recursive: true });
  await writeFile(path.join(process.cwd(), ".demo-cache", ".gitignore"), "# recorded sponsor responses stay out of git\n*\n").catch(() => {});
  await writeFile(path.join(process.cwd(), ".demo-cache", sponsor, `${h}.json`), JSON.stringify(s));
}
const bodyText = (b: unknown) => (typeof b === "string" ? b : b instanceof URLSearchParams ? b.toString() : "");

/** fetch(), with record and replay. Use it exactly like fetch, with the sponsor's name first. */
export async function demoFetch(sponsor: string, url: string, init: RequestInit = {}): Promise<Response> {
  const call = callId(init.method || "GET", url), h = hash(`${call}\n${bodyText(init.body)}`), mode = demoMode();
  if (mode === "replay") {
    const s = await load(sponsor, call, h);
    await sleep(Math.min(Math.max(s.ms, 150), 3000));
    const body = s.base64 !== undefined ? Uint8Array.from(atob(s.base64), (c) => c.charCodeAt(0)) : s.body ?? "";
    return new Response(body, { status: s.status, headers: { "content-type": s.type } });
  }
  const t0 = Date.now(), res = await fetch(url, init);
  if (mode === "record" && res.ok) {
    const type = res.headers.get("content-type") || "application/json", buf = Buffer.from(await res.clone().arrayBuffer());
    const text = /json|text|xml|urlencoded/.test(type);
    await save(sponsor, h, { call, status: res.status, type, ms: Date.now() - t0,
      ...(text ? { body: buf.toString("utf8") } : { base64: buf.toString("base64") }) }).catch(() => {});
  }
  return res;
}

/** For SDK calls that aren't fetch (framer-api): records and replays the JSON result of fn(). */
export async function demoCall<T>(sponsor: string, name: string, fn: () => Promise<T>): Promise<T> {
  const call = `CALL ${name}`, h = hash(call), mode = demoMode();
  if (mode === "replay") { const s = await load(sponsor, call, h); await sleep(Math.min(Math.max(s.ms, 150), 3000)); return s.value as T; }
  const t0 = Date.now(), value = await fn();
  if (mode === "record") await save(sponsor, h, { call, status: 200, type: "application/json", ms: Date.now() - t0, value }).catch(() => {});
  return value;
}
