#!/usr/bin/env node
// bench.js - what the harness costs: time and injected text per session, per turn and per command (hk bench [--runs N] [--tools N] [--json]).
// It builds a throwaway project in a temp folder (a local bare remote, two teammates, a dozen tasks), then times the real hooks and
// commands there: medians over N runs (default 5), the characters each hook prints into the agent's context (tokens ~ chars / 4), and
// how many git network operations (fetch, push, pull, ls-remote, clone) each one starts, counted in a separate pass through a git shim.
// Nothing of yours is touched; no network (the remote is a local folder). --plugin <dir> benches another copy of the plugin (a baseline).
'use strict';
const fs = require('fs'), os = require('os'), path = require('path'), cp = require('child_process');
const argv = process.argv.slice(2), opt = (k, d) => { const i = argv.indexOf(k); return i >= 0 && argv[i + 1] ? argv[i + 1] : d; };
if (argv.includes('--help') || argv.some(a => a.startsWith('-') && !['--runs', '--tools', '--json', '--plugin', '--keep'].includes(a))) {
  console.log('usage: hk bench [--runs N] [--tools N] [--json] [--keep]   (N runs per measurement, default 5; --tools: tool calls in a typical turn, default 12)'); process.exit(1); }
const RUNS = Math.max(1, Math.min(50, parseInt(opt('--runs', '5'), 10) || 5)), TOOLS = Math.max(1, Math.min(200, parseInt(opt('--tools', '12'), 10) || 12));
const PLUGIN = path.resolve(opt('--plugin', path.join(__dirname, '..'))), HK = path.join(PLUGIN, 'bin', 'hk'), HHW = path.join(PLUGIN, 'bin', 'hhw');
const R = fs.mkdtempSync(path.join(os.tmpdir(), 'hk-bench.')), A = path.join(R, 'ann'), B = path.join(R, 'ben');
const env = Object.assign({}, process.env, { GIT_CONFIG_GLOBAL: path.join(R, 'gitconfig'), GIT_CONFIG_NOSYSTEM: '1', XDG_CONFIG_HOME: path.join(R, 'xdg'), GIT_TERMINAL_PROMPT: '0',
  HK_PLUGIN_ROOT: PLUGIN, HK_NO_OPEN: '1', HK_NO_CLAUDE_CLI: '1', HK_UI_AUTO: 'off', GIT_AUTHOR_NAME: 'bench', GIT_AUTHOR_EMAIL: 'bench@example.invalid', GIT_COMMITTER_NAME: 'bench', GIT_COMMITTER_EMAIL: 'bench@example.invalid' });
for (const k of ['CLAUDECODE', 'CLAUDE_PROJECT_DIR', 'HK_ROOT', 'HK_ME', 'HK_GUARD', 'HK_STOP_CHECK', 'HK_HOOK_FORMAT', 'GEMINI_API_KEY', 'GOOGLE_API_KEY', 'GOOGLE_GENERATIVE_AI_API_KEY', 'OPENAI_API_KEY', 'ANTHROPIC_API_KEY']) delete env[k];
const sh = (cmd, cwd) => cp.execSync(cmd, { cwd: cwd || R, env, stdio: ['ignore', 'pipe', 'pipe'], encoding: 'utf8', shell: '/bin/bash' });
const done = () => { if (!argv.includes('--keep')) try { fs.rmSync(R, { recursive: true, force: true }); } catch {} else console.error('kept: ' + R); };
process.on('exit', done);
try {
  sh('git config --global init.defaultBranch main && git config --global user.name bench && git config --global user.email bench@example.invalid');
  sh(`git init -q seed && cd seed && printf '# Bench\\n' > README.md && HK_ROOT="$PWD" bash "${HK}" install-project >/dev/null 2>&1 && git add -A && git commit -qm init && cd .. && git init -q --bare remote.git && git -C seed push -q "$PWD/remote.git" main && git clone -q remote.git ann && git clone -q remote.git ben`);
  sh(`bash "${HK}" init ann >/dev/null`, A); sh(`bash "${HK}" init ben >/dev/null`, B);
  let add = ''; for (let i = 1; i <= 12 + 2 * RUNS + 4; i++) add += `bash "${HK}" add b${i} "files: area${i}/; do: part ${i}; done: it works" >/dev/null; `;
  sh(add, A);
  sh(`for i in 1 2 3 4 5 6; do bash "${HK}" log "BLOCKED waiting for the schema $i" >/dev/null; done; bash "${HK}" claim b1 >/dev/null; bash "${HK}" remember "the dev server is on port 3000" >/dev/null 2>&1; bash "${HK}" sync >/dev/null`, B);
  sh(`d=$(date -v+6H +%Y-%m-%dT%H:%M 2>/dev/null || date -d '+6 hours' +%Y-%m-%dT%H:%M); echo "$d" > .hackathon/deadline; printf '## Plan\\n- One-line pitch: For students who miss the cheap trains, Railmate books the trip in one message.\\n- User: students\\n- Pain: missing the cheap trains\\n- Action: book the trip in one message\\n- Owners: api/ -> @ann, web/ -> @ben\\n- UI owner: @ben\\n' > .hackathon/PLAN.md; bash "${HK}" sync >/dev/null; bash "${HK}" peek >/dev/null`, A);
} catch (e) { console.log('hk bench: could not build its test project: ' + String(e.stderr || e.message).split('\n')[0]); process.exit(1); }

