#!/usr/bin/env node
// build-hosts.js - one engine, three hosts. hackathon-team-v5 (the Claude Code plugin) is the source; this copies the
// engine into the Devin plugin (devin.v1) and builds the Codex / ChatGPT plugin (codex.v1) from it.
//
//   node scripts/build-hosts.js           write the derived files
//   node scripts/build-hosts.js --check   change nothing; exit 1 and list what is out of date (CI runs this)
//
// Derived (never edit by hand):
//   devin.v1:  bin/{hk,hh.js,hhw,ui.js,ui.html,mcp.js,preflight.js}, templates/, agents/, playbook/, rules/ (with Devin's front matter)
//   codex.v1:  the same folders, plus skills/ generated from the Claude plugin's commands/
// Hand-written (left alone): each plugin's manifest, hooks file, README/GUIDE, tests, devin.v1's skills and bin/hkd.
'use strict';
const fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '..'), SRC = path.join(ROOT, 'hackathon-team-v5');
const CHECK = process.argv.includes('--check'); const stale = [];

function walk(dir, base = dir, out = []) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) { const p = path.join(dir, e.name); if (e.isDirectory()) walk(p, base, out); else out.push(path.relative(base, p).split(path.sep).join('/')); }
  return out.sort();
}
function put(file, data, mode) {   // write only what changed; in --check mode, just note it
  let cur = null; try { cur = fs.readFileSync(file); } catch {}
  const buf = Buffer.isBuffer(data) ? data : Buffer.from(data);
  if (cur && cur.equals(buf)) return;
  if (CHECK) { stale.push(path.relative(ROOT, file)); return; }
  fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, buf); if (mode) fs.chmodSync(file, mode);
}
function mirror(from, to, map) {   // make `to` hold exactly the files of `from` (map: change a file's text on the way)
  const want = new Set();
  for (const f of walk(from)) { want.add(f); const src = path.join(from, f); let data = fs.readFileSync(src); if (map) { const m = map(f, data); if (m !== undefined) data = Buffer.from(m); }
    put(path.join(to, f), data, fs.statSync(src).mode & 0o777); }
  if (fs.existsSync(to)) for (const f of walk(to)) if (!want.has(f)) { if (CHECK) stale.push(path.relative(ROOT, path.join(to, f)) + ' (should not exist)'); else fs.unlinkSync(path.join(to, f)); }
}
const ENGINE = ['hk', 'hh.js', 'hhw', 'ui.js', 'ui.html', 'mcp.js', 'preflight.js'];
function engine(host) {
  for (const f of ENGINE) { const s = path.join(SRC, 'bin', f); put(path.join(ROOT, host, 'bin', f), fs.readFileSync(s), fs.statSync(s).mode & 0o777); }
  for (const d of ['templates', 'agents', 'playbook']) mirror(path.join(SRC, d), path.join(ROOT, host, d));
}

// ---- devin.v1: the engine as it is; the rules with the front matter Devin's rule files carry
engine('devin.v1');
mirror(path.join(SRC, 'rules'), path.join(ROOT, 'devin.v1', 'rules'), (f, d) => '---\ntrigger: manual\n---\n' + d.toString('utf8').replace(/\n+$/, ''));

// ---- codex.v1: the engine, the rules, the bundled design skills, and one skill per Claude Code command
engine('codex.v1');
mirror(path.join(SRC, 'rules'), path.join(ROOT, 'codex.v1', 'rules'));
const NOTE = name => `*Codex: this is the harness's \`/hackathon:${name}\` command as a skill; wherever the harness writes \`/hackathon:<name>\`, use the skill of that name. \`$ARGUMENTS\` below is whatever the user wrote with the request. \`hk\` is \`bash .hackathon/bin/hk\` when it isn't on your PATH (before the first setup that file doesn't exist yet: the engine is \`bin/hk\` in this plugin, two folders above this skill's folder). When a helper agent is named (planner, judge, designer, deep, builder, critic, build-fixer, reviewer, scout), start a subagent with the output of \`hk role <name>\` as its instructions plus the brief; if you can't start one, do that work here, following that brief. Claude model names stand for yours: Opus is your strongest model or highest reasoning effort, Sonnet your default, Haiku your fastest.*`;
const skills = path.join(ROOT, 'codex.v1', 'skills'), made = new Set(['frontend-design', 'unslop']);
for (const d of ['frontend-design', 'unslop']) mirror(path.join(SRC, 'skills', d), path.join(skills, d));
for (const f of fs.readdirSync(path.join(SRC, 'commands')).filter(f => f.endsWith('.md')).sort()) {
  const name = f.slice(0, -3), src = fs.readFileSync(path.join(SRC, 'commands', f), 'utf8').replace(/\r\n/g, '\n');
  const m = src.match(/^---\n([\s\S]*?)\n---\n([\s\S]*)$/); if (!m) throw new Error('no front matter: commands/' + f);
  const field = k => { const x = m[1].match(new RegExp('^' + k + ':[ \\t]*(.*)$', 'm')); return x ? x[1].trim().replace(/^"(.*)"$/, '$1') : ''; };
  const hint = field('argument-hint');
  put(path.join(skills, name, 'SKILL.md'), `---\nname: ${name}\ndescription: ${JSON.stringify(field('description') + (hint ? ' Input: ' + hint : ''))}\n---\n${NOTE(name)}\n\n${m[2].replace(/^\n+/, '')}`);
  made.add(name);
}
if (fs.existsSync(skills)) for (const d of fs.readdirSync(skills)) if (!made.has(d)) { if (CHECK) stale.push('codex.v1/skills/' + d + ' (should not exist)'); else fs.rmSync(path.join(skills, d), { recursive: true, force: true }); }

if (CHECK && stale.length) { console.log('out of date (run: node scripts/build-hosts.js):\n  ' + stale.join('\n  ')); process.exit(1); }
console.log(CHECK ? 'devin.v1 and codex.v1 match hackathon-team-v5' : 'devin.v1 and codex.v1 built from hackathon-team-v5');
