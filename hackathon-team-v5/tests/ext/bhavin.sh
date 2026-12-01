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
cat > "$T/project/.hackathon/PITCH.md" <<'EOF'
# Pitch: Arctic Relay (2.5 min demo + 1 min Q&A)

## Script
- 0:00-0:20 Opening: One coordinator is still waiting. <script>alert(3)</script>
- 0:20-2:30 Live demo: Verify the handoff at the venue.

## Q&A
1. Q: How does the handoff work? A: The coordinator sees the receipt.
2. **Q:** What happens offline?
   **A:** The handoff is queued locally.
- Route auditing: how we would add it: replay the handoff receipts.

## Commercial line
Venues pay per event and save time on handoffs.

## Backup video shots
1. Show the receipt.
EOF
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
10:09 @naman DEMO-GUARD PASS http://localhost:8000: all clear
10:10 @naman DEMO-GUARD FAIL http://localhost:8000: sponsor key unavailable
10:11 @abhi GO intake done at +6m: challenge posted
10:12 @abhi GO scaffold done at +34m: app shell running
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
// Run the real renderers using text-only DOM operations. A renderer trying to
// set innerHTML fails this test, and createElement records any unexpected script elements.
function renderFixtures(page, state, next, pitch) {
  class Element {
    constructor(tag) { this.tag = tag; this.children = []; this.dataset = {}; this.classes = {}; }
    set innerHTML(value) { throw new Error('unsafe innerHTML'); }
    setAttribute(key, value) { this[key] = value; }
    removeAttribute(key) { delete this[key]; }
    closest() { return this; }
    get classList() { return { toggle: (key, value) => { this.classes[key] = value; } }; }
    append(...children) { this.children.push(...children); }
    replaceChildren(...children) { this.children = children; }
  }
  const nodes = new Map(), tags = [];
  const $ = id => { if (!nodes.has(id)) nodes.set(id, new Element('fixture')); return nodes.get(id); };
  const document = { createElement(tag) { tags.push(tag); return new Element(tag); } };
  const helper = page.slice(page.indexOf('const el = '), page.indexOf('let S = '));
  const renderers = page.slice(page.indexOf('// Cockpit panels share'), page.indexOf('let slotSeconds = '));
  const studioStart = page.indexOf('// ---- Pitch kit and local rehearsal state');
  const studio = page.slice(studioStart, page.indexOf('\nif (cockpitMarkup) {', studioStart));
  const data = vm.runInNewContext(helper + renderers + studio +
    'checks.set("next", next); renderNext(state); renderScores(state.cockpit.scores);' +
    'renderDemoHealth(state); renderFastLane(state.cockpit.go); renderCockpitTime(state);' +
    'pitchFile = pitch.text ? { status: "ready", data: parsePitch(pitch.text) } : { status: pitch.status, data: null }; renderStudio();' +
    'if (pitchFile.data) {' +
    '  studioRun.ms = [21200, 21800]; studioRun.finished = true; renderStudioScript();' +
    '  const round = createDrill(pitchFile.data.cards, { shaky: [], last: null }, false, () => 0);' +
    '  for (let i = 0; i < round.order.length; i++) { round.revealed = true; recordDrill(round, i !== 0); }' +
    '  const retry = createDrill(pitchFile.data.cards, round.progress, false, () => 0);' +
    '  drill = retry; studioTab = "drill"; renderStudio();' +
    '  ({ kit: pitchFile.data, round, retry, levels: [clockLevel(18000, 20), clockLevel(20001, 20)] });' +
    '}',
  { $, document, next, state, pitch, S: state, wall: false, performance: { now: () => 40000 },
    hm: at => new Date(at).toISOString().slice(11, 16), dur: m => m + 'm' });
  return { nodes, tags, data };
}
const pitchUrl = '/api/cockpit/pitch-file';
async function offMode(label) {
  const page = await (await get('/')).text(), state = await (await get('/api/state')).json();
  check(page.includes('id="settings"') && page.includes('id="orchBar"') &&
    !page.includes('id="cockpitNext"') && !page.includes('id="wallToggle"') && !page.includes('id="pitchStudio"') &&
    !page.includes('id="cockpitGo"') && !state.cockpit && (await get('/api/cockpit/next')).status === 404 &&
    (await get(pitchUrl)).status === 404, label);
}
async function main() {
  await start();
  const page = await (await get('/')).text();
  check(['Next action', 'Time left', 'Health', 'Scores', 'Demo and pitch', 'Team', 'Projector mode', 'Settings']
    .every(label => page.includes('>' + label)), 'page contains the cockpit panels and existing Settings');
  check((await fetch(base + pitchUrl)).status === 401 && (await fetch(base + '/api/cockpit/team')).status === 401 &&
    (await fetch(base + '/')).status === 401, 'cockpit data and page still require the token');
  check(await foreignHost() === 403, 'foreign Host is refused');
  const clock = await (await post(['clock'], true)).json();
  check(clock.code === 0 && clock.out.includes('2h0m'), 'new read-only command is allowed');
  check((await post(['clock', '--quiet-unless-late'], true)).status === 400 &&
    (await post(['kit', 'add', 'stripe'], true)).status === 400, 'cockpit allowlist refuses other subcommands');
  check((await post(['config', 'set', 'guard=off'], false)).status === 400 &&
    !fs.existsSync(path.join(root, 'unexpected-write')), 'existing configuration write requires the dashboard human path');

  const rawNext = await (await get('/api/cockpit/next')).text(), next = JSON.parse(rawNext);
  const rawPitch = await (await get(pitchUrl)).text(), kitFile = JSON.parse(rawPitch);
  const state = await (await get('/api/state')).json(), c = state.cockpit;
  state.now = state.clock.deadline - 25 * 60000;
  const { nodes, tags, data } = renderFixtures(page, state, next, kitFile);
  const cards = nodes.get('scores').children, scoreText = JSON.stringify(cards);
  check(cards.length === 3 && cards.every(card => card.tag === 'article') && scoreText.includes('4.2/5') &&
    scoreText.includes('+0.7 vs previous') && scoreText.includes('proof of scale') && scoreText.includes('63 → 86/100') &&
    scoreText.includes('DISTINCT'), 'judge, polish and originality fixtures render as score cards and trends');
  check(!rawNext.includes('<script>') && nodes.get('nextDetail').textContent.includes('<script>') &&
    scoreText.includes('<script>') && !tags.includes('script'), 'board and command markup render as escaped text');
  check(c.demo.firstGreen.t === '10:07' && c.demo.recorded && data.kit.hasQA && c.demo.slotSeconds === 150 &&
    c.blocked[0].id === 'demo-keys' && c.lastEvent['@bhavin'].t === '10:09', 'demo, pitch, blocked claims and last events come from the board');
  check(nodes.get('studioSectionTitle').textContent === 'Opening' && nodes.get('studioSectionTarget').textContent === '0:20 target' &&
    nodes.get('studioTotalTarget').textContent === '2:30 target' && JSON.stringify(nodes.get('studioCues')).includes('2:10'),
    'studio renders each script section and its target time');
  check(data.levels.join(',') === 'near,over' && nodes.get('studioSummaryTotal').textContent.includes('0:43 of 2:30') &&
    JSON.stringify(nodes.get('studioResults')).includes('0:01 over') && JSON.stringify(nodes.get('studioResults')).includes('under'),
    'studio reports total and section times with amber and red thresholds');
  check(data.kit.cards.length === 3 && data.kit.cards[0].answer.includes('receipt') &&
    data.kit.cards[1].answer.includes('queued locally') && data.kit.cards[2].question === 'How would you add Route auditing?' &&
    nodes.get('drillProgress').textContent.includes('67% ready') && data.retry.order.length === 1 &&
    nodes.get('drillQuestion').textContent === data.retry.order[0].question, 'Q&A renders shuffled cards and carries shaky answers into the next pass');
  check(!rawPitch.includes('<script>') && nodes.get('studioSectionText').textContent.includes('<script>') &&
    !tags.includes('script'), 'pitch markup is escaped as text');
  check(JSON.stringify(nodes.get('demoHealth')).includes('Demo health FAIL') && JSON.stringify(nodes.get('demoHealth')).includes('10:10') &&
    JSON.stringify(nodes.get('demoHealth')).includes('sponsor key unavailable') && nodes.get('goStrip').children.length === 6 &&
    JSON.stringify(nodes.get('goStrip')).includes('+34m') && nodes.get('ribbon').classes['rehearsal-overdue'],
    'latest demo guard, fast lane phases and the overdue rehearsal marker render');
  const infoPath = encodeURIComponent('state/LOG.md');
  check((await get(pitchUrl + '?path=' + infoPath)).status === 404 &&
    (await get(pitchUrl + '/' + infoPath)).status === 404, 'pitch endpoint refuses alternate paths');
  const pitchPath = path.join(h, 'PITCH.md');
  fs.renameSync(pitchPath, pitchPath + '.saved');
  const missing = await get(pitchUrl);
  const emptyState = { ...state, cockpit: { ...c, demoGuard: null } };
  const empty = renderFixtures(page, emptyState, next, await missing.json()).nodes;
  check(missing.status === 404 && empty.get('studioStatus').textContent === 'Run /hackathon:pitch' &&
    empty.get('studioBody').hidden && empty.get('studioTabs').hidden &&
    JSON.stringify(empty.get('demoHealth')).includes('hk demo-guard'), 'missing pitch and demo guard have actionable fallbacks');
  fs.symlinkSync(path.join(h, 'state', 'LOG.md'), pitchPath);
  check((await get(pitchUrl)).status === 403, 'pitch endpoint refuses a symlink to another file');
  fs.unlinkSync(pitchPath);
  fs.renameSync(pitchPath + '.saved', pitchPath);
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
