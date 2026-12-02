#!/usr/bin/env node
// ui.js - the dashboard for the hackathon harness (hk ui): one local page with the clock, the team board, the feed
// and buttons for the board commands. One file, no dependencies, Node >= 16.
//
// It reads the harness's files in .hackathon/ (the same ones hk and the agents use) and runs `hk` for every change,
// so there is one engine and no second copy of the state. It costs no tokens.
//
//   node ui.js --root <project> --hk <path to bin/hk> [--port N]
//
// Safety: it listens on 127.0.0.1 only, every request needs the token in .hackathon/.ui (the URL hk ui opens carries it),
// the Host header must be local (no DNS rebinding), and only the hk commands in ALLOW can be run, with their arguments
// passed as an argument list (never through a shell).
'use strict';
const fs = require('fs'), path = require('path'), os = require('os'), http = require('http'), cp = require('child_process'), crypto = require('crypto');

const argv = process.argv.slice(2), opt = k => { const i = argv.indexOf(k); return i >= 0 ? argv[i + 1] : ''; };
const ROOT = path.resolve(opt('--root') || process.env.HK_ROOT || process.cwd());
const HK = opt('--hk') || path.join(__dirname, 'hk');
const H = path.join(ROOT, '.hackathon'), WT = path.join(H, 'state'), UIF = path.join(H, '.ui');
const PITCH_FILE = path.join(H, 'PITCH.md'), PITCH_LIMIT = 256 * 1024;
const GCONF = path.join(process.env.XDG_CONFIG_HOME || path.join(os.homedir(), '.config'), 'hackathon-harness');
const TOKEN = crypto.randomBytes(18).toString('hex');
const rd = f => { try { return fs.readFileSync(f, 'utf8'); } catch { return ''; } };
const first = f => rd(f).split('\n')[0].replace(/\r/g, '').trim();
const num = (v, d) => { const x = Number(v); return Number.isFinite(x) && String(v).trim() !== '' ? x : d; };

