#!/usr/bin/env bash
# Local dashboard integration test. The hk fixture makes command failures and timeouts deterministic.
set -eu
HARN=$(cd "$(dirname "$0")/../.." && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/hk-cockpit.XXXXXX")
trap 'rm -rf "$T"' EXIT
git init -q "$T/project"
mkdir -p "$T/project/.hackathon/state" "$T/fixture/bin/ext" "$T/xdg/hackathon-harness"
export XDG_CONFIG_HOME="$T/xdg"
printf '%s\n' dashboard-test-human > "$XDG_CONFIG_HOME/hackathon-harness/human-token"
printf '%s\n' bhavin > "$T/project/.hackathon/.me"
printf '%s\n' '2026-12-01T09:00Z' > "$T/project/.hackathon/start"
printf '%s\n' '2026-12-01T17:00Z' > "$T/project/.hackathon/deadline"
printf '%s\n' '- Demo slot (minutes of demo + minutes of Q&A): 2.5 + 1' > "$T/project/.hackathon/PLAN.md"
printf '%s\n' '## Q&A' '1. How does it work?' > "$T/project/.hackathon/PITCH.md"
touch "$T/project/.hackathon/state/TASKMETA.md"
cat > "$T/project/.hackathon/state/BOARD.md" <<'EOF'
| id | owner | status | deps | ref |
| --- | --- | --- | --- | --- |
| demo-keys | @bhavin | blocked | - | - |
EOF
cat > "$T/project/.hackathon/state/LOG.md" <<'EOF'
# 2026-12-01
10:03 @bhavin JUDGE-ME 3.5/5: The flow works; top gap: show a real result
10:04 @om POLISH 63/100 to 86/100 in 2 rounds: spacing
10:05 @sanjiv ORIGINALITY DISTINCT Test idea: <script>alert(1)</script>
10:06 @bhavin JUDGE-ME 4.2/5: The result is clear; top gap: proof of scale
10:07 @bhavin DEMO GREEN First pass
10:08 @bhavin DEMO-VIDEO audit/my demo.mp4 120s voice=yes captions=yes check=PASS
10:09 @bhavin BLOCKED demo-keys: needs a usable key
EOF
cat > "$T/fixture/bin/hk" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  'config get cockpit') cat "$HK_ROOT/.hackathon/cockpit-setting" 2>/dev/null || true ;;
  'config set guard=off') touch "$HK_ROOT/unexpected-write" ;;
  'next') echo 'NEXT: hk claim t1 (<script>alert(2)</script>)' ;;
  'clock') echo 'HACKATHON: 2h0m left.' ;;
  'pitch-check') echo 'PITCH OK: fixture' ;;
  'team-check')
    [ -z "${HK_HUMAN_TOKEN:-}" ] || exit 1
    printf '%s\n' 'OK   git: installed' 'FIX  gh: signed out: gh auth login'
    printf '.\n' >> "$HK_ROOT/team-checks"
    ;;
  'sponsor-check')
    [ ! -f "$HK_ROOT/slow-sponsor" ] || sleep 30
    printf '%s\n' 'FAIL: deliberately broken sponsor check' >&2
    exit 1
    ;;
  'kit check') echo 'OK stripe: ready' ;;
  'demo rehearsed')
    [ "${HK_HUMAN_TOKEN:-}" = dashboard-test-human ] || exit 1
    echo '10:10 @bhavin DEMO REHEARSED' >> "$HK_ROOT/.hackathon/state/LOG.md"
    ;;
  *) exit 1 ;;
