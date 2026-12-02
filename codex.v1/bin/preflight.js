#!/usr/bin/env node
// preflight.js - kickoff checks that only fail on the day if nobody runs them early (hk preflight).
//   model [--n 20] [--provider gemini|openai|anthropic] [--model <id>]
//     Fires a burst of N tiny requests at the project's model key, at once, the way a live demo and a judge's retries do.
//     Catches what cost Oxford FinHack its live agent: a free-tier key that hits its rate limit (429) under a burst,
//     and billing that isn't set up (402 / "billing" / "prepay"). The key is read from the environment, then .env.local
//     and .env in the project; it is never printed. Costs N one-token requests.
//   deploy [vercel|netlify|fly|render|railway]
//     Is THIS machine able to deploy the demo: the host's CLI installed, logged in, and this folder linked to the project?
//     Oxford FinHack's deploy task sat blocked for 46 minutes on a machine with no Vercel login or team grant. Run it on the
//     machine of the person who deploys. Vercel is checked fully (.vercel/ is gitignored, so a link is per machine); for the
//     other hosts it prints the two commands to confirm by hand. The host comes from the argument, else PLAN.md, else the files.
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
const HOSTS = {
  netlify: ['netlify status', 'netlify link'], fly: ['fly auth whoami', 'fly launch --no-deploy (or an app = line in fly.toml)'],
  render: ['the Render dashboard: you can open the service', 'render.yaml or the service linked to this repo'], railway: ['railway whoami', 'railway link'],
};
function host() {
  const a = argv[1]; if (a && !a.startsWith('-')) return a.toLowerCase();
  let plan = ''; try { plan = fs.readFileSync(path.join(ROOT, '.hackathon', 'PLAN.md'), 'utf8'); } catch {}
  const lines = plan.split(/\r?\n/).filter(l => /^- *(Stack|Live URL|Deploy)/i.test(l)).join(' ').toLowerCase();
  for (const h of ['vercel', 'netlify', 'fly', 'render', 'railway']) if (new RegExp('\\b' + h + '\\b').test(lines)) return h;
  const has = f => fs.existsSync(path.join(ROOT, f));
  if (has('netlify.toml') || has('.netlify')) return 'netlify'; if (has('fly.toml')) return 'fly'; if (has('render.yaml')) return 'render';
  return 'vercel';   // the default host in the rules
}
function run(cmd, args) {
  const r = require('child_process').spawnSync(cmd, args, { cwd: ROOT, encoding: 'utf8', timeout: 30000, windowsHide: true, shell: process.platform === 'win32', stdio: ['ignore', 'pipe', 'pipe'] });
  return { missing: !!(r.error && r.error.code === 'ENOENT') || (process.platform === 'win32' && r.status !== 0 && /not recognized/i.test(r.stderr || '')), code: r.status, out: ((r.stdout || '') + (r.stderr || '')).trim() };
}
function deploy() {
  const h = host();
  if (h !== 'vercel') {
    const c = HOSTS[h]; if (!c) { console.log(`DEPLOY: unknown host '${h}' (vercel, netlify, fly, render, railway)`); return 1; }
    console.log(`DEPLOY CHECK BY HAND (${h}): on the deploying machine, confirm the login (${c[0]}) and the link (${c[1]}) now, before the first deploy is due. hk preflight checks Vercel by itself.`); return 2;
  }
  const w = run('vercel', ['whoami']);
  if (w.missing) { console.log('DEPLOY CLI: the Vercel CLI isn\'t installed on this machine: npm i -g vercel, then vercel login and vercel link here, then hk preflight deploy.'); return 1; }
  if (w.code !== 0) { console.log(`DEPLOY LOGIN: this machine isn't logged in to Vercel (${w.out.split('\n').pop().slice(0, 120)}). The person who deploys runs vercel login in their own terminal (a browser login an agent can't finish), then vercel link here, then hk preflight deploy.`); return 1; }
  const who = w.out.split('\n').map(l => l.replace(/^[>\s]+/, '').trim()).filter(Boolean).pop() || '?';
  let pj = null; try { pj = JSON.parse(fs.readFileSync(path.join(ROOT, '.vercel', 'project.json'), 'utf8')); } catch {}
  if (!pj || !pj.projectId) { console.log(`DEPLOY LINK: logged in to Vercel as ${who}, but this folder isn't linked to a project: run vercel link here (choose the team that will own the demo URL; if it isn't listed, ask its owner for access now), then hk preflight deploy.`); return 1; }
  console.log(`DEPLOY OK: logged in to Vercel as ${who}; this folder is linked to ${pj.projectName || pj.projectId}${pj.orgId ? ' (team ' + pj.orgId + ')' : ''}.`); return 0;
}
const cmds = { model, deploy };
const f = cmds[argv[0]];
if (!f) { console.log('hk preflight model [--n 20] [--provider gemini|openai|anthropic] [--model <id>] | deploy [vercel|netlify|fly|render|railway]'); process.exit(1); }
Promise.resolve(f()).then(rc => process.exit(rc), e => { console.log('preflight: ' + e.message); process.exit(1); });
