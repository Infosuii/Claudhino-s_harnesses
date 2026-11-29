#!/usr/bin/env bash
# codex.v1 checks: the plugin's files as Codex reads them (manifests, hooks, skills), that everything derived from
# hackathon-team-v4 is up to date, and the hooks exactly as hooks/hooks.json wires them, run against a scratch project
# in the Codex hook dialect (HK_HOOK_FORMAT=codex). Needs git, bash, node. Linux, macOS, Git Bash.
set -u
cd "$(dirname "$0")/.."; P=$(pwd -P); REPO=$(cd .. && pwd -P); T=$(mktemp -d "${TMPDIR:-/tmp}/hk-codex.XXXXXX"); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok(){ pass=$((pass+1)); echo "  ok   $1"; }
no(){ fail=$((fail+1)); echo "  FAIL $1"; [ -n "${2:-}" ] && printf '       %s\n' "$2" | head -n 6; }
has(){ case $2 in *"$3"*) ok "$1";; *) no "$1" "got: $2";; esac; }
eq(){ [ "$2" = "$3" ] && ok "$1" || no "$1" "want '$3' got '$2'"; }
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t GIT_CONFIG_GLOBAL=$T/gitconfig GIT_CONFIG_NOSYSTEM=1 XDG_CONFIG_HOME=$T/xdg
export HK_NO_CLAUDE_CLI=1 HK_NO_OPEN=1; unset CLAUDECODE HK_ROOT CLAUDE_PROJECT_DIR HK_GUARD HK_HOOK_FORMAT
mkdir -p "$T/xdg/hackathon-harness"; echo test-human-token > "$T/xdg/hackathon-harness/human-token"; export HK_HUMAN_TOKEN=test-human-token   # the tests act as the human
git config --global init.defaultBranch main; git config --global user.name t; git config --global user.email t@t

echo "# derived files"
o=$(node "$REPO/scripts/build-hosts.js" --check 2>&1); rc=$?
eq "bin, rules, agents, templates and skills match hackathon-team-v4 (node scripts/build-hosts.js)" "$rc" 0; [ $rc = 0 ] || printf '%s\n' "$o" | head -n 12

echo "# manifests, hooks and skills as Codex reads them"
cat > "$T/check.js" <<'JS'
const fs = require('fs'), path = require('path'), [P, REPO] = process.argv.slice(2), bad = [];
const j = f => { try { return JSON.parse(fs.readFileSync(f, 'utf8')); } catch (e) { bad.push(path.relative(REPO, f) + ': ' + e.message); return {}; } };
const root = j(path.join(P, 'plugin.json')), compat = j(path.join(P, '.codex-plugin/plugin.json')), mcp = j(path.join(P, 'mcp.json')), hooks = j(path.join(P, 'hooks/hooks.json')), mk = j(path.join(REPO, '.agents/plugins/marketplace.json'));
if (!/^[a-z][a-z0-9-]*$/.test(root.name || '')) bad.push('plugin.json: name must be kebab-case');
if (root.name !== compat.name || root.version !== compat.version) bad.push('plugin.json and .codex-plugin/plugin.json disagree on name or version');
const ox = (root.extensions || {})['com.openai'] || {};
for (const [k, v] of [['extensions.com.openai.hooks', ox.hooks], ['.codex-plugin hooks', compat.hooks], ['.codex-plugin skills', compat.skills], ['onboardingSkill', ox.onboardingSkill]])
  if (typeof v !== 'string' || !v.startsWith('./') || !fs.existsSync(path.join(P, v))) bad.push(k + ': must be a ./ path that exists, got ' + v);
for (const [n, s] of Object.entries(mcp.mcpServers || {})) { if (s.type !== 'stdio' || !s.command) bad.push('mcp.json: ' + n + ' needs type stdio and a command');
  for (const a of s.args || []) if (a.includes('${PLUGIN_ROOT}') && !fs.existsSync(a.replace('${PLUGIN_ROOT}', P))) bad.push('mcp.json: ' + n + ' points at a missing file ' + a); }