// ---------- reading the harness's files ----------
function table(md) {   // a markdown table -> one object per row, keyed by the header cells
  const lines = md.split('\n').map(l => l.trim()).filter(l => l.startsWith('|'));
  if (lines.length < 2) return [];
  const cells = l => l.replace(/^\|/, '').replace(/\|$/, '').split('|').map(c => c.trim());
  const head = cells(lines[0]);
  return lines.slice(1).filter(l => !/^\|[\s:|-]+\|?$/.test(l)).map(l => { const c = cells(l), r = {}; head.forEach((h, i) => { r[h] = c[i] === undefined ? '' : c[i]; }); r._cells = c; return r; });
}
function deadlineMs(d) {   // local time, or with a zone (Z, +01:00, -0500); mirrors hk clock_min and hh.js
  const m = String(d || '').trim().match(/^(\d{4})-(\d\d)-(\d\d)[T ](\d\d):(\d\d)(?::\d\d)?\s*(Z|[+-]\d\d:?\d\d)?$/i); if (!m) return null;
  if (!m[6]) return new Date(+m[1], m[2] - 1, +m[3], +m[4], +m[5]).getTime();
  const z = /^z$/i.test(m[6]) ? 0 : (m[6][0] === '-' ? -1 : 1) * (+m[6].slice(1, 3) * 60 + +m[6].slice(-2));
  return Date.UTC(+m[1], m[2] - 1, +m[3], +m[4], +m[5]) - z * 60000;
}
function stamped(text, me) {   // LOG/DECISIONS/MEMORY lines -> { at (ms, when a day mark dates it), t, who, verb, text }
  const out = []; let day = null;
  for (const raw of text.split('\n')) {
    const l = raw.replace(/\r$/, ''); if (!l.trim()) continue;
    const d = l.match(/^# (\d{4})-(\d\d)-(\d\d)$/); if (d) { day = [+d[1], d[2] - 1, +d[3]]; continue; }
    const m = l.match(/^(\d\d):(\d\d) (@[^\s]+) ?(\S*) ?(.*)$/); if (!m) continue;
    const at = day ? Date.UTC(day[0], day[1], day[2], +m[1], +m[2]) : null;
    const body = (m[4] + ' ' + m[5]).trim();
    out.push({ at, t: m[1] + ':' + m[2], who: m[3], verb: m[4], text: m[5], body,
      forMe: !!me && m[3] !== '@' + me && new RegExp('(^|[\\s(])@' + me.replace(/[^\w-]/g, '') + '([\\s:,.;)]|$)').test(body) });
  }
  return out;
}
// ---------- usage ----------
// Each machine counts its own tokens when a turn ends (the Stop hook, from the transcripts) and sends the totals with board
// updates it already makes (COST.md). Reading them here costs no tokens and no fetch of its own; this machine's own numbers
// are read straight from its files, so they are current.
const kM = (n, u) => num(n, 0) * (u === 'M' ? 1e6 : u === 'k' ? 1e3 : 1);
function tokenCells(cell, legacy) {   // "sonnet:120000:3100000 opus:..." (5.0), else the older "sonnet out=120k opus out=1.2M"
  const out = String(cell || '').split(/\s+/).map(x => x.split(':')).filter(p => p.length === 3 && p[0]).map(p => ({ model: p[0], out: num(p[1], 0), in: num(p[2], 0) }));
  if (out.length) return out;
  const re = /(\S+) out=([\d.]+)([kM]?)/g; let m; while ((m = re.exec(String(legacy || '')))) out.push({ model: m[1], out: kM(m[2], m[3]), in: null });
  return out;
}
const limitCells = c => String(c || '').split(/\s+/).map(x => x.split(':')).filter(p => p.length === 3 && /^(5h|7d|spend)$/.test(p[0])).map(p => ({ k: p[0], used: num(p[1], 0), resets: num(p[2], 0) * 1000 }));
const ctxCell = c => { const m = /(?:^|\s)ctx:(\d+):(\d+)/.exec(String(c || '')); return m ? { tokens: +m[1], at: +m[2] * 1000 } : null; };   // how big that person's session is, and when it was measured
let own = { at: -1, models: [] };
function ownTokens() {   // this clone's totals by model, re-read only when a session's file changed
  const d = path.join(H, '.cost'); let at = 0; try { at = fs.statSync(d).mtimeMs; } catch { return []; }
  if (at === own.at) return own.models; const by = {};
  try { for (const f of fs.readdirSync(d)) { if (!f.endsWith('.tsv')) continue;
    for (const l of rd(path.join(d, f)).split('\n')) { const p = l.split('\t'); if (p.length < 5) continue; const k = p[0].replace(/^claude-/, '').replace(/-[0-9].*$/, ''); if (!k) continue;
      by[k] = by[k] || { model: k, out: 0, in: 0 }; by[k].out += num(p[4], 0); by[k].in += num(p[1], 0) + num(p[2], 0) + num(p[3], 0); } } } catch {}
  own = { at, models: Object.values(by).sort((a, b) => (a.model < b.model ? -1 : 1)) }; return own.models;
}
function usage(me, people, costRows, log, cfg) {
  const rows = {}; for (const r of costRows) if (r.id) rows[r.id] = r;
  const list = people.map(p => { const r = rows[p.name] || {}, u = String(r.usage || '').trim();
    let usd = /^[0-9]+(\.[0-9]+)?$/.test(u) ? Number(u) : null, models = tokenCells(r._cells && r._cells[2], u), live = false, limits = limitCells(r._cells && r._cells[3]), ctx = ctxCell(r._cells && r._cells[3]);
    if (me && p.name === '@' + me) { const o = ownTokens(), t = first(path.join(H, '.hh', 'cost-total')), l = limitCells(first(path.join(H, '.hh', 'limits'))); if (l.length) { limits = l; live = true; } const cx = /^(\d+) (\d+)/.exec(first(path.join(H, '.hh', 'ctx'))); if (cx) ctx = { tokens: +cx[1], at: +cx[2] * 1000 }; if (o.length) { models = o; live = true; } if (/^[0-9]+(\.[0-9]+)?$/.test(t)) { usd = Number(t); live = true; } }
    const ins = models.filter(m => m.in !== null);
    return { name: p.name, usd, models, out: models.reduce((a, m) => a + m.out, 0), in: ins.length ? ins.reduce((a, m) => a + m.in, 0) : null, ageMin: live ? 0 : p.ageMin, live, limits, ctx }; });
  const tasks = [];   // what each finished task took, from its DONE line
  for (const l of log) { if (l.verb !== 'DONE') continue; const m = l.text.match(/^(\S+) -> .*\(usage: out ([\d.]+)([kM]?), in ([\d.]+)([kM]?)\)\s*$/); if (m && kM(m[2], m[3]) > 0) tasks.push({ id: m[1], who: l.who, out: kM(m[2], m[3]), in: kM(m[4], m[5]) }); }
  const withUsd = list.filter(p => p.usd !== null);
  return { people: list, totalOut: list.reduce((a, p) => a + p.out, 0), totalUsd: withUsd.length ? withUsd.reduce((a, p) => a + p.usd, 0) : null, noUsd: list.filter(p => p.usd === null && p.out > 0).map(p => p.name),
    budget: num(cfg.budget_usd, 0), cap: num(cfg.context_cap, 0), nightBudget: cfg.night === 'on' ? num(cfg.night_budget, 0) : 0, tasks: tasks.sort((a, b) => b.out - a.out).slice(0, 6) };
}

let startMs = null;   // when the board began (first commit on the state branch): the left end of the time ribbon
let findingStart = false;
function boardStart() {
  if (startMs === null && !findingStart && fs.existsSync(path.join(WT, '.git'))) {
    findingStart = true;
    cp.execFile('git', ['-C', WT, 'log', '--reverse', '--format=%ct'], { timeout: 5000, windowsHide: true }, (err, out) => {
      findingStart = false;
      if (!err) startMs = Number(out.split('\n')[0]) * 1000 || null;
    });
  }
  return startMs;
}
// ---------- settings ----------
// Every setting, its default and the environment variable that overrides it come from hk itself (CFG_DEFS, profile_kv), read
// once, so the drawer can never list a setting hk doesn't know or miss one it does. Values come from MODE.md on every update.
let defs = null;
function cfgDefs() {
  if (defs) return defs;
  const src = rd(HK), list = [], profiles = {};
  const m = src.match(/^CFG_DEFS="([^"]*)"/m);
  for (const d of (m ? m[1] : '').split(/\s+/).filter(Boolean)) { const p = d.split(':'); list.push({ key: p[0], def: p.slice(1, -1).join(':'), env: p[p.length - 1] }); }
  for (const pm of src.matchAll(/^\s*(\w+)\)\s+echo "(profile=\1 [^"]*)";;/gm)) {
    const kv = {}; for (const x of pm[2].split(/\s+/)) { const i = x.indexOf('='); if (i > 0) kv[x.slice(0, i)] = x.slice(i + 1); }
    profiles[pm[1]] = kv;
  }
  return (defs = { list, profiles });
}
function settingsView(cfg) {
  const { list, profiles } = cfgDefs();
  const items = list.map(d => {
    const envV = d.env ? (process.env[d.env] || '') : '', team = cfg[d.key] && cfg[d.key] !== '-' ? cfg[d.key] : '';
    return { key: d.key, def: d.def, env: d.env, value: envV || team || d.def, team, source: envV ? 'env' : team ? 'team' : 'default' };
  });
  return { profile: (cfg.profile && cfg.profile !== '-') ? cfg.profile : 'sprint', profiles, items };
}

function pitchRevision() {
  try {
    const st = fs.lstatSync(PITCH_FILE);
    return [st.ino, st.size, st.mtimeMs, st.ctimeMs].join(':');
  } catch { return ''; }
}

