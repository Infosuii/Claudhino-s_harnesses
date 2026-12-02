#!/usr/bin/env bash
# rehearse.sh - the whole event day in under a minute (hk rehearse [--hours N] [--quick] [--keep]).
# In a temp folder, with stub agents (the files and board lines an agent would write) and no network, it runs the real engine through an
# N-hour event (default 8, profile qualifier) and again through a 3-day event (profile sprint): setup, intake, the idea bank (reachable
# and not), the six go phases, two teammates claiming separate tasks, the clock passing the feature stop, the claim it refuses, the demo
# going green, recorded and rehearsed, judge-me, sponsor-check, team-check, the hooks, the extension seam, and each teammate extension
# that is installed with its switch off. One PASS or FAIL line per step; exit 1 on any FAIL. It never touches the project it is run from.
set -u
PLUGIN=$(cd "$(dirname "$0")/.." && pwd -P) || exit 1; HK=$PLUGIN/bin/hk
HOURS=8; KEEP=; QUICK=; MAX=${HK_REHEARSE_MAX:-60}; case $MAX in ''|*[!0-9]*) MAX=60;; esac
while [ $# -gt 0 ]; do case $1 in
  --hours) HOURS=${2:-}; [ $# -gt 1 ] && shift;; --hours=*) HOURS=${1#*=};; --keep) KEEP=1;; --quick) QUICK=1;;
  *) echo "usage: hk rehearse [--hours N] [--quick] [--keep]   (N: the length of the first event, 1-48; then a 3-day event, unless --quick; --keep leaves the temp folder)"; exit 1;; esac; shift; done
case $HOURS in ''|*[!0-9]*) echo "hk rehearse: --hours takes a whole number of hours (1-48)"; exit 1;; esac
[ "$HOURS" -ge 1 ] && [ "$HOURS" -le 48 ] || { echo "hk rehearse: --hours takes 1 to 48 (a longer event is the 3-day run that follows)"; exit 1; }
command -v git >/dev/null 2>&1 && command -v node >/dev/null 2>&1 || { echo "hk rehearse needs git and Node.js"; exit 1; }
R=$(mktemp -d "${TMPDIR:-/tmp}/hk-rehearse.XXXXXX") || { echo "hk rehearse: no temp folder"; exit 1; }
cleanup(){ for f in "$R"/*/*/.hackathon/.watch.pid; do [ -f "$f" ] && kill "$(cat "$f")" 2>/dev/null; done
  [ -n "$KEEP" ] && { echo "kept: $R"; return; }; rm -rf "$R" 2>/dev/null || { sleep 1; rm -rf "$R" 2>/dev/null; }; }