const EVENTS = ['PreToolUse', 'PermissionRequest', 'PostToolUse', 'PreCompact', 'PostCompact', 'UserPromptSubmit', 'SubagentStop', 'Stop', 'SessionStart', 'SubagentStart', 'SessionEnd', 'Interrupt', 'PreModelRequest', 'PostModelRequest'];
let n = 0;
for (const [ev, groups] of Object.entries(hooks.hooks || {})) {
  if (!EVENTS.includes(ev)) bad.push('hooks.json: Codex has no ' + ev + ' event');
  for (const g of groups) for (const h of g.hooks) { n++;
    if (h.type !== 'command') bad.push('hooks.json: ' + ev + ' uses a ' + h.type + ' handler (Codex runs command and mcp_tool only)');
    const m = String(h.command).match(/^HK_HOOK_FORMAT=codex bash "\$\{PLUGIN_ROOT\}\/bin\/(hk|hhw)" /); if (!m) bad.push('hooks.json: ' + ev + ' must run this plugin\'s bin/hk or bin/hhw in the Codex dialect: ' + h.command);
    else if (!fs.existsSync(path.join(P, 'bin', m[1]))) bad.push('hooks.json: bin/' + m[1] + ' is missing');
    if (h.asyncRewake || /\bwatch\b/.test(h.command)) bad.push('hooks.json: ' + ev + ' relies on waking an idle session, which Codex does not do'); }
}
if (n < 10) bad.push('hooks.json: only ' + n + ' hooks');
const e = (mk.plugins || []).find(p => p.name === root.name);
if (!e || !fs.existsSync(path.join(REPO, e.source.path, 'plugin.json')) || !e.policy || !e.category) bad.push('.agents/plugins/marketplace.json must list ' + root.name + ' with source.path, policy and category');
const cmds = fs.readdirSync(path.join(REPO, 'hackathon-team-v4/commands')).filter(f => f.endsWith('.md')).map(f => f.slice(0, -3));
for (const c of cmds.concat(['frontend-design', 'unslop'])) { const f = path.join(P, 'skills', c, 'SKILL.md'); if (!fs.existsSync(f)) { bad.push('skills/' + c + '/SKILL.md is missing'); continue; }
  const m = fs.readFileSync(f, 'utf8').match(/^---\n([\s\S]*?)\n---\n/); if (!m || !new RegExp('^name: ' + c + '$', 'm').test(m[1]) || !/^description: .{10,}/m.test(m[1])) bad.push('skills/' + c + ': front matter needs name: ' + c + ' and a description'); }
console.log(bad.length ? bad.join('\n') : 'fine ' + n + ' hooks ' + cmds.length + ' commands');
JS
o=$(node "$T/check.js" "$P" "$REPO" 2>&1)
has "plugin.json, .codex-plugin/plugin.json, mcp.json, hooks.json, marketplace.json and every skill" "$o" "fine "

echo "# the hooks, run as hooks.json wires them"
git init -q --bare "$T/remote.git"; git init -q "$T/a"; cd "$T/a" || exit 1
echo x > README.md; git add -A; git commit -qm init; git remote add origin "$T/remote.git"; git push -q -u origin main
HK_ROOT=$T/a bash "$P/bin/hk" install-project --mcp none >/dev/null 2>&1; git add -A; git commit -qm harness; git push -q
git clone -q "$T/remote.git" "$T/b"
hk(){ (cd "$T/$1" && shift && bash "$P/bin/hk" "$@" 2>&1); }
hk a init cody >/dev/null; hk b init dana >/dev/null
hook(){ # event index stdin-json [dir]: run the n-th handler of an event exactly as Codex would (PLUGIN_ROOT set, session cwd)
  local c; c=$(node -e 'const h = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")).hooks[process.argv[2]]; const all = [].concat(...h.map(g => g.hooks)); console.log(all[+process.argv[3]].command)' "$P/hooks/hooks.json" "$1" "$2")
  (cd "$T/${4:-a}" && printf '%s' "$3" | PLUGIN_ROOT=$P bash -c "$c" 2>/dev/null); }
isjson(){ [ -z "$1" ] || printf '%s' "$1" | node -e 'JSON.parse(require("fs").readFileSync(0, "utf8"))' 2>/dev/null; }
SS='{"hook_event_name":"SessionStart","source":"startup","session_id":"s1","cwd":"'$T/a'"}'
o=$(hook SessionStart 0 "$SS"); has "SessionStart: the team board" "$o" "TEAM: you are @cody"
for i in 1 2; do o=$(hook SessionStart $i "$SS"); n=$(printf '%s' "$o" | wc -c | tr -d ' ')
  [ "$n" -gt 200 ] && [ "$n" -lt 10000 ] && ok "SessionStart: rules part $i arrives whole ($n characters)" || no "SessionStart: rules part $i" "$n characters"; done