function cockpitView(log, plan, demos, tasks, clock) {
  const scores = { judge: [], polish: [], originality: [] }, lastEvent = new Map(), blockReasons = new Map();
  const go = {};
  let recorded = false, videoCheckFailed = false, rehearsals = 0, demoGuard = null;
  for (const l of log) {
    lastEvent.set(l.who, { at: l.at, t: l.t, body: l.body.slice(0, 160) });
    let m;
    if (l.verb === 'JUDGE-ME' && (m = l.text.match(/^(\d+(?:\.\d+)?)\/5:\s*.+;\s*top gap:\s*(.+)$/)) && +m[1] <= 5)
      scores.judge.push({ score: +m[1], gap: m[2] });
    if (l.verb === 'POLISH' && (m = l.text.match(/^(\d+)\/100 to (\d+)\/100 in (\d+) rounds?:\s*(.+)$/)) && +m[1] <= 100 && +m[2] <= 100)
      scores.polish.push({ before: +m[1], after: +m[2], rounds: +m[3], fix: m[4] });
    if (l.verb === 'ORIGINALITY' && (m = l.text.match(/^(DISTINCT|OVERLAPS|CLONE) (.+?):\s*(.+)$/)))
      scores.originality.push({ verdict: m[1], idea: m[2], overlap: m[3] });
    if (l.verb === 'BLOCKED' && (m = l.text.match(/^([^\s:]+)[:\s]*(.*)$/)) && m[2])
      blockReasons.set(m[1], m[2].slice(0, 200));
    if (l.verb === 'DEMO' && /^RECORDED\s+\S/.test(l.text)) { recorded = true; videoCheckFailed = false; }
    if (l.verb === 'DEMO-VIDEO' && (m = l.text.match(/^.+ \d+(?:\.\d+)?s voice=(?:yes|no) captions=(?:yes|no) check=(PASS|FAIL)$/))) {
      videoCheckFailed = m[1] === 'FAIL';
      if (!videoCheckFailed) recorded = true;
    }
    if (l.verb === 'DEMO' && /^REHEARSED(?:\s|$)/.test(l.text)) rehearsals++;
    if (l.verb === 'DEMO-GUARD' && (m = l.text.match(/^(PASS|FAIL) (\S+):\s+(.+)$/)))
      demoGuard = { verdict: m[1], check: m[3].slice(0, 240), at: l.at, t: l.t };
    if (l.verb === 'GO' && (m = l.text.match(/^(intake|ideas|plan|design|scaffold|ready) done at \+(\d+)m:\s+(.+)$/)) && Number.isSafeInteger(+m[2]))
      go[m[1]] = { minutes: +m[2], detail: m[3].slice(0, 160) };
  }
  const green = demos.find(d => /^GREEN\b/.test(d.text));
  const pitch = (plan.match(/^- *One-line pitch[^:\r\n]*:\s*([^\r\n]+)/m) || [])[1]?.trim().slice(0, 200) || '';
  const slot = (plan.match(/^-\s*Demo slot(?:\s*\([^\n]*?\))?\s*:\s*([^\r\n]*)/im) || [])[1];
  const minutes = slot && slot.match(/\b\d+(?:\.\d+)?/);
  const seconds = minutes ? Math.floor(+minutes[0] * 60) : 0;   // the first number is the spoken demo slot, as in hk pitch time
  const blocked = tasks.filter(t => t.status === 'blocked' || (t.status !== 'done' && t.waiting.length)).map(t => ({
    id: t.id, owner: t.owner, claim: t.status === 'blocked',
    reason: t.status === 'blocked' ? blockReasons.get(t.id) || 'Needs a human' : 'Waits for ' + t.waiting.join(', '),
  }));
  return {
    start: deadlineMs(first(path.join(H, 'start'))),
    pitch,
    polishAt: clock.polishAt, freezeAt: clock.freezeAt,
    scores: Object.fromEntries(Object.entries(scores).map(([k, v]) => [k, v.slice(-2)])),
    demoGuard, go, pitchRevision: pitchRevision(),
    lastEvent: Object.fromEntries(lastEvent), blocked,
    kit: kitExists(),
    demo: { slotSeconds: seconds > 0 && seconds <= 3600 ? seconds : 180, firstGreen: green ? { at: green.at, t: green.t } : null,
      recorded, videoCheckFailed, rehearsals },
  };
}