const henv = Object.assign({}, env, { CLAUDE_PROJECT_DIR: A });   // hooks get the project from the host
function once(file, args, input, extraEnv) {
  const t = process.hrtime.bigint(), r = cp.spawnSync('bash', [file, ...args], { cwd: A, env: Object.assign({}, henv, extraEnv || {}), input: input || '', encoding: 'utf8' });
  return { ms: Number(process.hrtime.bigint() - t) / 1e6, chars: (r.stdout || '').length, code: r.status };
}
const median = xs => { const s = xs.slice().sort((a, b) => a - b); return s[Math.floor(s.length / 2)]; };
// the git shim: counts network operations, then runs the real git
const SHIM = path.join(R, 'shim'), NETLOG = path.join(R, 'net.log'), realGit = sh('command -v git').trim();
fs.mkdirSync(SHIM); fs.writeFileSync(path.join(SHIM, 'git'), `#!/bin/sh\nfor a in "$@"; do case $a in fetch|push|pull|ls-remote|clone) echo "$a" >> "${NETLOG}"; break;; esac; done\nexec "${realGit}" "$@"\n`, { mode: 0o755 });
function net(file, args, input) { try { fs.unlinkSync(NETLOG); } catch {}
  cp.spawnSync('bash', [file, ...args], { cwd: A, env: Object.assign({}, henv, { PATH: SHIM + path.delimiter + henv.PATH }), input: input || '', encoding: 'utf8' });
  cp.spawnSync('sleep', ['0.4']);   // background fetches and pushes (nohup) land a moment later
  try { return fs.readFileSync(NETLOG, 'utf8').split('\n').filter(Boolean).length; } catch { return 0; } }