trap cleanup EXIT
# a closed world: no network, none of this machine's settings, keys or logins
export GIT_CONFIG_GLOBAL=$R/gitconfig GIT_CONFIG_NOSYSTEM=1 XDG_CONFIG_HOME=$R/xdg GIT_TERMINAL_PROMPT=0
export GIT_AUTHOR_NAME=rehearsal GIT_AUTHOR_EMAIL=rehearsal@example.invalid GIT_COMMITTER_NAME=rehearsal GIT_COMMITTER_EMAIL=rehearsal@example.invalid
export HK_PLUGIN_ROOT=$PLUGIN HK_NO_OPEN=1 HK_NO_CLAUDE_CLI=1 HK_UI_AUTO=off HK_NET_TIMEOUT=3
unset CLAUDECODE CLAUDE_PROJECT_DIR HK_ROOT HK_ME HK_GUARD HK_STOP_CHECK HK_HOOK_FORMAT HK_IDEAS_REPO HK_FREEZE_AT HK_POLISH_AT HK_COLLISION
unset GEMINI_API_KEY GOOGLE_API_KEY GOOGLE_GENERATIVE_AI_API_KEY OPENAI_API_KEY ANTHROPIC_API_KEY HK_PREFLIGHT_BASE
git config --global init.defaultBranch main; git config --global user.name rehearsal; git config --global user.email rehearsal@example.invalid; git config --global advice.detachedHead false
mkdir -p "$R/gh-ok" "$R/gh-down" "$R/bank/General/top" "$R/bank/Past-Winners"
# gh, stubbed: one that reaches the bank (a fixture) and answers the access checks, one that is offline
cat > "$R/gh-ok/gh" <<EOF
#!/usr/bin/env bash
case "\$1 \$2" in "repo clone") cp -R "$R/bank" "\$4" && git -C "\$4" init -q; exit;; "auth status") exit 0;;
  "api -H") printf '{\n  "version": "0.0.1",\n}\n'; exit 0;; api\ repos/*) echo ok; exit 0;; esac; exit 2
EOF
printf '#!/usr/bin/env bash\necho "error connecting to api.github.com" >&2; exit 1\n' > "$R/gh-down/gh"; chmod +x "$R/gh-ok/gh" "$R/gh-down/gh"
printf '# Ranking\n\n| Rank | ID | Idea | Overall |\n|---|---|---|---|\n| 1 | R1-01 | Night Train | 4.6 |\n| 2 | R1-02 | Quiet Carriage | 4.1 |\n| 3 | R2-01 | Lost Luggage | 3.9 |\n' > "$R/bank/General/RANKING-round1.md"
printf '# R1-01 Night Train\nStudents book the cheap night train in one message.\n' > "$R/bank/General/top/R1-01-night-train.md"
printf '# R2-01 Lost Luggage\nAirlines trace a suitcase.\n' > "$R/bank/General/top/R2-01-lost-luggage.md"
printf '# Patterns\nWinners solve one pain for one user.\n' > "$R/bank/Past-Winners/PATTERNS.md"
# npm, stubbed: a Hack Design with two shells whose use --init writes a small app
cat > "$R/npm-stub" <<'NPMSTUB'
#!/usr/bin/env bash
[ "$1" = --prefix ] || exit 9; shift 2; [ "$1" = run ] || exit 0; shift; [ "$1" = -s ] && shift; s=$1; shift; [ "${1:-}" = -- ] && shift
case $s in shells) echo "agent-console | an agent that books and plans for students in one message | chat, plan"; echo "fintech-flow | payments and invoices | ledger";;
  use) root=$1; mkdir -p "$root/app"; printf '{"name":"shell","scripts":{"dev":"next dev"}}\n' > "$root/package.json"; echo 'export default function Page() { return "Acme" }' > "$root/app/page.js";; *) exit 3;; esac
NPMSTUB
chmod +x "$R/npm-stub"

pass=0; fail=0; TAG=; T0=$(date +%s)
P(){ pass=$((pass + 1)); printf 'PASS  %-3s %s\n' "$TAG" "$1"; }
F(){ fail=$((fail + 1)); printf 'FAIL  %-3s %s\n' "$TAG" "$1"; [ -n "${2:-}" ] && printf '          got: %s\n' "$(printf '%s' "$2" | head -n 3 | cut -c1-300)"; }
has(){ case $2 in *"$3"*) P "$1";; *) F "$1" "$2";; esac; }      # step, output, what it must contain
is(){ [ "$2" = "$3" ] && P "$1" || F "$1" "want '$3', got '$2'"; }
hk(){ local d=$1; shift; (cd "$d" && bash "$HK" "$@" 2>&1); }
fmt(){ if date -d @0 >/dev/null 2>&1; then date -d "@$1" +%Y-%m-%dT%H:%M; else date -r "$1" +%Y-%m-%dT%H:%M; fi; }
blog(){ git -C "$W/remote.git" show hackathon-state:LOG.md 2>/dev/null; }
board(){ git -C "$W/remote.git" show hackathon-state:BOARD.md 2>/dev/null; }

flow(){ # $1 hours, $2 profile, $3 tag
  local hrs=$1 prof=$2 A B now o rc freeze n; TAG=$3; W=$R/$3; A=$W/ann; B=$W/ben; mkdir -p "$W"; now=$(date +%s)
  # --- setup: a project, a remote, two teammates, the profile, the clock
  git init -q "$W/seed" && (cd "$W/seed" && printf '# Rehearsal\n' > README.md && HK_ROOT="$W/seed" bash "$HK" install-project >/dev/null 2>&1 && git add -A && git commit -qm init) \
    && git init -q --bare "$W/remote.git" && git -C "$W/seed" push -q "$W/remote.git" main 2>/dev/null && git clone -q "$W/remote.git" "$A" 2>/dev/null && git clone -q "$W/remote.git" "$B" 2>/dev/null
  o=$(hk "$A" init ann; hk "$B" init ben); o=$(git -C "$W/remote.git" show hackathon-state:SEEN.md 2>/dev/null); case $o in *"| @ann |"*"| @ben |"*) P "setup: a project, a remote and two teammates on the board";; *) F "setup: a project, a remote and two teammates on the board" "$o";; esac
  hk "$A" config profile "$prof" >/dev/null; hk "$B" sync >/dev/null
  is "setup: profile $prof, for the whole team" "$(hk "$B" config get profile)" "$prof"
  fmt $(( now - 20 * 60 )) > "$A/.hackathon/start"; fmt $(( now + hrs * 3600 - 20 * 60 + 59 )) > "$A/.hackathon/deadline"; cp "$A/.hackathon/start" "$A/.hackathon/deadline" "$B/.hackathon/"
  has "clock: $hrs hours on it, 20 minutes in" "$(hk "$A" clock)" "HACKATHON: $(( (hrs * 60 - 20) / 60 ))h"
  # --- intake (the agent's file, stubbed), checked by the engine
  printf '# Intake: Night trains (Verda)\nPasted by @ann at 09:20. Get students home on the cheap night train.\n\n## Theme\nStudents booking the cheap night train\n\n## Judging criteria\n- Problem fit: 40%% (given)\n- Use of Verda: 30%% (guess)\n- Demo: 30%% (guess)\n\n## Load-bearing sponsor tech\n- Verda (`verda-client`): plans the trip\n\n## Questions for the judges and mentors\n1. Live demo or video?\n2. How long is the slot?\n3. What won last time?\n\n## One-sentence pitch\nFor students who miss the cheap trains, Railmate lets them book in one message with Verda.\n' > "$A/.hackathon/INTAKE.md"
  has "intake: INTAKE.md passes hk intake check" "$(hk "$A" intake check)" "INTAKE OK: 3 criteria (100%)"
  has "go: intake done, logged with the minutes since the start" "$(hk "$A" go done intake "Night trains: problem fit 40%")" "GO intake done at +"
  # --- the idea bank: reachable (a fixture), then unreachable
  o=$(cd "$A" && HK_GH="$R/gh-ok/gh" bash "$HK" ideas 2>&1); has "ideas: the bank's ranking is printed" "$o" "1. R1-01 Night Train (overall 4.6)"
  has "ideas: the event's theme finds its idea" "$(printf '%s\n' "$o" | sed -n '/^Matches for this event/,$p' | sed -n 2p)" "R1-01-night-train.md"
  (cd "$A" && git check-ignore -q .hackathon/ref/Hack-Ideas/General/RANKING-round1.md) && P "ideas: the private bank can't be committed" || F "ideas: the private bank can't be committed"
  rm -rf "$A/.hackathon/ref/Hack-Ideas"; o=$(cd "$A" && HK_GH="$R/gh-down/gh" bash "$HK" ideas 2>&1; echo "rc=$?")
  has "ideas: an unreachable bank is one line, and kickoff goes on" "$o" "isn't reachable through gh"; has "ideas: ...exit 0" "$o" "rc=0"
  # --- go: ideas (the judge's pitch gate on a candidate, ONE question, the human's answer)
  has "go: a candidate passes the pitch gate" "$(hk "$A" pitch-check "For students who miss the cheap trains, Railmate lets them book in one message." "students" "missing the cheap trains" "book in one message")" "PITCH OK"
  hk "$A" go ask "Railmate" >/dev/null; has "go: the default pick is refused while the human can still answer" "$(hk "$A" go pick --default)" "still has"
  has "go: the human's pick ends the ideas phase" "$(hk "$A" go pick "1: Railmate")" "GO ideas done at +"
  # --- go: plan (the planner's PLAN.md, stubbed), tasks with their own files
  printf '## Event\n- Name / dates: Rehearsal\n- Sponsor or required tech: Verda\n- Demo slot (minutes of demo + minutes of Q&A): 3 + 1\n## Plan\n- One-line pitch (one sentence): For students who miss the cheap trains, Railmate books the trip in one message.\n- User (exactly one): students\n- Pain (exactly one): missing the cheap trains\n- Action (the one thing they do in the demo): book the trip in one message\n- Demo path (3-5 steps a judge will see): 1. open `web/page.js` 2. the plan from `api/plan.js`\n- Stack: Vite (React) on Render\n- UI owner: @ben\n- Live URL: http://localhost:3000\n- Milestones (clock time): [ ] M1 deployed skeleton  [ ] M2 vertical slice\n## Cut list (not building)\n' > "$A/.hackathon/PLAN.md"; cp "$A/.hackathon/PLAN.md" "$B/.hackathon/PLAN.md"
  has "plan: the pitch gate passes" "$(hk "$A" pitch-check)" "PITCH OK"
  hk "$A" add t1-api "files: api/; do: the plan route; done: it answers" >/dev/null; hk "$A" add t2-web "files: web/; do: the page; done: it renders" >/dev/null; hk "$A" add t3-share "files: share/; do: share a trip; done: link works" >/dev/null
  o=$(hk "$A" go done plan "3 tasks: posted for claims"); has "go: plan done" "$o" "GO plan done at +"
  case $o in *WARN*) F "plan: a first task for each teammate" "$o";; *) P "plan: a first task for each teammate (no warning)";; esac
  # --- two teammates claim separate tasks; the same task can't be claimed twice
  has "claim: ann takes t1-api" "$(hk "$A" claim t1-api)" "CLAIMED t1-api"; has "claim: ben takes t2-web" "$(hk "$B" claim t2-web)" "CLAIMED t2-web"
  has "claim: ben can't take ann's task" "$(hk "$B" claim t1-api)" "TAKEN by @ann"
  o=$(board); case $o in *"| t1-api | @ann | doing"*"| t2-web | @ben | doing"*) P "claim: the board has both owners";; *) F "claim: the board has both owners" "$o";; esac
  # --- go: design (the designer's DESIGN.md, stubbed) and ready
  has "go: design isn't done before the lock" "$(hk "$B" go done design "calm")" "isn't LOCKED"
  printf '# Design\nStatus: LOCKED\nDirection: calm, one accent\n' > "$B/.hackathon/DESIGN.md"; cp "$B/.hackathon/DESIGN.md" "$A/.hackathon/"
  has "go: design done once DESIGN.md is LOCKED" "$(hk "$B" go done design "calm, UI owner @ben")" "GO design done at +"
  # --- go: scaffold (Hack Design and the deploy, stubbed): a shell picked from the idea, on its own branch, the URL into PLAN.md
  mkdir -p "$B/.design/shells/agent-console"; printf '# agent-console\n\n## Data to replace\n- the product name\n' > "$B/.design/shells/agent-console/SHELL.md"
  o=$(cd "$B" && HK_NPM="$R/npm-stub" bash "$HK" scaffold plan 2>&1); has "scaffold: a shell is picked from the idea, and it says why" "$o" "SCAFFOLD shell: agent-console (picked: its use-when matches"
  o=$(cd "$B" && HK_NPM="$R/npm-stub" bash "$HK" scaffold init 2>&1); has "scaffold: the shell lands on branch t1-skeleton" "$o" "SCAFFOLDED: agent-console, on branch t1-skeleton"
  has "scaffold: a second run won't overwrite the app" "$(cd "$B" && HK_NPM="$R/npm-stub" bash "$HK" scaffold init 2>&1)" "refused: the project already has app files"
  o=$(cd "$B" && HK_DEPLOY_CMD="echo Production: https://rehearsal.example.app" bash "$HK" scaffold ship 2>&1); has "scaffold: shipped, the URL is in PLAN.md and the GO line is logged" "$o$(grep 'Live URL' "$B/.hackathon/PLAN.md")" "- Live URL: https://rehearsal.example.app"
  (cd "$B" && git switch -q main 2>/dev/null && git merge -q --no-edit t1-skeleton >/dev/null 2>&1); cp "$B/.hackathon/PLAN.md" "$A/.hackathon/PLAN.md"
  n=$(date +%s); o=$(cd "$A" && HK_GH="$R/gh-ok/gh" bash "$HK" team-check 2>&1; echo "rc=$?"); n=$(( $(date +%s) - n ))
  has "team-check: one OK or FIX line per check" "$o" "OK   git:"; has "team-check: never fails the session" "$o" "rc=0"
  [ "$n" -lt 30 ] && P "team-check: under 30 s (${n}s)" || F "team-check: under 30 s" "${n}s"
  has "go: ready done" "$(hk "$A" go done ready "$(printf '%s\n' "$o" | grep -c '^FIX') to fix")" "GO ready done at +"
  hk "$A" sync >/dev/null; has "go: all six phases done; a re-run skips them" "$(hk "$A" go)" "all six phases are done"
  is "go: six GO lines on the board" "$(blog | grep -cE ' GO (intake|ideas|plan|design|scaffold|ready) done at \+[0-9]+m: ')" 6
  is "go: the summary is six lines" "$(hk "$A" go summary | wc -l | tr -d ' ')" 6
  # --- 5.13.1: the route by impact, the steps file, the advisor's brief, the orchestrator's tick
  has "route: a task's model by impact, with the reason" "$(hk "$A" route explain t3-share)" "ROUTE t3-share"
  has "smoke: the steps file is written from the demo path" "$(hk "$A" smoke init)" "wrote .hackathon/demo-steps.md"
  has "advisor: the brief has the idea and the board" "$(hk "$A" brief --advisor)" "## Board"
  has "orch: the tick is for the orchestrator's agent only" "$(hk "$B" orch tick)" "nobody orchestrates"
  # --- hooks: what every session, prompt and tool call runs must never fail
  rc=0; for h in session-start prompt posttool peek; do (cd "$A" && printf '{"tool_name":"Bash","hook_event_name":"x"}' | bash "$HK" $h >/dev/null 2>&1) || rc=$?; done
  is "hooks: session-start, prompt, posttool and peek exit 0" "$rc" 0
  # --- the build: sponsor tech on the demo path
  mkdir -p "$A/api" "$A/web"; printf 'import { Verda } from "verda-client";\nexport const plan = () => new Verda().plan();\n' > "$A/api/plan.js"; printf 'export default function Page() { return null }\n' > "$A/web/page.js"
  has "sponsor-check: the sponsor's SDK on the demo path is LOAD-BEARING" "$(hk "$A" sponsor-check)" "LOAD-BEARING  Verda"
  # --- the first green, the backup video
  has "demo: the first DEMO GREEN" "$(hk "$A" demo green http://localhost:3000)" "DEMO GREEN logged"
  [ "$prof" = qualifier ] && has "qualifier: after the first green, record the backup video" "$(hk "$A" clock)" "record the backup demo video WITH sound"
  has "demo: the backup video is recorded" "$(hk "$A" demo recorded out/demo.mp4)" "DEMO RECORDED logged"
  # --- the clock passes the feature stop
  freeze=$(hk "$A" config get freeze_at); fmt $(( now + (freeze - 30) * 60 + 59 )) > "$A/.hackathon/deadline"; cp "$A/.hackathon/deadline" "$B/.hackathon/"
  has "clock: past the feature stop (${freeze}m before the deadline)" "$(hk "$A" clock)" "FEATURE FREEZE"
  has "stop: a feature claim is refused" "$(hk "$B" claim t3-share)" "FEATURE STOP: t3-share not claimed"
  case $(hk "$A" next) in *"hk claim t3-share"*) F "stop: hk next doesn't offer what the stop refuses" "$(hk "$A" next)";; *"feature stop"*) P "stop: hk next doesn't offer what the stop refuses";; *) F "stop: hk next says why nothing is claimable" "$(hk "$A" next)";; esac
  hk "$A" add fix-pay "files: api/pay.js; do: fix step 2" >/dev/null; has "stop: a fix isn't claimable while the demo is green" "$(hk "$B" claim fix-pay)" "the demo isn't RED"
  hk "$A" demo red "step 2 pay 500" >/dev/null; has "stop: the fix is in ann's files, so ben is refused (collision)" "$(hk "$B" claim fix-pay)" "COLLISION: fix-pay overlaps"
  has "stop: a fix for a RED demo is claimed by the files' owner" "$(hk "$A" claim fix-pay)" "CLAIMED fix-pay"
  hk "$A" done fix-pay api/pay.js:1 --no-gate >/dev/null; has "demo: green again" "$(hk "$A" demo green http://localhost:3000)" "DEMO GREEN logged"
  # --- the pitch kit and the rehearsal
  { echo "# Pitch: Railmate"; echo; echo "## Script"; echo "- 0:00-0:20 Opening: Maya missed the last cheap train home."; echo "- 0:20-2:10 Live demo: one message books the trip."; echo "- 2:10-2:35 Why now: models read timetables."; echo "- 2:35-3:00 The ask: send us north."; echo
    echo "## Q&A"; n=1; while [ $n -le 10 ]; do echo "$n. Q: Question $n? A: Answer $n."; n=$((n + 1)); done; echo "Not built (room to grow is judged):"; echo "- Refunds: how we'd add it: the same agent reads the rules."; echo
    echo "## Commercial line"; echo "Rail operators pay per booking (estimate: 2 EUR saved per ticket)."; echo; echo "## Backup video shots"; n=1; while [ $n -le 5 ]; do echo "$n. Shot $n."; n=$((n + 1)); done; } > "$A/.hackathon/PITCH.md"
  has "pitch: the kit passes hk pitch check" "$(hk "$A" pitch check)" "PITCH KIT OK: script to 3:00 of 3:00"
  o=$(cd "$A" && HK_PITCH_FAST=1 bash "$HK" pitch time 2>&1); has "pitch: the timer warns at halfway and ends" "$o" "HALFWAY: 1:30 left."
  o=$(blog); has "demo: GREEN, RECORDED and REHEARSED are all on the board" "$(printf '%s\n' "$o" | grep -c -E 'DEMO (GREEN|RECORDED|REHEARSED)' | sed 's/^/n=/')" "n=4"
  [ "$prof" = qualifier ] && { case $(hk "$A" clock) in *QUALIFIER*) F "qualifier: the day's milestones are all done" "$(hk "$A" clock)";; *) P "qualifier: the day's milestones are all done";; esac; }
  # --- judge-me (the judge's line, stubbed): progress lines are FYI for the team
  hk "$B" peek >/dev/null; (cd "$B" && printf '{"tool_name":"Bash"}' | bash "$HK" posttool >/dev/null 2>&1)
  hk "$A" log "JUDGE-ME 4/5: a night-train booker for students; top gap: @ben's page has no empty state" >/dev/null; hk "$B" _bgfetch >/dev/null 2>&1
  is "judge-me: its line reaches the team without interrupting anyone" "$(cd "$B" && printf '{"tool_name":"Bash"}' | bash "$HK" posttool 2>&1)" ""
  has "judge-me: ...and is there at the next prompt" "$(hk "$B" peek)" "JUDGE-ME 4/5"
  is "done: both builders finish; nothing is left claimed" "$(hk "$A" done t1-api api/plan.js:1 --no-gate >/dev/null; hk "$B" done t2-web web/page.js:1 --no-gate >/dev/null; board | grep -c '| doing |')" 0
}

flow "$HOURS" qualifier "${HOURS}h"
[ -n "$QUICK" ] || flow 72 sprint 3d

# --- the extension seam, on a copy of the engine (the real bin/ext is never written to)
TAG=ext; mkdir -p "$R/plug/bin/ext"; cp "$HK" "$R/plug/bin/hk"; printf '#!/bin/sh\necho "REHEARSAL-EXT $HK_DIR $*"\n' > "$R/plug/bin/ext/zz-rehearsal"; chmod +x "$R/plug/bin/ext/zz-rehearsal"
has "seam: a file in bin/ext runs as hk <name>, with its arguments" "$(cd "$R/${HOURS}h/ann" && HK_PLUGIN_ROOT= bash "$R/plug/bin/hk" zz-rehearsal a b 2>&1)" "REHEARSAL-EXT $(cd "$R/${HOURS}h/ann" && pwd -P)/.hackathon a b"
# --- each teammate extension that is installed: switched off, it prints one line and exits 0
for x in originality kit demo-video env demo-guard pulse showcase ${HK_EXTRAS_ALSO:-}; do k=$x; a=; case $x in kit) k=kits; a=check;; demo-video) k=demo_video;; demo-guard) k=demo_guard;; originality) a="a rehearsal idea";; esac
  if [ -f "$PLUGIN/bin/ext/$x" ] && [ -x "$PLUGIN/bin/ext/$x" ]; then
    hk "$R/${HOURS}h/ann" config set "$k=off" >/dev/null; o=$(cd "$R/${HOURS}h/ann" && bash "$HK" $x $a 2>&1 </dev/null; echo "rc=$?"); hk "$R/${HOURS}h/ann" config set "$k=on" >/dev/null
    case $o in *"rc=0") [ "$(printf '%s\n' "$o" | sed '$d' | grep -c .)" = 1 ] && P "hk $x: switched off ($k=off), one line and exit 0" || F "hk $x: switched off, it must print exactly one line" "$o";; *) F "hk $x: switched off, it must exit 0" "$o";; esac
  else printf 'SKIP  %-3s %s\n' "$TAG" "hk $x: not installed"; fi; done
E=$(( $(date +%s) - T0 )); TAG=all
[ "$E" -lt "$MAX" ] && P "the whole rehearsal took ${E}s (under $MAX)" || F "the whole rehearsal must take under $MAX s" "${E}s"
echo "REHEARSAL: $pass passed, $fail failed in ${E}s (${HOURS} hours with profile qualifier$([ -n "$QUICK" ] || echo ', then 3 days with profile sprint'); stub agents, no network)"
[ "$fail" = 0 ]