function state() {
  const me = first(path.join(H, '.me')).toLowerCase(), nowMs = Date.now(), nowS = Math.floor(nowMs / 1000);
  const cfg = {}; for (const r of table(rd(path.join(WT, 'MODE.md')))) if (r.id) cfg[r.id] = r.value || '';
  const c = (k, d) => (cfg[k] && cfg[k] !== '-' ? cfg[k] : d);
  const staleS = num(c('stale_min', 45), 45) * 60;
  // people
  const costRows = table(rd(path.join(WT, 'COST.md'))), cost = {}; for (const r of costRows) if (r.id) cost[r.id] = r.usage || '';
  const people = table(rd(path.join(WT, 'SEEN.md'))).filter(r => /^@/.test(r.id || '')).map(r => {
    const seen = num(r.seen, 0); return { name: r.id, seen, ageMin: seen ? Math.max(0, Math.floor((nowS - seen) / 60)) : null, stale: !seen || nowS - seen > staleS, ver: (r._cells[2] || '').replace(/^-$/, ''), usage: cost[r.id] || '', tasks: [] };
  });
  const person = {}; for (const p of people) person[p.name] = p;
  // tasks
  const meta = {}; for (const r of table(rd(path.join(WT, 'TASKMETA.md')))) if (r.id) meta[r.id] = r;
  const rev = {}; for (const r of table(rd(path.join(WT, 'REVIEWS.md')))) if (r.id) rev[r.id] = r;
  const rows = table(rd(path.join(WT, 'BOARD.md'))).filter(r => r.id), st = {};
  for (const r of rows) st[r.id] = r.status;
  const tasks = rows.map(r => {
    const deps = (r.deps || '').split(',').map(d => d.trim()).filter(d => d && d !== '-');
    const waiting = deps.filter(d => st[d] !== 'done'), owner = r.owner || '-', status = r.status || 'todo', m = meta[r.id] || {}, rv = rev[r.id];
    if (person[owner] && status !== 'done') person[owner].tasks.push(r.id);
    return { id: r.id, owner, status, deps, waiting, ref: r.ref || '', size: m.size && m.size !== '-' ? m.size : '', budget: m.budget && m.budget !== '-' ? m.budget : '',
      ready: status === 'todo' && owner === '-' && !waiting.length, mine: !!me && owner === '@' + me,
      stale: status === 'doing' && !!person[owner] && person[owner].stale,
      review: rv ? { state: rv.state, round: rv.round, reviewer: rv.reviewer, ref: rv.ref } : null };
  });
  // clock
  const dl = deadlineMs(first(path.join(H, 'deadline'))), mins = dl === null ? null : Math.floor((dl - nowMs) / 60000);
  const polishAt = num(c('polish_at', 240), 240), freezeAt = num(c('freeze_at', 60), 60);
  const phase = mins === null ? 'none' : mins <= 0 ? 'over' : mins <= freezeAt ? 'freeze' : mins <= polishAt ? 'polish' : 'build';
  // modes (mirrors hk eff_auto / hh.js autoOn)
  const loc = first(path.join(H, '.auto')).split(/\s+/), solo = c('solo', '');
  let auto = false, until = 0;
  if (!(mins !== null && mins <= 0)) {
    if (solo) { if (solo === '@' + me && loc[0] !== 'off') { auto = true; until = num(cfg.solo_until, 0); } }
    else if (loc[0]) { if (loc[0] === 'on') { auto = true; until = num(loc[1], 0); } }
    else if (cfg.auto === 'on') { auto = true; until = num(cfg.auto_until, 0); }
    if (until && nowS >= until) auto = false;
  }
  const log = stamped(rd(path.join(WT, 'LOG.md')), me);
  const demos = log.filter(l => l.verb === 'DEMO' && /^(GREEN|RED)\b/.test(l.text));
  const lastDemo = demos[demos.length - 1];
  // night shift
  let night = null;
  if (cfg.night === 'on' || fs.existsSync(path.join(WT, 'MORNING.md'))) {
    const nm = rd(path.join(WT, 'NIGHT.md')), sec = h => { const o = []; let on = false; for (const l of nm.split('\n')) { if (/^##[^#]/.test(l)) { on = l.replace(/^##\s*/, '').toLowerCase().startsWith(h); continue; } if (on && l.trim()) o.push(l.trim()); } return o; };
    night = { on: cfg.night === 'on', until: num(cfg.night_until, 0) * 1000, goal: (sec('goal')[0] || '').slice(0, 200), doneWhen: sec('done when').filter(l => /^[-*]/.test(l)).slice(0, 20),
      goalRound: num(cfg.night_goal_round, 0), goalRounds: num(c('goal_rounds', 3), 3), budget: num(cfg.night_budget, 0), report: rd(path.join(WT, 'MORNING.md')).slice(0, 20000) };
  }
  let fleet = []; try { fleet = fs.readdirSync(path.join(H, 'fleet'), { withFileTypes: true }).filter(d => d.isDirectory() && !d.name.startsWith('.') && fs.existsSync(path.join(H, 'fleet', d.name, '.git'))).map(d => d.name); } catch {}
  const guard = rd(path.join(H, '.hh', 'guard.log')).split('\n').filter(Boolean).slice(-8).map(l => { const p = l.split('\t'); return { at: Date.parse(p[0]) || null, decision: p[1] || '', ids: p[2] || '', what: (p[3] || '').slice(0, 160) }; });
  const offAt = num(first(path.join(H, '.offline')), 0);
  const plan = rd(path.join(H, 'PLAN.md'));
  const clock = { deadline: dl, minsLeft: mins, phase, polishAt, freezeAt, start: boardStart() };
  return {
    project: path.basename(ROOT), root: ROOT, me, now: nowMs, setUp: !!me && fs.existsSync(path.join(WT, 'BOARD.md')),
    clock,
    modes: { auto, autoUntil: until * 1000, solo, night: cfg.night === 'on', demoFirst: (first(path.join(H, '.demofirst')) || c('demo_first', 'on')) !== 'off', fleet: num(c('fleet', 0), 0),
      profile: c('profile', 'sprint'), paused: fs.existsSync(path.join(H, '.paused')) || fs.existsSync(path.join(H, '.off')), guard: c('guard', 'off'), gate: c('handoff_gate', 'off') },
    pitch: ((plan.match(/^- *One-line pitch:(.*)$/m) || [])[1] || '').trim().slice(0, 200),
    orch: /^@[a-z0-9_-]+$/.test(cfg.orch || '') ? cfg.orch : null,
    tasks, people, usage: usage(me, people, costRows, log, cfg), agent: agentView(), log: log.slice(-120), decisions: stamped(rd(path.join(WT, 'DECISIONS.md')), me).slice(-40), memory: stamped(rd(path.join(WT, 'MEMORY.md')), me).slice(-60),
    demo: lastDemo ? { state: /^GREEN/.test(lastDemo.text) ? 'green' : 'red', t: lastDemo.t, at: lastDemo.at, text: lastDemo.text.replace(/^(GREEN|RED)\s*/, '') } : null,
    demos: demos.filter(d => d.at).map(d => ({ at: d.at, green: /^GREEN/.test(d.text) })).slice(-40),
    settings: settingsView(cfg),
    night, fleet, guard, offline: offAt > 0 && nowS - offAt < 120, fetchedAt: num(first(path.join(H, '.fetched')), 0) * 1000,   // when the board was last fetched from the remote
    ...(cockpitEnabled() ? { cockpit: cockpitView(log, plan, demos, tasks, {
      polishAt: num(process.env.HK_POLISH_AT, polishAt), freezeAt: num(process.env.HK_FREEZE_AT, freezeAt),
    }) } : {}),
  };
}

// ---------- running hk ----------
// what the page may run: the board commands, and the mode switches a human makes (the page is the human)
const CHECKS = Object.freeze({ next: ['next'], pitch: ['pitch-check'], team: ['team-check'], sponsor: ['sponsor-check'], kit: ['kit', 'check'] });
const ALLOW = { orch: ['take', 'give', 'release', 'show'], assign: 1, direct: 1, sync: 1, claim: 1, release: 1, done: 1, reopen: 1, add: 1, size: 1, budget: 1, log: 1, note: 1, decide: 1, remember: 1, forget: 1, demo: 1, next: 1, digest: 1,
  doctor: 1, status: 1, auto: 1, solo: 1, night: ['stop', 'status', 'report', 'start'], fleet: ['on', 'off', 'status', 'sweep'], config: ['show', 'get', 'set', 'profile'], 'demo-first': 1, pause: 1, resume: 1, repair: ['--check'] };
const COCKPIT_READS = [CHECKS.pitch, CHECKS.team, CHECKS.sponsor, CHECKS.kit, ['clock'], ['clock', '--minutes']];
const readAllowed = args => COCKPIT_READS.some(a => a.length === args.length && a.every((v, i) => v === args[i]));
function kitExists() {
  const f = path.resolve(path.dirname(HK), 'ext', 'kit');   // $HK_PLUGIN/bin/ext/kit for the hk this server runs
  try { fs.accessSync(f, fs.constants.X_OK); return fs.statSync(f).isFile(); } catch { return false; }
}
function humanToken() {   // hk accepts HK_HUMAN_TOKEN for its humans-only switches: made once per machine, readable by you only
  const f = path.join(GCONF, 'human-token'); let t = first(f);
  if (!t) { t = crypto.randomBytes(18).toString('hex'); try { fs.mkdirSync(GCONF, { recursive: true, mode: 0o700 }); fs.writeFileSync(f, t + '\n', { mode: 0o600 }); } catch { return ''; } }
  return t;
}
function runHk(args, cb, readOnly = false) {
  const env = Object.assign({}, process.env, { HK_ROOT: ROOT });
  delete env.HK_HUMAN_TOKEN;
  if (!readOnly) {
    env.HK_HUMAN_TOKEN = humanToken();
    if (args[0] === 'demo' && /^rehearsed$/i.test(args[1]) && !env.HK_HUMAN_TOKEN)
      return cb({ code: 1, out: 'Could not verify the human token. Run hk demo rehearsed from your terminal.' });
  }
  delete env.CLAUDECODE; delete env.CLAUDE_PROJECT_DIR;
  let out = '', done = false;
  const add = data => { if (out.length < 20000) out = (out + data).slice(0, 20000); };
  const fin = (code) => { if (done) return; done = true; cb({ code, out }); };
  const ownGroup = readOnly && process.platform !== 'win32';
  let p; try { p = cp.spawn('bash', [HK, ...args], { cwd: ROOT, env, stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true, detached: ownGroup }); } catch (e) { return cb({ code: 1, out: String(e.message) }); }
  const t = setTimeout(() => {
    try { if (ownGroup) process.kill(-p.pid, 'SIGKILL'); else p.kill(); } catch {}
    if (readOnly) out = 'Unavailable. Retry with hk ' + args.join(' ') + '.';
    else add('\n(hk took over 90 seconds and was stopped)');
    fin(1);
  }, readOnly ? 8000 : 90000);
  p.stdout.on('data', add); p.stderr.on('data', add);
  p.on('error', e => { clearTimeout(t); add(String(e.message)); fin(1); });
  p.on('close', code => { clearTimeout(t); fin(code === null ? 1 : code); });
}
function allowed(args) {
  if (!Array.isArray(args) || !args.length || args.length > 14) return false;
  if (args.some(a => typeof a !== 'string' || a.length > 4000 || a.includes('\u0000'))) return false;
  if (readAllowed(args)) return cockpitEnabled() && (args[0] !== 'kit' || kitExists());
  if (!Object.prototype.hasOwnProperty.call(ALLOW, args[0])) return false;
  const rule = ALLOW[args[0]];
  return rule === 1 || rule.includes(args[1] || '');
}

const configFile = path.join(WT, 'MODE.md');
let cockpitSwitch = {};
function updateCockpitSwitch() {
  if (process.env.HK_OFF_cockpit === '1') return Promise.resolve();
  const stamp = mtime(configFile);
  if (stamp === cockpitSwitch.stamp) return cockpitSwitch.pending;
  const entry = { stamp, enabled: !/^\|\s*cockpit\s*\|\s*off\s*\|/m.test(rd(configFile)) };
  cockpitSwitch = entry;
  entry.pending = new Promise(resolve => runHk(['config', 'get', 'cockpit'], r => {
    if (r.code === 0) entry.enabled = r.out.trim() !== 'off';
    resolve();
  }, true));
  return entry.pending;
}
const cockpitEnabled = () => process.env.HK_OFF_cockpit !== '1' && cockpitSwitch.enabled !== false;
function healthRows(key, out) {
  const rows = [];
  const command = /(?:^|:\s+)((?:hk \S+|brew install|gh (?:repo|auth)|claude plugin|npm (?:i\b|--prefix)|xcode-select|vercel (?:login|link)|bash ).*)$/;
  for (const line of out.split(/\r?\n/).map(l => l.trim()).filter(Boolean)) {
    const check = /^(OK|FIX)\s+([^:]+):\s*(.+)$/.exec(line);
    const sponsor = key === 'sponsor' && /^(LOAD-BEARING|DECORATIVE|MISSING)\s+([^:]+):\s*(.+)$/.exec(line);
    if (check) {
      const [, status, label, detail] = check;
      const match = command.exec(detail);
      const repair = match && match[1]
        .replace(/ \((?:then a new session|run it alone; it may need longer)\)$/, '')
        .replace(/, then .*$/, '');
      const retry = /^(model|deploy)$/.test(label) ? 'hk preflight ' + label :
        key === 'kit' && /^[a-z0-9-]+$/.test(label) ? 'hk kit check ' + label : 'hk ' + CHECKS[key].join(' ');
      rows.push({ status, label, detail, ...(status === 'FIX' ? { fix: repair || retry, retry: !repair } : {}) });
    } else if (sponsor) {
      const [, verdict, label, detail] = sponsor;
      rows.push({ status: verdict === 'LOAD-BEARING' ? 'OK' : 'FIX', label, detail: verdict + ' · ' + detail,
        ...(verdict === 'LOAD-BEARING' ? {} : { fix: 'hk sponsor-check', retry: true }) });
    } else if (/^SPONSOR CHECK: no sponsor tech listed\b/.test(line)) {
      rows.push({ status: 'OK', label: 'Sponsor tech', detail: 'No sponsors listed in INTAKE.md or PLAN.md.' });
    } else if (key === 'kit' && /^--\s+/.test(line)) {
      rows.push({ status: 'FIX', label: 'Sponsor kit', detail: line.replace(/^--\s+/, ''), fix: 'hk kit list' });
    } else if (key === 'kit' && /^no sponsors under\b/.test(line)) {
      continue;   // the rest of the output gives the result for each kit
    } else if (key === 'kit' && /\boff\b/.test(line)) {
      rows.push({ status: 'OK', label: 'Sponsor kits', detail: line });
    }
  }
  return rows;
}
const checkCache = new Map();
function cockpitCheck(key) {
  const args = CHECKS[key], cached = checkCache.get(key), ttl = key === 'next' || key === 'pitch' ? 5000 : 60000;
  if (cached && (!cached.at || Date.now() - cached.at < ttl)) return cached.pending;
  const entry = { at: 0 };
  entry.pending = new Promise(resolve => {
    const finish = r => {
      entry.at = Date.now();
      const out = r.out.trim();
      if (key === 'pitch' && r.code === 1 && /^PITCH GATE:/.test(out)) return resolve({ status: 'fix', out });
      if (r.code !== 0) return resolve({ status: 'unavailable' });
      if (key === 'next' || key === 'pitch') {
        const ok = key === 'pitch' ? /^PITCH OK:/.test(out) : !!out;
        return resolve(ok ? { status: 'ok', out } : { status: 'unavailable' });
      }
      const rows = healthRows(key, out);
      resolve(rows.length ? { status: 'ok', rows } : { status: 'unavailable' });
    };
    // hk next migrates legacy boards without TASKMETA.md. A passive check must never trigger that write.
    if (key === 'next' && !fs.existsSync(path.join(WT, 'TASKMETA.md'))) return finish({ code: 1, out: '' });
    runHk(args, finish, true);
  });
  checkCache.set(key, entry);
  return entry.pending;
}

// ---------- your agent: prompts from this page, and what the session said ----------
// A prompt is written as its own file in .hackathon/.hh/inbox/; the harness's hooks deliver it (the idle watcher wakes the session
// within a second; a working agent gets it at its next step) and move it to inbox/taken/. What the agent said is read from Claude
// Code's own transcript of the session, which costs nothing.
const HH = path.join(H, '.hh'), AG = path.join(HH, 'agent'), IBD = path.join(HH, 'inbox');   // agent/: busy, idle, watching (touched by the hooks; not watched, the 3-second tick reads them)
const mtime = f => { try { return fs.statSync(f).mtimeMs; } catch { return 0; } };
function sendPrompt(text) {
  text = String(text).replace(/\r\n?/g, '\n').replace(/[\u0000-\u0008\u000b-\u001f\u007f]/g, '').trim();
  if (!text) return { ok: false, out: 'Type something for your agent first.' };
  if (text.length > 4000) return { ok: false, out: 'That is longer than 4,000 characters. Put the detail in a file and point your agent to it.' };
  fs.mkdirSync(IBD, { recursive: true });
  const id = Date.now() + '-' + crypto.randomBytes(3).toString('hex'), tmp = path.join(IBD, '.' + id + '.tmp');
  fs.writeFileSync(tmp, text + '\n'); fs.renameSync(tmp, path.join(IBD, id + '.txt'));   // whole or not at all: a hook never reads half a prompt
  return { ok: true, id };
}
function txDir() {   // Claude Code's transcripts for this project (the same folder hk cost reads)
  const base = path.join(process.env.CLAUDE_CONFIG_DIR || path.join(os.homedir(), '.claude'), 'projects');
  const roots = [ROOT]; try { roots.push(fs.realpathSync(ROOT)); } catch {}
  for (const r of roots) { const d = path.join(base, r.replace(/[^A-Za-z0-9]/g, '-')); if (fs.existsSync(d)) return d; }
  return null;
}
let txCache = { key: '', items: [] };
function transcript() {   // the newest session's last messages: the human's (typed there) and the agent's text replies
  const d = txDir(); if (!d) return [];
  let newest = null; try { for (const f of fs.readdirSync(d)) { if (!f.endsWith('.jsonl')) continue; const m = mtime(path.join(d, f)); if (!newest || m > newest.m) newest = { f: path.join(d, f), m }; } } catch {}
  if (!newest) return [];
  let size = 0; try { size = fs.statSync(newest.f).size; } catch {}
  const key = newest.f + ':' + newest.m + ':' + size; if (key === txCache.key) return txCache.items;
  const items = [], byId = new Map(), len = Math.min(size, 600000);
  try {
    const fd = fs.openSync(newest.f, 'r'), buf = Buffer.alloc(len); fs.readSync(fd, buf, 0, len, size - len); fs.closeSync(fd);
    const lines = buf.toString('utf8').split('\n'); if (len < size) lines.shift();
    for (const l of lines) { if (!l) continue; let j; try { j = JSON.parse(l); } catch { continue; }
      if (j.isSidechain || j.isMeta || !j.message) continue;
      const at = Date.parse(j.timestamp) || 0, c = j.message.content;
      if (j.type === 'user') {
        const t = typeof c === 'string' ? c : Array.isArray(c) && !c.some(b => b.type === 'tool_result') ? c.filter(b => b.type === 'text').map(b => b.text).join('\n') : '';
        if (t.trim() && !/^\s*</.test(t)) items.push({ who: 'you', text: t.trim(), at });   // not slash-command and system records
      } else if (j.type === 'assistant' && Array.isArray(c)) {
        const t = c.filter(b => b.type === 'text').map(b => b.text).join('\n').trim(); if (!t) continue;
        const id = j.message.id || j.uuid, prev = byId.get(id);   // a message is logged once per content block
        if (prev) prev.text += '\n' + t; else { const it = { who: 'agent', text: t, at }; byId.set(id, it); items.push(it); }
      }
    }
  } catch {}
  txCache = { key, items: items.slice(-12) }; return txCache.items;
}
function agentView() {
  const now = Date.now(), busy = mtime(path.join(AG, 'busy')), idle = mtime(path.join(AG, 'idle')), watching = mtime(path.join(AG, 'watching'));
  const state = busy && now - busy < 15 * 60e3 ? 'working' : now - watching < 20e3 ? 'waiting' : 'none';   // agent/busy exists only while a turn runs
  const prompts = [];
  const list = (dir, delivered) => { let fs_ = []; try { fs_ = fs.readdirSync(dir).filter(f => /^\d+-[0-9a-f]+\.txt$/.test(f)); } catch {}
    for (const f of fs_) { const id = f.slice(0, -4); let text = rd(path.join(dir, f)).trim(), from = null; const m = /^@@from (@[a-z0-9_-]+)\n/.exec(text); if (m) { from = m[1]; text = text.slice(m[0].length); }
      prompts.push({ id, at: Number(id.split('-')[0]), text: text.slice(0, 1200), from, delivered, deliveredAt: delivered ? mtime(path.join(dir, id + '.done')) || null : null }); } };
  list(IBD, false); list(path.join(IBD, 'taken'), true);
  prompts.sort((a, b) => a.at - b.at);
  const recent = transcript().map(x => Object.assign({}, x, { text: x.text.length > 1500 ? x.text.slice(0, 1500) + '…' : x.text }));
  const dash = prompts.slice(-8).map(p => ({ who: p.from ? 'orch' : 'dashboard', from: p.from, text: p.text, at: p.at, delivered: p.delivered, deliveredAt: p.deliveredAt }));
  // the timeline: what the session shows, plus the prompts sent from here (a delivered prompt is in the session too, as hook text: shown once, from here)
  const timeline = recent.concat(dash).sort((a, b) => a.at - b.at).slice(-10);
  return { state, timeline, queued: prompts.filter(p => !p.delivered).length, recorded: !!txDir() };
}

// ---------- live updates ----------
const clients = new Set(); let lastSent = '', timer = null;
function push(force) {
  if (!clients.size) return;
  updateCockpitSwitch();
  let s; try { s = JSON.stringify(state()); } catch { return; }
  const sig = s.replace(/"now":\d+/, '');
  if (!force && sig === lastSent) return; lastSent = sig;
  for (const r of clients) { try { r.write('data: ' + s + '\n\n'); } catch {} }
}
const soon = () => { if (!timer) timer = setTimeout(() => { timer = null; push(false); }, 150); };
function watchAll() { for (const d of [H, WT, path.join(H, '.hh')]) { try { fs.watch(d, { persistent: false }, soon).on('error', () => {}); } catch {} } }
let lastFetch = 0;
function tick() {   // catch changes a file watcher missed and keep the board fresh while someone is looking
  if (!rd(UIF).includes('"pid":' + process.pid + ',')) process.exit(0);   // its file is gone (hk ui stop) or names another dashboard
  if (!fs.existsSync(H)) process.exit(0);
  if (!clients.size) { if (Date.now() - idleSince > 12 * 3600e3) process.exit(0); return; }
  idleSince = Date.now(); push(false);
  const fe = rd(path.join(WT, 'MODE.md')).match(/\|\s*fetch_every\s*\|\s*(\d+)/), every = Math.max(5, num(fe ? fe[1] : 20, 20)) * 1000;
  const fetched = num(first(path.join(H, '.fetched')), 0) * 1000;   // the agents' hooks fetch too: one fetch per interval for the whole clone
  if (Date.now() - Math.max(fetched, lastFetch) >= every && fs.existsSync(path.join(WT, '.git'))) {
    lastFetch = Date.now(); try { fs.writeFileSync(path.join(H, '.fetched'), String(Math.floor(lastFetch / 1000)) + '\n'); } catch {}
    try { const p = cp.spawn('bash', [HK, '_bgfetch'], { cwd: ROOT, env: Object.assign({}, process.env, { HK_ROOT: ROOT }), stdio: 'ignore', windowsHide: true }); p.on('error', () => {}); } catch {}
  }
}
let idleSince = Date.now();

// ---------- http ----------
const PAGE = path.join(__dirname, 'ui.html');
const send = (res, code, type, body) => { res.writeHead(code, { 'Content-Type': type, 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff', 'Referrer-Policy': 'no-referrer' }); res.end(body); };
const sendData = (res, code, value) => send(res, code, 'application/json',
  JSON.stringify(value).replace(/[<>&]/g, c => '\\u' + c.charCodeAt(0).toString(16).padStart(4, '0')));
const eq = (a, b) => { const x = Buffer.from(String(a || '')), y = Buffer.from(String(b || '')); return x.length === y.length && crypto.timingSafeEqual(x, y); };
async function readPitchFile(res) {
  let file;
  try {
    const root = await fs.promises.realpath(ROOT);
    const dir = path.join(root, '.hackathon');
    if (await fs.promises.realpath(H) !== dir) return sendData(res, 403, { status: 'unavailable' });
    const flags = fs.constants.O_RDONLY | fs.constants.O_NOFOLLOW | fs.constants.O_NONBLOCK;
    file = await fs.promises.open(path.join(dir, 'PITCH.md'), flags);
    const stat = await file.stat();
    if (!stat.isFile() || stat.size > PITCH_LIMIT) return sendData(res, 422, { status: 'unavailable' });
    const bytes = Buffer.alloc(stat.size + 1);
    let used = 0;
    while (used < bytes.length) {
      const { bytesRead } = await file.read(bytes, used, bytes.length - used, used);
      if (!bytesRead) break;
      used += bytesRead;
    }
    if (used !== stat.size) return sendData(res, 503, { status: 'unavailable' });
    return sendData(res, 200, { text: bytes.toString('utf8', 0, used) });
  } catch (err) {
    if (err.code === 'ENOENT') return sendData(res, 404, { status: 'missing' });
    return sendData(res, err.code === 'ELOOP' ? 403 : 503, { status: 'unavailable' });
  } finally {
    if (file) await file.close().catch(() => {});
  }
}
function readySwitch() {
  const pending = updateCockpitSwitch();
  // A broken config command must not hold up the page. MODE.md is already available while hk starts.
  let timer;
  return Promise.race([pending, new Promise(resolve => { timer = setTimeout(resolve, 200); })]).finally(() => clearTimeout(timer));
}
const server = http.createServer(async (req, res) => {
  const host = String(req.headers.host || '').replace(/:\d+$/, '');
  if (!['127.0.0.1', 'localhost', '[::1]'].includes(host)) return send(res, 403, 'text/plain', 'local only');
  const u = new URL(req.url, 'http://127.0.0.1');
  if (u.pathname === '/favicon.ico') { res.writeHead(204); return res.end(); }
  const tok = req.headers['x-hk-token'] || u.searchParams.get('t');
  if (!eq(tok, TOKEN)) return send(res, 401, 'text/plain', 'This page needs the link that `hk ui` opens (it carries a token). Run `hk ui` in your terminal.');
  if (req.method === 'GET' && u.pathname === '/api/ping') return send(res, 200, 'text/plain', 'ok');   // hk ui asks: are you there?
  if (req.method === 'GET' && u.pathname === '/') {
    await readySwitch();
    const page = rd(PAGE);
    return send(res, 200, 'text/html; charset=utf-8', cockpitEnabled() ? page : page.replace(/<!-- cockpit -->[\s\S]*?<!-- \/cockpit -->\n?/g, ''));
  }
  if (req.method === 'GET' && u.pathname === '/api/state') {
    await readySwitch();
    return send(res, 200, 'application/json', JSON.stringify(state()));
  }
  if (req.method === 'GET' && u.pathname === '/api/cockpit/pitch-file') {
    await readySwitch();
    if (!cockpitEnabled() || [...u.searchParams.keys()].some(key => key !== 't'))
      return sendData(res, 404, { status: 'unavailable' });
    await readPitchFile(res);
    return;
  }
  if (req.method === 'GET' && u.pathname.startsWith('/api/cockpit/')) {
    await readySwitch();
    const key = u.pathname.slice('/api/cockpit/'.length);
    if (!cockpitEnabled() || !Object.prototype.hasOwnProperty.call(CHECKS, key) || (key === 'kit' && !kitExists()))
      return send(res, 404, 'text/plain', 'not found');
    return sendData(res, 200, await cockpitCheck(key));
  }
  if (req.method === 'GET' && u.pathname === '/api/events') {
    await readySwitch();
    if (req.destroyed) return;
    res.writeHead(200, { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-store', Connection: 'keep-alive' });
    res.write('retry: 2000\n\ndata: ' + JSON.stringify(state()) + '\n\n'); clients.add(res); idleSince = Date.now();
    res.on('close', () => clients.delete(res)); return;
  }
  if (req.method === 'POST' && u.pathname === '/api/prompt') {   // a prompt for this machine's agent
    if (!/^application\/json/.test(String(req.headers['content-type'] || '')) || !req.headers['x-hk-token']) return send(res, 400, 'text/plain', 'bad request');
    let body = ''; req.on('data', d => { body += d; if (body.length > 1e5) req.destroy(); });
    req.on('end', () => {
      let t; try { t = JSON.parse(body).text; } catch { return send(res, 400, 'text/plain', 'bad json'); }
      if (typeof t !== 'string') return send(res, 400, 'text/plain', 'bad request');
      let r; try { r = sendPrompt(t); } catch (e) { r = { ok: false, out: 'Could not queue it: ' + e.message }; }
      send(res, r.ok ? 200 : 400, 'application/json', JSON.stringify(r)); push(true);
    });
    return;
  }
  if (req.method === 'POST' && u.pathname === '/api/do') {
    if (!/^application\/json/.test(String(req.headers['content-type'] || '')) || !req.headers['x-hk-token']) return send(res, 400, 'text/plain', 'bad request');
    let body = ''; req.on('data', d => { body += d; if (body.length > 1e5) req.destroy(); });
    req.on('end', () => {
      let a; try { a = JSON.parse(body).args; } catch { return send(res, 400, 'text/plain', 'bad json'); }
      if (!allowed(a)) return send(res, 400, 'application/json', JSON.stringify({ code: 1, out: 'The dashboard does not run that command.' }));
      const read = readAllowed(a);
      runHk(a, r => { send(res, 200, 'application/json', JSON.stringify(r)); if (!read) push(true); }, read);
    });
    return;
  }
  send(res, 404, 'text/plain', 'not found');
});
server.on('error', e => {
  if (e.code === 'EADDRINUSE' && !server.retried) { server.retried = true; return server.listen(0, '127.0.0.1'); }   // the usual port is taken (another project's dashboard): any free one
  process.stderr.write('hk ui: ' + e.message + '\n'); process.exit(1);
});
function openPage(u) {   // started from a session (hk ui --auto): open the page in the browser. HK_OPENER replaces the opener (tests)
  let cmd, args, verbatim = false;
  if (process.env.HK_OPENER) { cmd = process.env.HK_OPENER; args = [u]; }
  else if (process.platform === 'darwin') { cmd = 'open'; args = [u]; }
  else if (process.platform === 'win32') { cmd = 'cmd'; args = ['/c', 'start', '""', u]; verbatim = true; }
  else if (process.env.DISPLAY || process.env.WAYLAND_DISPLAY) { cmd = 'xdg-open'; args = [u]; }
  else return;   // no desktop to show it on
  try { const p = cp.spawn(cmd, args, { stdio: 'ignore', detached: true, windowsHide: true, windowsVerbatimArguments: verbatim }); p.on('error', () => {}); p.unref(); } catch {}
}
server.on('listening', () => {
  const port = server.address().port;
  try { fs.writeFileSync(UIF, JSON.stringify({ pid: process.pid, port, token: TOKEN, started: Math.floor(Date.now() / 1000) }) + '\n', { mode: 0o600 }); } catch (e) { process.stderr.write('hk ui: ' + e.message + '\n'); process.exit(1); }
  watchAll(); updateCockpitSwitch();
  const scheduleTick = () => setTimeout(() => { tick(); scheduleTick(); }, cockpitEnabled() ? 5000 : 3000);
  scheduleTick();
  if (argv.includes('--open') && !process.env.HK_NO_OPEN) openPage(`http://127.0.0.1:${port}/?t=${TOKEN}`);
});
if (require.main === module) {
  if (!fs.existsSync(H)) { process.stderr.write('hk ui: no .hackathon folder in ' + ROOT + '\n'); process.exit(1); }
  server.listen(num(opt('--port'), 4747), '127.0.0.1');
  for (const s of ['SIGINT', 'SIGTERM']) process.on(s, () => { try { if (rd(UIF).includes('"pid":' + process.pid + ',')) fs.unlinkSync(UIF); } catch {} process.exit(0); });
}
module.exports = { state, allowed, table, stamped, deadlineMs };
