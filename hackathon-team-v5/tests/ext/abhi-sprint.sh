#!/usr/bin/env bash
# tests/ext/abhi-sprint.sh: the sprint fixes from the solo dry runs (fleet and the stop hook, scaffold and demo truth, small fixes).
# Self-contained, like the other ext tests: throwaway repos and a local bare remote; tests/run.sh runs it.
set -u
HARN=${HARN_OVERRIDE:-$(cd "$(dirname "$0")/../.." && pwd)}
T=$(mktemp -d "${TMPDIR:-/tmp}/hk-sprint.XXXXXX")
cleanup(){ for f in "$T"/*/.hackathon/.watch.pid; do [ -f "$f" ] && kill "$(cat "$f")" 2>/dev/null; done; sleep 0.3; rm -rf "$T" 2>/dev/null || { sleep 2; rm -rf "$T"; }; }
trap cleanup EXIT
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t GIT_CONFIG_GLOBAL=$T/gitconfig GIT_CONFIG_NOSYSTEM=1 XDG_CONFIG_HOME=$T/xdg
export HK_PLUGIN_ROOT=$HARN HK_NO_CLAUDE_CLI=1 HK_NO_OPEN=1 HK_UI_AUTO=off
unset CLAUDECODE HK_GUARD HK_STOP_CHECK HK_ROOT CLAUDE_PROJECT_DIR HK_FETCH_EVERY HK_USAGE ANTHROPIC_API_KEY BOAT_API_KEY GEMINI_API_KEY GOOGLE_API_KEY OPENAI_API_KEY
git config --global init.defaultBranch main; git config --global user.name t; git config --global user.email t@t
mkdir -p "$T/xdg/hackathon-harness"; echo sprint-human > "$T/xdg/hackathon-harness/human-token"; export HK_HUMAN_TOKEN=sprint-human
pass=0; fail=0
ok(){ pass=$((pass+1)); echo "ok: $1"; }
no(){ fail=$((fail+1)); echo "FAIL: $1"; [ -n "${2:-}" ] && printf '      %s\n' "$2" | head -n 8; }
has(){ case $2 in *"$3"*) ok "$1";; *) no "$1" "got: $2";; esac; }
hasnt(){ case $2 in *"$3"*) no "$1" "got: $2";; *) ok "$1";; esac; }
eq(){ [ "$2" = "$3" ] && ok "$1" || no "$1" "want '$3' got '$2'"; }
hk(){ (cd "$T/$1" && shift && bash .hackathon/bin/hk "$@" 2>&1); }
date -d @0 >/dev/null 2>&1 && fmt(){ date -d "@$1" +%Y-%m-%dT%H:%M; } || fmt(){ date -r "$1" +%Y-%m-%dT%H:%M; }
git init -q "$T/seed"; (cd "$T/seed" && printf '# p\n' > README.md && HK_ROOT="$T/seed" bash "$HARN/bin/hk" install-project >/dev/null 2>&1 && git add -A && git commit -qm init)
board(){ git -C "$T/$1.git" show hackathon-state:BOARD.md; }
newteam(){ # newteam <name> <clone:person>...: a remote of its own and clones
  local r=$1 c; shift; git init -q --bare "$T/$r.git"; git -C "$T/seed" push -q "$T/$r.git" main
  for c in "$@"; do git clone -q "$T/$r.git" "$T/${c%%:*}"; hk "${c%%:*}" init "${c#*:}" >/dev/null; done; }
stop(){ (cd "$T/$1" && printf '{"hook_event_name":"Stop"}' | bash .hackathon/bin/hk autostop 2>&1); }

echo "# A. fleet builders and the stop hook"
newteam fa a1:ada; hk a1 auto on >/dev/null; hk a1 config set fleet=2 >/dev/null
hk a1 add t2-runner "files: runner/; done: runs" >/dev/null; hk a1 claim t2-runner >/dev/null
has "without a builder the stop hook says to finish the task" "$(stop a1)" "Finish your task t2-runner"
hk a1 fleet start t2-runner >/dev/null; touch "$T/a1/.hackathon/fleet/t2-runner/runner.txt"
o=$(stop a1); hasnt "a fleet builder at work on the task: the stop hook stays silent about it" "$o" "t2-runner"; eq "...nothing at all when it's the only work" "$o" ""
for i in 1 2 3 4 5; do stop a1 >/dev/null; done; hasnt "a running builder counts as progress: never STUCK" "$(git -C "$T/fa.git" show hackathon-state:LOG.md)" "STUCK"
hasnt "...and never 'hand it to the deep agent'" "$(stop a1)" "deep agent"
hk a1 add t3-ui "files: ui/; done: renders" >/dev/null; has "other work is still suggested" "$(stop a1)" "t3-ui"; hasnt "...but not the builder's task" "$(stop a1)" "t2-runner"
newteam fb b1:otto b2:bea; (cd "$T/b1" && bash .hackathon/bin/hk orch take >/dev/null 2>&1); hk b1 auto on >/dev/null; hk b1 config set fleet=2 >/dev/null
hk b1 add t0-scaffold "files: package.json; done: runs" >/dev/null
o=$(stop b1); hasnt "the orchestrator is never told to claim" "$o" "hk claim"; hasnt "...or to run fleet builders" "$o" "FLEET"
has "a claim by the orchestrator says the exact command to step down" "$(hk b1 claim t0-scaffold)" "run hk orch release, then hk claim t0-scaffold"
newteam fc c1:sol c2:sam; hk c2 add t9 "files: x/; done: y" >/dev/null; hk c2 claim t9 >/dev/null; hk c1 sync >/dev/null
(cd "$T/c1" && bash .hackathon/bin/hk solo @sol 1m >/dev/null 2>&1); has "solo mode: take the open task" "$(stop c1)" "hk claim t9"
(cd "$T/c1/.hackathon/state" && sed -i.bak "s/| solo_until | [0-9]* |/| solo_until | $(( $(date +%s) - 5 )) |/" MODE.md && rm -f MODE.md.bak)
hasnt "solo that has run out: no more taking other people's tasks" "$(stop c1)" "hk claim t9"

echo "# B. scaffold and demo truth"
mkdir -p "$T/snpm"; cat > "$T/snpm/npm" <<'NPM'
#!/usr/bin/env bash
[ "$1" = --prefix ] || exit 9; shift 2; [ "$1" = run ] || exit 0; shift; [ "$1" = -s ] && shift; s=$1; shift; [ "${1:-}" = -- ] && shift
case $s in
  shells) [ "${1:-}" = --json ] && echo '[{"name":"ops-dashboard","useWhen":"operators watch runs","screens":["run"]}]' || echo "ops-dashboard | operators watch runs | run";;
  use) root=$1; mkdir -p "$root/src"; printf '{"name":"shell","scripts":{"dev":"vite","build":"tsc -b && vite build"}}\n' > "$root/package.json"; echo '{}' > "$root/tsconfig.json"; echo 'export default {}' > "$root/vite.config.ts";; *) exit 3;; esac
NPM
chmod +x "$T/snpm/npm"
newteam sb s1:sid; S1=$T/s1/.hackathon; mkdir -p "$T/s1/.design"
sc(){ (cd "$T/s1" && HK_NPM="$T/snpm/npm" bash .hackathon/bin/hk scaffold "$@" 2>&1); }
printf '## Plan\n- One-line pitch: x\n- Demo path: 1. open the run\n- Stack: Next.js (App Router) on Vercel\n- shell: ops-dashboard\n' > "$S1/PLAN.md"
o=$(sc init); has "PLAN.md says Next.js and the shell is Vite: scaffold stops and says they differ" "$o" "SCAFFOLD STOP: PLAN.md's Stack (or DESIGN.md) says Next.js, but the shell 'ops-dashboard' is a vite app"
[ ! -f "$T/s1/package.json" ] && ok "...nothing is scaffolded" || no "...nothing is scaffolded"; has "...it names the plan's own starter" "$o" "create-next-app"
printf '## Plan\n- One-line pitch: x\n- Demo path: 1. open the run\n- shell: ops-dashboard\n' > "$S1/PLAN.md"; printf '# Design\nStatus: LOCKED\nFonts through next/font; tokens in app/globals.css\n' > "$S1/DESIGN.md"
has "DESIGN.md naming next/font and app/globals.css counts as Next.js too" "$(sc plan)" "SCAFFOLD STOP"
printf '# Design\nStatus: LOCKED\n' > "$S1/DESIGN.md"; printf '## Plan\n- One-line pitch: x\n- Demo path: 1. open the run 2. press Run, which calls POST /api/run\n- Stack: Vite\n- shell: ops-dashboard\n' > "$S1/PLAN.md"
has "a plan that needs API routes doesn't get a Vite shell" "$(sc plan)" "the plan needs server API routes (/api/...), and the shell 'ops-dashboard' is a Vite app with no server"
printf '## Plan\n- One-line pitch: x\n- Demo path: 1. open the run 2. watch the meter\n- Stack: Vite (React)\n- shell: ops-dashboard\n' > "$S1/PLAN.md"
o=$(sc init); has "Stack Vite and no API routes: the shell is scaffolded" "$o" "SCAFFOLDED: ops-dashboard"
has "...with a check script (typecheck + build)" "$o" 'CHECK: added "check": "npm run build"'; has "...in package.json" "$(cat "$T/s1/package.json")" '"check": "npm run build"'
mkdir -p "$S1/playbook"; echo "# winning" > "$S1/playbook/WINNING.md"; sed -i.bak '/^\.hackathon\/playbook\/$/d' "$T/s1/.gitignore"; rm -f "$T/s1/.gitignore.bak"
(cd "$T/s1" && bash .hackathon/bin/hk scaffold ship --no-deploy >/dev/null 2>&1)
fs=$(git -C "$T/s1" ls-files); hasnt "ship never commits .hackathon/playbook (even where it isn't ignored)" "$fs" ".hackathon/playbook"; has "...but commits the app" "$fs" "package.json"; hasnt "...or the board" "$fs" ".hackathon/state"
has "new projects ignore .hackathon/playbook/" "$(cat "$HARN/templates/gitignore")" ".hackathon/playbook/"
hk s1 auto on >/dev/null 2>&1; hk s1 config set fleet=2 >/dev/null; hk s1 add f1 "files: src/x.ts; done: x" >/dev/null; hk s1 claim f1 >/dev/null
o=$(hk s1 fleet start f1); has "fleet start tells a Vite builder the port flag Vite reads" "$o" "npm run dev -- --port 31"; has "...and why" "$o" "Vite ignores PORT"
# smoke init: whole sentences, simulated sponsors, POST steps
printf '## Plan\n- One-line pitch: x\n- Demo path (3-5 steps a judge will see): 1. Claude writes the TypeScript port from the COBOL source and explains each paragraph it changed, in plain words, while the parity meter waits for the first recorded case to arrive from the legacy VM. 2. Press Run: the page calls POST /api/run and both outputs appear.\n- FAKE: Claude replies are recorded (no key at the event)\n' > "$S1/PLAN.md"
rm -f "$S1/demo-steps.md"; hk s1 smoke init >/dev/null; d=$(cat "$S1/demo-steps.md")
c1=$(printf '%s\n' "$d" | grep '^say' | head -n1); case $c1 in *'."') ok "a long step becomes a complete sentence";; *) no "a long step becomes a complete sentence" "$c1";; esac
has "...cut at the end of a clause, not mid-word" "$c1" "explains each paragraph it changed, in plain words.\""
has "a sponsor PLAN.md marks FAKE is said to be simulated" "$c1" "Claude (simulated) writes"
has "a POST step becomes a POST API check" "$d" "> api POST /api/run"

echo; echo "abhi-sprint.sh: passed $pass, failed $fail"; [ "$fail" = 0 ]