function measure(name, when, per, file, args, input, prep) {
  const ms = [], ch = [];
  for (let i = 0; i < RUNS; i++) { if (prep) prep(i); const r = once(file, typeof args === 'function' ? args(i) : args, input); ms.push(r.ms); ch.push(r.chars); }
  if (prep) prep(RUNS);
  return { name, when, per, ms: Math.round(median(ms)), chars: Math.round(median(ch)), tokens: Math.round(median(ch) / 4), net: net(file, typeof args === 'function' ? args(RUNS) : args, input) };
}
const J = o => JSON.stringify(Object.assign({ session_id: 'bench', cwd: A }, o));
const bashTool = J({ hook_event_name: 'PostToolUse', tool_name: 'Bash', tool_input: { command: 'npm test' }, tool_response: { stdout: 'ok' } });
const editTool = J({ hook_event_name: 'PreToolUse', tool_name: 'Edit', tool_input: { file_path: path.join(A, 'api', 'plan.js'), old_string: 'a', new_string: 'b' } });
const hooks = [
  measure('session-start', 'session start', 'session', HK, ['session-start', '--no-rules'], J({ hook_event_name: 'SessionStart', source: 'startup' })),
  measure('rules core', 'session start', 'session', HK, ['rules', 'core'], ''),
  measure('rules team', 'session start', 'session', HK, ['rules', 'team'], ''),
  measure('rules memory', 'session start', 'session', HK, ['rules', 'memory'], ''),
  measure('hh start', 'session start', 'session', HHW, ['start'], J({ hook_event_name: 'SessionStart', source: 'startup' })),
  measure('prompt', 'every prompt', 'prompt', HK, ['prompt'], J({ hook_event_name: 'UserPromptSubmit', prompt: 'carry on' })),
  measure('hh prompt', 'every prompt', 'prompt', HHW, ['prompt'], J({ hook_event_name: 'UserPromptSubmit', prompt: 'carry on' })),
  measure('pretool (Bash)', 'every shell call', 'shell', HK, ['pretool'], bashTool),
  measure('pretool (Edit)', 'every file edit', 'edit', HK, ['pretool'], editTool),
  measure('hh guard', 'every tool call', 'tool', HHW, ['guard'], bashTool),
  measure('posttool', 'every tool call', 'tool', HK, ['posttool'], bashTool),
  measure('hh post', 'every tool call', 'tool', HHW, ['post'], bashTool),
  measure('autostop', 'end of a turn', 'stop', HK, ['autostop'], J({ hook_event_name: 'Stop', stop_hook_active: false })),
  measure('hh stop', 'end of a turn', 'stop', HHW, ['stop'], J({ hook_event_name: 'Stop', stop_hook_active: false })),
  measure('_cost (async)', 'end of a turn', 'async', HK, ['_cost'], J({ hook_event_name: 'Stop' })),
];
let k = 1;
const cmds = [
  measure('status', '', '', HK, ['status'], ''), measure('clock', '', '', HK, ['clock'], ''), measure('board', '', '', HK, ['board'], ''), measure('next', '', '', HK, ['next'], ''),
  measure('sync', '', '', HK, ['sync'], ''), measure('log', '', '', HK, i => ['log', 'BLOCKED bench line ' + i], ''),
  measure('claim', '', '', HK, i => ['claim', 'b' + (2 + i)], ''), measure('done', '', '', HK, i => ['done', 'b' + (2 + i), 'x.js:1', '--no-gate'], ''),
];
const sum = (per, f) => hooks.filter(h => h.per === per).reduce((a, h) => a + h[f], 0);
// a turn's tool calls: about a third are file edits, a quarter are reads and searches (no pretool hook), the rest shell commands
const edits = Math.round(TOOLS / 3), reads = Math.round(TOOLS / 4), shells = TOOLS - edits - reads, H1 = n => hooks.find(h => h.name === n);
const turn = { tools: TOOLS, edits, reads, shells, ms: sum('prompt', 'ms') + TOOLS * sum('tool', 'ms') + shells * H1('pretool (Bash)').ms + edits * H1('pretool (Edit)').ms + sum('stop', 'ms'),
  chars: sum('prompt', 'chars') + TOOLS * sum('tool', 'chars') + sum('stop', 'chars'), net: sum('prompt', 'net') + TOOLS * sum('tool', 'net') + sum('stop', 'net') };
const session = { ms: sum('session', 'ms'), chars: sum('session', 'chars'), tokens: Math.round(sum('session', 'chars') / 4), net: sum('session', 'net') };
const out = { runs: RUNS, plugin: PLUGIN, session, turn, hooks, commands: cmds.map(c => ({ name: c.name, ms: c.ms, net: c.net })) };
if (argv.includes('--json')) { console.log(JSON.stringify(out)); process.exit(0); }
const pad = (s, n) => String(s).padEnd(n), lp = (s, n) => String(s).padStart(n);
console.log(`BENCH: medians of ${RUNS} runs in a throwaway project (a local remote, 2 teammates, ${12 + 2 * RUNS + 4} tasks). Tokens are chars / 4; net counts git fetch, push, pull and ls-remote.`);
console.log(pad('hook', 16) + pad('fires', 18) + lp('ms', 6) + lp('chars', 8) + lp('~tokens', 9) + lp('net', 5));
for (const h of hooks) console.log(pad(h.name, 16) + pad(h.when, 18) + lp(h.ms, 6) + lp(h.chars, 8) + lp(h.tokens, 9) + lp(h.net, 5));
console.log(`SESSION START: ${session.ms} ms of hooks, ${session.chars} chars (~${session.tokens} tokens) injected, ${session.net} network operation(s).`);
console.log(`A TYPICAL TURN (1 prompt, ${TOOLS} tool calls: ${shells} shell, ${edits} edits, ${reads} reads; 1 stop): ${turn.ms} ms of hooks, ${turn.chars} chars (~${Math.round(turn.chars / 4)} tokens) injected, ${turn.net} network operation(s).`);
console.log(pad('command', 16) + lp('ms', 6) + lp('net', 5));
for (const c of cmds) console.log(pad('hk ' + c.name, 16) + lp(c.ms, 6) + lp(c.net, 5));
