#!/usr/bin/env node
// smoke.js - play .hackathon/demo-steps.md as a fast, deterministic demo check (hk smoke [url] [--no-browser] [--quiet] [--no-log]).
// The steps file is the one the backup video and the rehearsal use (goto | click | type | press | wait | say, one per line).
//   Without a browser: every goto URL answers 2xx within 3 s, and so does every API the demo calls: "> api GET /api/health" lines in the
//   steps file (a quoted line, which the video's player skips) and the /api/... paths PLAN.md's demo path names.
//   With a browser (playwright-core from Hack Design's .design/, or the project's own): the clicks, types and presses run too, and a
//   console error or a failed step is a FAIL. say lines are skipped; a wait is capped at 2 s.
// One PASS or FAIL line per step, then "SMOKE GREEN ..." or "SMOKE RED: <the first failure>" on the last line; exit 0 green, 1 red,
// 2 when there is nothing to play. hk smoke turns the result into hk demo green|red.
'use strict';
const fs = require('fs'), path = require('path');
const argv = process.argv.slice(2), flag = f => argv.includes(f);
const ROOT = process.env.HK_ROOT || process.cwd(), H = path.join(ROOT, '.hackathon');
const TMO = Math.max(200, Number(process.env.HK_SMOKE_TIMEOUT_MS) || 3000), BUDGET = Math.max(2000, Number(process.env.HK_SMOKE_BUDGET_MS) || 28000), T0 = Date.now();
const out = [], say = s => { out.push(s); if (!flag('--quiet')) console.log(s); };
const rd = f => { try { return fs.readFileSync(f, 'utf8').replace(/\r/g, ''); } catch { return ''; } };
const unq = s => s.replace(/^["'`](.*)["'`]$/, '$1');
function end(code, line) { if (flag('--quiet') && code === 1) console.log(out.filter(l => l.startsWith('FAIL')).slice(0, 3).join('\n')); console.log(line); process.exit(code); }

const stepsFile = path.join(H, 'demo-steps.md'), text = rd(stepsFile), plan = rd(path.join(H, 'PLAN.md'));
if (!text.trim()) end(2, 'SMOKE: no steps file at .hackathon/demo-steps.md (/hackathon:go writes one from the demo path; or by hand: goto/click/type/press/wait/say, one per line).');
let base = (argv.find(a => /^https?:\/\//.test(a)) || '').replace(/\/+$/, '');
if (!base) { const m = plan.match(/^- *Live URL[^:]*:\s*(https?:\/\/\S+)/m); if (m) base = m[1].replace(/\/+$/, ''); }
const steps = [], apis = []; let origin = base ? new URL(base).origin : '', fence = false;
text.split('\n').forEach((raw, i) => {
  let l = raw.trim(); if (l.startsWith('```')) { fence = !fence; return; }
  const a = l.match(/^>\s*api\s+(GET|POST|PUT|PATCH|DELETE|HEAD)\s+(\S+)\s*(.*)$/i); if (a) { apis.push({ n: i + 1, method: a[1].toUpperCase(), url: a[2], body: a[3] }); return; }
  if (!l || l.startsWith('#') || l.startsWith('<!--') || l.startsWith('>')) return;
  l = l.replace(/^([-*]|\d+[.)])\s+/, ''); const m = l.match(/^(\S+)\s*(.*)$/); if (!m) return;
  const verb = m[1].toLowerCase().replace(/:$/, ''), arg = m[2].trim();
  if (verb === 'goto') { let u = arg; if (/^(localhost|127\.0\.0\.1)(:\d+)?(\/|$)/.test(u)) u = 'http://' + u;
    if (u.startsWith('/')) u = origin + u; else if (/^https?:\/\//.test(u)) { if (base && argv.some(a => /^https?:\/\//.test(a))) u = base + new URL(u).pathname + new URL(u).search; try { origin = new URL(u).origin; } catch {} }
    steps.push({ n: i + 1, verb, url: u }); }
  else if (verb === 'click') steps.push({ n: i + 1, verb, target: unq(arg) });
  else if (verb === 'type') { const k = arg.indexOf('|'); steps.push({ n: i + 1, verb, target: unq(arg.slice(0, k < 0 ? arg.length : k).trim()), text: k < 0 ? '' : unq(arg.slice(k + 1).trim()) }); }
  else if (verb === 'press') steps.push({ n: i + 1, verb, key: arg });
  else if (verb === 'wait') steps.push({ n: i + 1, verb, seconds: Math.min(2, Number(arg.replace(/s.*$/i, '')) || 0) });
});
// the APIs PLAN.md's demo path names
const dp = (plan.match(/^- *Demo path[^\n]*(\n(?:[ \t]+|\d+\.)[^\n]*)*/m) || [''])[0];
for (const m of dp.matchAll(/(?:\b(GET|POST|PUT|PATCH|DELETE)\s+)?(\/api\/[A-Za-z0-9_\/.-]+)/g)) { const p = m[2].replace(/[.,;:]+$/, '');
  if (!apis.some(a => a.url.endsWith(p))) apis.push({ n: 0, method: m[1] || 'GET', url: p, body: '' }); }
if (!steps.some(s => s.verb === 'goto')) end(2, 'SMOKE: the steps file has no goto <url> step, so there is nothing to check.');
if (!origin) end(2, 'SMOKE: no URL to check: the first goto has no full URL and PLAN.md has no Live URL (hk smoke <url>).');

let fails = 0, first = '';
const fail = (what, why) => { fails++; if (!first) first = `${what}: ${why}`; say(`FAIL  ${what}: ${why}`); };
async function hit(method, url, body) {
  const probe = method !== 'GET' && method !== 'HEAD' && !body; if (probe) body = '{}';   // a POST with no body given: the route must exist and not crash (any answer under 500 but 404/405)
  const c = new AbortController(), t = setTimeout(() => c.abort(), TMO), t0 = Date.now();
  try { const r = await fetch(url, { method, signal: c.signal, redirect: 'follow', headers: body ? { 'content-type': 'application/json' } : {}, body: body || undefined });
    try { await r.arrayBuffer(); } catch {}
    return { ok: probe ? r.status < 500 && r.status !== 404 && r.status !== 405 : r.status >= 200 && r.status < 300, why: `HTTP ${r.status}${probe ? ' (probe with {})' : ''}`, ms: Date.now() - t0 }; }
  catch (e) { return { ok: false, why: e.name === 'AbortError' ? `no answer within ${TMO / 1000} s` : 'no connection (' + String((e.cause && e.cause.code) || e.message).split('\n')[0] + ')', ms: Date.now() - t0 }; }
  finally { clearTimeout(t); }
}
function findPw() {
  if (flag('--no-browser') || process.env.HK_SMOKE_BROWSER === 'off') return null;
  for (const d of [path.join(ROOT, '.design'), ROOT]) for (const n of ['playwright-core', 'playwright']) {
    try { const req = require('module').createRequire(path.join(d, 'noop.js')); const m = req(n); if (m && m.chromium) return m; } catch {} }
  return null;
}
(async () => {
  const seen = new Set();
  for (const s of steps.filter(s => s.verb === 'goto')) { if (seen.has(s.url)) continue; seen.add(s.url);
    const r = await hit('GET', s.url); if (r.ok) say(`PASS  step ${s.n} goto ${s.url} (${r.why}, ${r.ms} ms)`); else fail(`step ${s.n} goto ${s.url}`, r.why); }
  for (const a of apis) { const u = /^https?:/.test(a.url) ? a.url : origin + (a.url.startsWith('/') ? '' : '/') + a.url;
    const r = await hit(a.method, u, a.body); if (r.ok) say(`PASS  api ${a.method} ${a.url} (${r.why}, ${r.ms} ms)`); else fail(`api ${a.method} ${a.url}`, r.why); }
  let mode = 'no browser', acted = 0;
  const pw = !fails && steps.some(s => s.verb !== 'goto' && s.verb !== 'wait') ? findPw() : null;
  if (pw) { let browser;
    let why = '';   // Playwright's own browser, else the Chrome on this machine
    for (const o of [{}, { channel: 'chrome' }, { executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' }, { executablePath: '/Applications/Chromium.app/Contents/MacOS/Chromium' }]) {
      if (o.executablePath && !fs.existsSync(o.executablePath)) continue;
      try { browser = await pw.chromium.launch({ headless: true, timeout: 10000, ...o }); break; } catch (e) { why = why || String(e.message).split('\n')[0].slice(0, 100); } }
    if (!browser) say('SKIP  browser steps: no browser to start (' + why + '): npx playwright install chromium');
    if (browser) { mode = 'browser'; const page = await browser.newPage(), errs = [];
      // a failed request is reported with its URL (a missing favicon is not a broken demo); other console errors as they are
      page.on('console', m => { if (m.type() === 'error' && !/Failed to load resource/.test(m.text())) errs.push(m.text().slice(0, 140)); }); page.on('pageerror', e => errs.push(String(e.message).slice(0, 140)));
      page.on('response', r => { if (r.status() >= 400 && !/\/favicon\.|apple-touch-icon/.test(r.url())) errs.push(`HTTP ${r.status()} ${r.url().slice(0, 110)}`); });
      for (const s of steps) { if (Date.now() - T0 > BUDGET) { say(`SKIP  step ${s.n} and later: out of time (${BUDGET / 1000} s)`); break; }
        try {
          if (s.verb === 'goto') await page.goto(s.url, { waitUntil: 'load', timeout: TMO * 2 });
          else if (s.verb === 'click') { const byText = page.getByText(s.target, { exact: false }).first(); if (await byText.count()) await byText.click({ timeout: TMO }); else await page.locator(s.target).first().click({ timeout: TMO }); }
          else if (s.verb === 'type') await page.locator(s.target).first().fill(s.text, { timeout: TMO });
          else if (s.verb === 'press') await page.keyboard.press(s.key);
          else if (s.verb === 'wait') await page.waitForTimeout(s.seconds * 1000);
          if (s.verb !== 'goto' && s.verb !== 'wait') { acted++; say(`PASS  step ${s.n} ${s.verb} ${s.target || s.key}`); }
        } catch (e) { fail(`step ${s.n} ${s.verb} ${s.target || s.url || s.key || ''}`.trim(), String(e.message).split('\n')[0].slice(0, 140)); break; }
      }
      if (!fails && errs.length) fail('console', `${errs.length} error(s) in the browser console: ${errs[0]}`);
      else if (!fails) say('PASS  no console errors');
      await browser.close().catch(() => {});
    } }
  const secs = ((Date.now() - T0) / 1000).toFixed(1);
  if (fails) end(1, `SMOKE RED: ${first} (${fails} failed, ${secs} s, ${mode})`);
  // pages that load are not yet a demo that works: DEMO GREEN is only logged once an API or a click, type or press was checked too
  end(0, `SMOKE GREEN ${origin} (${seen.size} page(s), ${apis.length} API call(s), ${mode}, ${secs} s)` + (apis.length + acted ? '' : ' [pages only: not logged as DEMO GREEN; add click or type steps, or "> api GET /api/..." lines]'));
})().catch(e => end(1, 'SMOKE RED: the smoke run itself failed: ' + String(e.message).split('\n')[0]));
