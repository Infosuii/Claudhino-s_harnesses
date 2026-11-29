#!/usr/bin/env node
// preflight.js - kickoff checks that only fail on the day if nobody runs them early (hk preflight).
//   model [--n 20] [--provider gemini|openai|anthropic] [--model <id>]
//     Fires a burst of N tiny requests at the project's model key, at once, the way a live demo and a judge's retries do.
//     Catches what cost Oxford FinHack its live agent: a free-tier key that hits its rate limit (429) under a burst,
//     and billing that isn't set up (402 / "billing" / "prepay"). The key is read from the environment, then .env.local
//     and .env in the project; it is never printed. Costs N one-token requests.
// Exit 0: OK. 1: a problem the team must fix now (the line says what). 2: nothing to check (no key found).
// HK_PREFLIGHT_BASE overrides every provider's API address (tests point it at a local server).
'use strict';
const fs = require('fs'), path = require('path');
const ROOT = process.env.HK_ROOT || process.cwd();
const argv = process.argv.slice(2), opt = (k, d) => { const i = argv.indexOf(k); return i >= 0 && argv[i + 1] ? argv[i + 1] : d; };

function dotenv() {   // KEY=value lines from .env.local, then .env (the first one wins, like most frameworks)
  const out = {};
  for (const f of ['.env.local', '.env']) {
    let s = ''; try { s = fs.readFileSync(path.join(ROOT, f), 'utf8'); } catch { continue; }
    for (const l of s.split(/\r?\n/)) { const m = /^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*?)\s*$/.exec(l); if (!m || m[1] in out) continue;
      out[m[1]] = m[2].replace(/^(['"])(.*)\1$/, '$2'); }
  }
  return out;
}
const PROVIDERS = {
  gemini: { keys: ['GEMINI_API_KEY', 'GOOGLE_API_KEY', 'GOOGLE_GENERATIVE_AI_API_KEY'], model: 'gemini-2.5-flash', base: 'https://generativelanguage.googleapis.com',
    req: (b, k, m) => [`${b}/v1beta/models/${encodeURIComponent(m)}:generateContent`, { 'x-goog-api-key': k }, { contents: [{ parts: [{ text: 'Reply with ok.' }] }], generationConfig: { maxOutputTokens: 1 } }] },
  openai: { keys: ['OPENAI_API_KEY'], model: 'gpt-4o-mini', base: 'https://api.openai.com',
    req: (b, k, m) => [`${b}/v1/chat/completions`, { authorization: 'Bearer ' + k }, { model: m, max_tokens: 1, messages: [{ role: 'user', content: 'Reply with ok.' }] }] },
  anthropic: { keys: ['ANTHROPIC_API_KEY'], model: 'claude-haiku-4-5', base: 'https://api.anthropic.com',
    req: (b, k, m) => [`${b}/v1/messages`, { 'x-api-key': k, 'anthropic-version': '2023-06-01' }, { model: m, max_tokens: 1, messages: [{ role: 'user', content: 'Reply with ok.' }] }] },
};
const BILLING = /billing|prepay|payment|credit|insufficient.?(funds|balance|quota)|plan and billing/i;
function kind(status, body) {
  if (status >= 200 && status < 300) return 'ok';
  if (status === 402 || ((status === 403 || status === 400) && BILLING.test(body))) return 'billing';
  if (status === 429) return /billing|prepay|credit|insufficient_quota/i.test(body) ? 'billing' : 'rate';   // OpenAI's no-credit answer is a 429 too
  if (status === 401 || status === 403) return 'key';
  if (status === 404) return 'model';
  return 'error';
}
async function model() {
  if (typeof fetch !== 'function') { console.log('MODEL: needs Node.js 18 or later (fetch)'); return 1; }
  const env = Object.assign({}, dotenv(), process.env), n = Math.max(1, Math.min(100, parseInt(opt('--n', '20'), 10) || 20));
  let name = opt('--provider', ''), key = '', from = '';
  for (const [p, d] of Object.entries(PROVIDERS)) { if (name && p !== name) continue; const k = d.keys.find(x => env[x]); if (k) { name = p; key = env[k]; from = k; break; } }
  if (!PROVIDERS[name] && name) { console.log(`MODEL: unknown provider '${name}' (gemini, openai, anthropic)`); return 1; }
  if (!key) { console.log(`MODEL SKIP: no model key found in the environment, .env.local or .env (looked for ${Object.values(PROVIDERS).flatMap(d => d.keys).join(', ')}). If the demo calls a model, put its key there and run hk preflight model again.`); return 2; }
  const P = PROVIDERS[name], m = opt('--model', P.model), base = (process.env.HK_PREFLIGHT_BASE || P.base).replace(/\/+$/, '');
  const t0 = Date.now(), res = await Promise.all(Array.from({ length: n }, async () => {
    const [url, h, body] = P.req(base, key, m);
    try { const r = await fetch(url, { method: 'POST', headers: Object.assign({ 'content-type': 'application/json' }, h), body: JSON.stringify(body), signal: AbortSignal.timeout(30000) });
      const t = await r.text().catch(() => ''); return { k: kind(r.status, t), status: r.status, body: t.replace(/\s+/g, ' ').slice(0, 160) }; }
    catch (e) { return { k: 'net', status: 0, body: String(e.cause && e.cause.code || e.name || e.message) }; }
  }));
  const c = {}; for (const r of res) c[r.k] = (c[r.k] || 0) + 1;
  const first = k => { const r = res.find(x => x.k === k); return r ? ` (HTTP ${r.status}${r.body ? ': ' + r.body.split(key).join('<key>') : ''})` : ''; };
  const what = `${name} ${m}, key from ${from}`, secs = ((Date.now() - t0) / 1000).toFixed(1);
  if (c.billing) { console.log(`MODEL BILLING: ${c.billing} of ${n} requests refused for billing${first('billing')}. ${what}. Turn billing on (or prepay) for this key now, before anyone builds on it.`); return 1; }
  if (c.key) { console.log(`MODEL KEY: the key was refused${first('key')}. ${what}. Check it and its project.`); return 1; }
  if (c.model) { console.log(`MODEL NOT FOUND: '${m}' isn't available to this key${first('model')}. Pick a model it can use (--model <id>) and write it in PLAN.md's Stack.`); return 1; }
  if (c.rate) { console.log(`MODEL RATE LIMIT: ${c.rate} of ${n} requests at once hit 429${first('rate')}. ${what}. A free tier won't survive a live demo plus judges' retries: turn on billing or a paid tier, and add a fallback (a second key or scripted turns marked FAKE:).`); return 1; }
  if (c.net || c.error) { console.log(`MODEL UNREACHABLE: ${(c.net || 0) + (c.error || 0)} of ${n} requests failed${first('net') || first('error')}. ${what}.`); return 1; }
  console.log(`MODEL OK: ${n} of ${n} requests at once answered in ${secs}s. ${what}.`); return 0;
}
const cmds = { model };
const f = cmds[argv[0]];
if (!f) { console.log('hk preflight model [--n 20] [--provider gemini|openai|anthropic] [--model <id>]'); process.exit(1); }
Promise.resolve(f()).then(rc => process.exit(rc), e => { console.log('preflight: ' + e.message); process.exit(1); });