esac
EOF
printf '#!/bin/bash\n' > "$T/fixture/bin/ext/kit"
chmod +x "$T/fixture/bin/ext/kit"
node - "$T" "$HARN" <<'NODE'
'use strict';
const fs = require('fs'), http = require('http'), path = require('path'), vm = require('vm'), { spawn } = require('child_process');
const [tmp, plugin] = process.argv.slice(2);
const root = path.join(tmp, 'project'), h = path.join(root, '.hackathon'), info = path.join(h, '.ui');
const ui = path.join(plugin, 'bin', 'ui.js'), hk = path.join(tmp, 'fixture', 'bin', 'hk');
const wait = ms => new Promise(resolve => setTimeout(resolve, ms));
let failures = 0, server, base, token;
function check(ok, name) {
  console.log((ok ? 'ok: ' : 'FAIL: ') + name);
  if (!ok) failures++;
}
async function start(off = '') {
  server = spawn(process.execPath, [ui, '--root', root, '--hk', hk, '--port', '0'], {
    env: { ...process.env, HK_OFF_cockpit: off }, stdio: ['ignore', 'ignore', 'inherit'],
  });
  for (let i = 0; i < 100; i++) {
    try {
      const current = JSON.parse(fs.readFileSync(info, 'utf8'));
      if (current.pid === server.pid) {
        token = current.token;
        base = 'http://127.0.0.1:' + current.port;
        return;
      }
    } catch {}
    if (server.exitCode !== null) break;
    await wait(30);
  }
  throw new Error('dashboard did not become ready');
}
async function stop() {
  if (!server || server.exitCode !== null || server.signalCode !== null) return;
  const closed = new Promise(resolve => server.once('close', resolve));
  server.kill();
  await closed;
}
const headers = () => ({ 'X-HK-Token': token });
const get = p => fetch(base + p, { headers: headers(), signal: AbortSignal.timeout(11000) });
const result = async key => (await get('/api/cockpit/' + key)).json();
const foreignHost = () => new Promise((resolve, reject) => {
  http.get(base, { headers: { ...headers(), Host: 'foreign.example' }, signal: AbortSignal.timeout(5000) }, res => {
    res.resume();
    resolve(res.statusCode);
  }).on('error', reject);
});
const post = (args, human) => fetch(base + '/api/do' + (human ? '' : '?t=' + token), {
  method: 'POST', headers: { 'Content-Type': 'application/json', ...(human ? headers() : {}) },
  body: JSON.stringify({ args }), signal: AbortSignal.timeout(11000),
});
// Run the real score and next-action renderers using text-only DOM operations. A renderer trying to
// set innerHTML fails this test, and createElement records any unexpected script elements.
function renderFixtures(page, state, next) {
  class Element {
    constructor(tag) { this.tag = tag; this.children = []; }
    set innerHTML(value) { throw new Error('unsafe innerHTML'); }
    setAttribute(key, value) { this[key] = value; }
    append(...children) { this.children.push(...children); }
    replaceChildren(...children) { this.children = children; }
  }
  const nodes = new Map(), tags = [];
  const $ = id => { if (!nodes.has(id)) nodes.set(id, new Element('fixture')); return nodes.get(id); };
  const document = { createElement(tag) { tags.push(tag); return new Element(tag); } };
  const helper = page.slice(page.indexOf('const el = '), page.indexOf('let S = '));
  const renderers = page.slice(page.indexOf('// Cockpit panels share'), page.indexOf('let slotSeconds = '));
  vm.runInNewContext(helper + renderers + '\nchecks.set("next", next); renderNext(state); renderScores(state.cockpit.scores);',
    { $, document, next, state, S: state, wall: false });
  return { nodes, tags };
}
async function offMode(label) {
  const page = await (await get('/')).text(), state = await (await get('/api/state')).json();
  check(page.includes('id="settings"') && page.includes('id="orchBar"') &&
    !page.includes('id="cockpitNext"') && !page.includes('id="wallToggle"') && !state.cockpit &&
    (await get('/api/cockpit/next')).status === 404, label);
}
async function main() {
  await start();
  const page = await (await get('/')).text();
  check(['Next action', 'Time left', 'Health', 'Scores', 'Demo and pitch', 'Team', 'Projector mode', 'Settings']
    .every(label => page.includes('>' + label)), 'page contains the cockpit panels and existing Settings');
  check((await fetch(base + '/api/cockpit/team')).status === 401 &&
    (await fetch(base + '/')).status === 401, 'cockpit data and page still require the token');
  check(await foreignHost() === 403, 'foreign Host is refused');
  const clock = await (await post(['clock'], true)).json();
  check(clock.code === 0 && clock.out.includes('2h0m'), 'new read-only command is allowed');
  check((await post(['clock', '--quiet-unless-late'], true)).status === 400 &&
    (await post(['kit', 'add', 'stripe'], true)).status === 400, 'cockpit allowlist refuses other subcommands');
  check((await post(['config', 'set', 'guard=off'], false)).status === 400 &&
    !fs.existsSync(path.join(root, 'unexpected-write')), 'existing configuration write requires the dashboard human path');

  const rawNext = await (await get('/api/cockpit/next')).text(), next = JSON.parse(rawNext);
  const state = await (await get('/api/state')).json(), c = state.cockpit;
  const { nodes, tags } = renderFixtures(page, state, next);
  const cards = nodes.get('scores').children, scoreText = JSON.stringify(cards);
  check(cards.length === 3 && cards.every(card => card.tag === 'article') && scoreText.includes('4.2/5') &&
    scoreText.includes('+0.7 vs previous') && scoreText.includes('proof of scale') && scoreText.includes('63 → 86/100') &&
    scoreText.includes('DISTINCT'), 'judge, polish and originality fixtures render as score cards and trends');
  check(!rawNext.includes('<script>') && nodes.get('nextDetail').textContent.includes('<script>') &&
    scoreText.includes('<script>') && !tags.includes('script'), 'board and command markup render as escaped text');
  check(c.demo.firstGreen.t === '10:07' && c.demo.recorded && c.demo.qa && c.demo.slotSeconds === 150 &&
    c.blocked[0].id === 'demo-keys' && c.lastEvent['@bhavin'].t === '10:09', 'demo, pitch, blocked claims and last events come from the board');
  check((await post(['demo', 'rehearsed'], false)).status === 400 &&
    (await (await post(['demo', 'rehearsed'], true)).json()).code === 0 &&
    (await (await get('/api/state')).json()).cockpit.demo.rehearsals === 1, 'rehearsal logs through the dashboard human path');

  fs.writeFileSync(path.join(root, 'slow-sponsor'), '');
  const slow = result('sponsor'), t0 = Date.now();
  const [team, teamAgain, pitch, kit] = await Promise.all([result('team'), result('team'), result('pitch'), result('kit')]);
  check(Date.now() - t0 < 5000 && team.status === 'ok' && team.rows.some(r => r.status === 'FIX' && r.fix === 'gh auth login') &&
    teamAgain.status === 'ok' && pitch.status === 'ok' && kit.rows[0].status === 'OK', 'slow sponsor check leaves the other checks available');
  const failed = await slow;
  check(failed.status === 'unavailable' && Date.now() - t0 < 9500 && (await result('next')).status === 'ok',
    'the timed-out command is unavailable and Next action still works');
  check((await result('team')).status === 'ok' && fs.readFileSync(path.join(root, 'team-checks'), 'utf8') === '.\n',
    'parallel requests and refreshes share the 60-second health cache');

  // A fresh process exercises the immediate exit path as well as the config-backed switch.
  await stop();
  await start('1');
  await offMode('environment switch restores the existing page and disables cockpit checks');
  await stop();
  fs.writeFileSync(path.join(h, 'cockpit-setting'), 'off\n');
  await start();
  await offMode('hk config get cockpit also restores the existing page');
}
main().catch(e => check(false, e.message)).finally(async () => {
  await stop();
  process.exitCode = failures ? 1 : 0;
});
NODE
