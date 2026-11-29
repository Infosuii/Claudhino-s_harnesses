// Where a project's usage went, and what would cut it: read from Claude Code's session logs, so it costs no tokens.
// usage: node usage-why.js <project transcript dir> [context_cap]      (hk cost --why)
// Totals only: no prompt, reply or file content is printed. Weights are the harness's: input 1, cache write 1.25, cache read 0.1, output 5.
const fs = require('fs'), path = require('path');
const [dir, capArg = 'off'] = process.argv.slice(2);
const files = [];
(function walk(d) { let es; try { es = fs.readdirSync(d, { withFileTypes: true }); } catch { return; }
  for (const e of es) { const p = path.join(d, e.name); if (e.isDirectory()) walk(p); else if (e.name.endsWith('.jsonl')) files.push(p); } })(dir);
const k = n => n >= 1e6 ? (n / 1e6).toFixed(1) + 'M' : n >= 1e3 ? Math.round(n / 1e3) + 'k' : String(Math.round(n));
const pct = (a, b) => b ? Math.round(a / b * 100) : 0;
const calls = new Map();   // message id -> { main, model, in, cw, cr, out, tools:Set }; a message is logged once per streamed block, the last record's usage counts
const order = [], results = {}, toolName = {}, bashHead = {};
let compactions = 0, images = 0, docs = 0, first = '', last = '', sessions = 0;
const head = c => { c = String(c || '').trim().replace(/^(cd [^&;]+(&&|;)\s*)+/, '').replace(/^([A-Za-z_][A-Za-z0-9_]*=\S+\s+)+/, ''); const w = c.split(/\s+/);
  if (/(^|\/)hk$/.test(w[0])) return 'hk ' + (w[1] || ''); return /^(npm|npx|pnpm|yarn|bun|git|node|python3?|docker|cargo|go|make)$/.test(w[0]) ? w[0] + ' ' + (w[1] || '').replace(/[^A-Za-z0-9:_-].*/, '').slice(0, 16) : w[0].replace(/.*\//, '').slice(0, 16); };
for (const f of files) { const sub = /[\\/]subagents[\\/]/.test(f); if (!sub) sessions++;
  let text; try { text = fs.readFileSync(f, 'utf8'); } catch { continue; }
  for (const l of text.split('\n')) { if (!l || !(l.includes('"assistant"') || l.includes('"user"') || l.includes('compact'))) continue;
    let j; try { j = JSON.parse(l); } catch { continue; }
    if (j.timestamp) { if (!first || j.timestamp < first) first = j.timestamp; if (j.timestamp > last) last = j.timestamp; }
    if (j.type === 'system' && /compact/.test(j.subtype || '')) { compactions++; continue; }
    const m = j.message; if (!m) continue; const main = !sub && !j.isSidechain;
    if (j.type === 'assistant' && m.usage && m.model !== '<synthetic>') { const id = m.id || j.uuid; let c = calls.get(id);
      if (!c) { c = { main, tools: new Set() }; calls.set(id, c); order.push(c); }
      const u = m.usage; c.model = String(m.model || '?'); c.in = u.input_tokens || 0; c.cw = u.cache_creation_input_tokens || 0; c.cr = u.cache_read_input_tokens || 0; c.out = u.output_tokens || 0;
      for (const b of Array.isArray(m.content) ? m.content : []) if (b.type === 'tool_use') { c.tools.add(b.id); toolName[b.id] = b.name; if (b.name === 'Bash') bashHead[b.id] = head((b.input || {}).command); }
    } else if (j.type === 'user' && Array.isArray(m.content)) for (const b of m.content) { if (b.type !== 'tool_result') continue;
      let n = 0; if (typeof b.content === 'string') n = b.content.length; else for (const c of Array.isArray(b.content) ? b.content : []) { if (c.type === 'text') n += (c.text || '').length; else if (c.type === 'image') { if (main) images++; } else if (c.type === 'document') { if (main) docs++; } }
      const name = toolName[b.tool_use_id] === 'Bash' ? 'Bash ' + (bashHead[b.tool_use_id] || '') : (toolName[b.tool_use_id] || '?').replace(/^mcp__[0-9a-f-]{36}__/, 'mcp ').replace(/^mcp__/, 'mcp ');
      const r = results[name] = results[name] || { n: 0, c: 0 }; r.n++; r.c += n; } } }
const all = order.filter(c => c.in + c.cw + c.cr + c.out > 0);
if (all.length < 5) { console.log('Too little recorded for this project yet to say where usage goes (fewer than 5 model calls).'); process.exit(0); }
const W = c => c.in + 1.25 * c.cw + 0.1 * c.cr + 5 * c.out, sum = (a, f) => a.reduce((x, c) => x + f(c), 0);
const total = sum(all, W), main = all.filter(c => c.main), ctx = main.map(c => c.in + c.cw + c.cr).sort((a, b) => a - b);
const crAll = sum(all, c => c.cr), hours = first && last ? (Date.parse(last) - Date.parse(first)) / 36e5 : 0;
const withTools = main.filter(c => c.tools.size), single = withTools.filter(c => c.tools.size === 1).length;
let inRuns = 0, run = 0; for (const c of main) { if (c.tools.size === 1) run++; else { if (run >= 3) inRuns += run; run = 0; } } if (run >= 3) inRuns += run;
const models = {}; for (const c of main) { const m = c.model.replace(/^claude-/, '').replace(/-[0-9].*$/, ''); models[m] = (models[m] || 0) + 1; }
const top = Object.entries(models).sort((a, b) => b[1] - a[1]);
const big = Object.entries(results).filter(([n, v]) => n.startsWith('Bash ') && v.c / v.n >= 4000 && v.n >= 2).sort((a, b) => b[1].c - a[1].c).slice(0, 4);
// What a cap would have changed: replay the main session's turns with a compaction whenever the context reaches the window
// (Claude Code keeps about 20k tokens in reserve). Each compaction is charged: one more read of everything, a summary written
// (5k tokens of output) and the smaller context cached again. Growth per turn is taken from the real session.
function replay(capTok) {
  const seq = all.filter(c => c.main); if (!seq.length) return null;
  const size = c => c.in + c.cw + c.cr, base = Math.min(size(seq[0]), 40000) + 8000, win = capTok - 20000;
  let cur = size(seq[0]), prev = cur, read = 0, extra = 0, n = 0;
  for (let i = 0; i < seq.length; i++) { const s = size(seq[i]); if (i) cur += Math.max(0, s - prev); prev = s;
    if (cur > win) { n++; extra += 0.1 * cur + 5 * 5000 + 1.25 * base; cur = base; }
    read += 0.1 * Math.min(cur, seq[i].cr || cur); }
  const real = sum(seq, c => 0.1 * c.cr); return { saved: real - read - extra, n };
}
const out = [];
out.push('WHERE THE USAGE WENT (this project, read from Claude Code\'s session logs: this report cost no tokens)');
out.push(`  ${sessions} session${sessions === 1 ? '' : 's'}, ${all.length} model calls${hours >= 0.1 ? ' over ' + hours.toFixed(1) + ' h' : ''}; ${k(total)} price-weighted tokens (input 1, cache write 1.25, cache read 0.1, output 5)`);
out.push(`  ${pct(0.1 * crAll, total)}% re-reading the conversation on every turn, ${pct(1.25 * sum(all, c => c.cw), total)}% adding to it, ${pct(5 * sum(all, c => c.out), total)}% output, ${pct(sum(all, c => c.in), total)}% uncached input`);
if (ctx.length) out.push(`  context per turn in the main session: median ${k(ctx[ctx.length >> 1])} tokens, largest ${k(ctx[ctx.length - 1])}; above 200k on ${pct(ctx.filter(x => x > 200000).length, ctx.length)}% of turns; compacted ${compactions} time${compactions === 1 ? '' : 's'}`);
if (top.length) out.push(`  main session model: ${top.slice(0, 3).map(([m, n]) => `${m} ${pct(n, main.length)}%`).join(', ')}; subagents did ${pct(all.length - main.length, all.length)}% of the calls`);
if (withTools.length) out.push(`  ${pct(single, withTools.length)}% of tool-using turns made one tool call; ${pct(inRuns, main.length)}% of turns sat in runs of three or more such turns`);
if (images + docs) out.push(`  ${images} image${images === 1 ? '' : 's'} and ${docs} document${docs === 1 ? '' : 's'} were read into the main session and stayed in its context`);
const tips = [], cap = /^[0-9]+$/.test(capArg) ? Number(capArg) : 0;
const over = ctx.filter(x => x > 200000).length;
if (ctx.length && over / ctx.length >= 0.1) { const at = cap || 200000, r = replay(at), r2 = replay(150000), save = r ? pct(r.saved, total) : 0;
  if (save >= 5) tips.push(cap ? `Context: these sessions grew past ${k(at)} tokens before context_cap was set. Compacting there (${r.n} time${r.n === 1 ? '' : 's'}) would have cut usage by about ${save}%. Sessions started since compact by themselves.`
    : `Hold the context. Replayed with a compaction at 200k tokens (${r.n} of them, each one charged), these sessions use about ${save}% less${r2 && cap !== 150000 ? `; at 150k, ${pct(r2.saved, total)}%` : ''}. hk config set context_cap=200k makes Claude Code compact there by itself; the harness brings the rules, the board and a handoff note back. What a compaction forgets is not in this number.`); }
if (top.length && /opus/i.test(top[0][0]) && top[0][1] / main.length > 0.5) tips.push(`Model: the main session ran on Opus for ${pct(top[0][1], main.length)}% of its turns. It mostly runs commands and re-reads its context; the harness already does the hard thinking on Opus in the planner, deep and judge agents. Start sessions on Sonnet unless usage is no limit (then: hk config profile max).`);
if (main.length >= 40 && inRuns / main.length >= 0.3) tips.push(`Batching: ${pct(inRuns, main.length)}% of turns came one tool call at a time, and each turn re-reads the whole context. Independent reads, searches and checks belong in one turn (the rules say so from 5.0; say it yourself when you see it).`);
if (images + docs >= 10) tips.push(`Heavy reads: ${images + docs} screenshots and documents went through the main session. Hand them to the scout agent or a subagent and keep the findings.`);
if (big.length) tips.push(`Long command output read back whole: ${big.map(([n, v]) => `${n.slice(5)} (${v.n} times, ${k(v.c / v.n)} characters each)`).join(', ')}. Pipe it through tail or grep.`);
if (sum(all, c => c.main ? 0 : W(c)) / total < 0.05 && main.length >= 150) tips.push('Delegation: almost nothing ran in subagents. A build handed to the builder agent runs in a small fresh context and returns a few lines.');
out.push(tips.length ? 'WHAT WOULD CUT IT, biggest first' : 'Nothing stands out: the context stayed small and the work was batched.');
tips.forEach((t, i) => out.push(`  ${i + 1}. ${t}`));
console.log(out.join('\n'));
