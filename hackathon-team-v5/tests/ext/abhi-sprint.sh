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

echo; echo "abhi-sprint.sh: passed $pass, failed $fail"; [ "$fail" = 0 ]