has "SessionStart: where Codex differs is said" "$(hook SessionStart 0 "$SS")" "CODEX:"
hk b add t1 "files: src/pay/; done: ok" >/dev/null; hk b claim t1 >/dev/null; hk b log "CLAIM-FILE src/pay/" >/dev/null; hk b log "ASK @cody: which port?" >/dev/null
hk a _bgfetch >/dev/null
has "UserPromptSubmit: a teammate's question arrives" "$(hook UserPromptSubmit 0 '{"hook_event_name":"UserPromptSubmit","prompt":"hi"}')" "ASK @cody"
PATCH='*** Begin Patch\n*** Add File: src/pay/x.ts\n+export const a = 1\n*** End Patch\n'
o=$(hook PreToolUse 0 '{"hook_event_name":"PreToolUse","tool_name":"apply_patch","tool_input":{"command":"'"$PATCH"'"},"cwd":"'"$T/a"'"}')
has "PreToolUse: a patch into a teammate's files is refused" "$o" '"permissionDecision":"deny"'; isjson "$o" && ok "PreToolUse: valid JSON" || no "PreToolUse: valid JSON" "$o"
case $o in *'"ask"'*) no "PreToolUse never answers ask (Codex would run the tool)";; *) ok "PreToolUse never answers ask (Codex would run the tool)";; esac
eq "PreToolUse: an ordinary command passes silently" "$(hook PreToolUse 0 '{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"ls"}}')" ""
hk a config set guard=on >/dev/null
o=$(hook PreToolUse 1 '{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"git push --force origin main"},"cwd":"'"$T/a"'"}')
has "guard: a force push is refused" "$o" '"permissionDecision":"deny"'
o=$(hook PreToolUse 1 '{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"sudo npm i -g x"},"cwd":"'"$T/a"'"}')
has "guard: what Claude Code would ask about is refused here" "$o" '"permissionDecision":"deny"'
o=$(hook PreToolUse 1 '{"hook_event_name":"PreToolUse","tool_name":"apply_patch","tool_input":{"command":"*** Begin Patch\n*** Add File: .env\n+KEY=1\n*** End Patch\n"},"cwd":"'"$T/a"'"}')
has "guard: a patch that writes .env is refused" "$o" "SECRETS"
hk a config set guard=off >/dev/null
o=$(hook PostToolUse 0 '{"hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"ls"}}'); isjson "$o" && ok "PostToolUse: JSON or nothing" || no "PostToolUse: JSON or nothing" "$o"
o=$(hook Stop 1 '{"hook_event_name":"Stop","stop_hook_active":false}'); eq "Stop: silent when not autonomous" "$o" ""
hk a add t2 "files: lib/; done: ok" >/dev/null; hk a auto on >/dev/null
o=$(hook Stop 1 '{"hook_event_name":"Stop","stop_hook_active":false}')
has "Stop: autonomous keeps Codex going with decision block" "$o" '"decision":"block"'; isjson "$o" && ok "Stop: valid JSON" || no "Stop: valid JSON" "$o"
o=$(hook PermissionRequest 0 '{"hook_event_name":"PermissionRequest","tool_name":"Bash","tool_input":{"command":"rm -rf src"}}')
has "PermissionRequest: autonomous never approves a destructive command" "$o" '"behavior":"deny"'
o=$(hook PermissionRequest 0 '{"hook_event_name":"PermissionRequest","tool_name":"Bash","tool_input":{"command":"npm test"}}')
has "PermissionRequest: ordinary commands are approved" "$o" '"behavior":"allow"'
hk a auto off >/dev/null
o=$(hook Stop 0 '{"hook_event_name":"Stop","session_id":"s1"}'); isjson "$o" && ok "Stop check: JSON or nothing" || no "Stop check: JSON or nothing" "$o"
mkdir -p "$T/plain"; git init -q "$T/plain"
plain(){ for e in SessionStart UserPromptSubmit PostToolUse Stop; do hook $e 0 '{}' plain; done; }
eq "outside a harness project every hook is silent" "$(plain 2>&1)" ""

echo "# the board over MCP (mcp.json starts bin/mcp.js)"
mcp(){ (cd "$T/${2:-a}" && printf '%s\n' '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18"}}' '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' "$1" | node "$P/bin/mcp.js"); }
o=$(mcp '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"board_status","arguments":{}}}')
has "mcp: tools" "$o" '"name":"board_claim"'; has "mcp: board_status" "$o" "you: @cody"
o=$(mcp '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"board_status","arguments":{}}}' plain)
has "mcp: outside a project the server still starts and says why" "$o" '"isError":true'
has "hk role: a helper's brief for a subagent" "$(hk a role builder)" "task"

echo; echo "passed $pass, failed $fail"; [ $fail = 0 ]
