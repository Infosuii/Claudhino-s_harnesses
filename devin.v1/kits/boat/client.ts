// boat: run one shell command in a fresh cloud sandbox, then stop it. Uses fetch (Node 18+): nothing to install.
// Official SDK: npm i @boatdev/sdk
import { demoFetch } from "./replay"; // DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
const BASE = "https://boat.dev/api/v1";

async function call(path: string, key: string, init: RequestInit = {}, ms = 15_000) {
  const res = await demoFetch("boat", BASE + path, {
    ...init,
    headers: { authorization: `Bearer ${key}`, "content-type": "application/json" },
    signal: AbortSignal.timeout(ms),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`boat ${res.status} on ${path}: ${data?.message ?? res.statusText}`);
  return data;
}

export async function runInSandbox(command: string, timeoutSeconds = 60): Promise<{ exitCode: number; stdout: string; stderr: string }> {
  const key = process.env.BOAT_API_KEY;
  if (!key) throw new Error("BOAT_API_KEY is not set: add it to .env.local (boat api-key create my-app --preset ci)");
  const { sandbox } = await call("/sandboxes", key, { method: "POST", body: JSON.stringify({ ttlSeconds: 600 }) });
  try {
    for (let i = 0; ; i++) { // wait until it's ready (about 30 s at most)
      const s = (await call(`/sandboxes/${sandbox.id}`, key)).sandbox;
      if (["ready", "idle", "running"].includes(s.state)) break;
      if (i >= 30) throw new Error(`boat: sandbox ${sandbox.id} not ready after 30 s (state ${s.state})`);
      await new Promise((r) => setTimeout(r, 1000));
    }
    const out = await call(`/sandboxes/${sandbox.id}/commands`, key,
      { method: "POST", body: JSON.stringify({ command, timeoutSeconds }) }, (timeoutSeconds + 15) * 1000);
    return { exitCode: out.exitCode ?? -1, stdout: out.stdout ?? "", stderr: out.stderr ?? "" };
  } finally {
    await call(`/sandboxes/${sandbox.id}/stop`, key, { method: "POST" }).catch(() => undefined);
  }
}
