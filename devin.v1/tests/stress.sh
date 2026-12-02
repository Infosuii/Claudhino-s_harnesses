#!/usr/bin/env bash
# Stress test: 4 Devin-hook agents + 4 Claude-hook agents on clones of one remote.
set -u
P=$(cd "$(dirname "$0")/.." && pwd); HK=$P/bin/hk; HKD=$P/bin/hkd
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
N_TASKS=${N_TASKS:-24}; N_LOGS=${N_LOGS:-10}
pass=0; fail=0; ok(){ pass=$((pass+1)); echo "ok   $1"; }; no(){ fail=$((fail+1)); echo "FAIL $1${2:+ :: $2}"; }
AG="d1 d2 d3 d4 c1 c2 c3 c4"
git init -q --bare "$T/remote.git"
git init -q "$T/seed" && cd "$T/seed" && git config user.email s@s && git config user.name s && echo hi > a && git add a && git commit -qm init && git branch -M main && git remote add origin "$T/remote.git" && git push -q origin main && git -C "$T/remote.git" symbolic-ref HEAD refs/heads/main
for a in $AG; do git clone -q "$T/remote.git" "$T/$a"; git -C "$T/$a" config user.email "$a@t"; git -C "$T/$a" config user.name "$a"; done
hk(){ local a=$1; shift; ( cd "$T/$a" && HK_FETCH_EVERY=0 bash .hackathon/bin/hk "$@" ); }
hook(){ local a=$1; shift; case $a in d*) ( cd "$T/$a" && HK_ROOT="$T/$a" bash "$HKD" "$@" );; c*) shift; ( cd "$T/$a" && HK_ROOT="$T/$a" CLAUDE_PROJECT_DIR="$T/$a" bash "$HK" "$@" );; esac; }
rlog(){ git -C "$T/seed" fetch -q origin "+refs/heads/hackathon-state:refs/remotes/origin/hackathon-state" && git -C "$T/seed" show origin/hackathon-state:LOG.md; }
rboard(){ git -C "$T/seed" fetch -q origin "+refs/heads/hackathon-state:refs/remotes/origin/hackathon-state" && git -C "$T/seed" show origin/hackathon-state:BOARD.md; }

echo "# setup: 8 agents install + join concurrently"
for a in $AG; do HK_ROOT="$T/$a" bash "$HK" install-project --mcp none >/dev/null 2>&1; done
hk d1 init d1 > "$T/init.d1" 2>&1 || no "d1 init" "$(tail -2 "$T/init.d1")"
for a in d2 d3 d4 c1 c2 c3 c4; do hk $a init $a > "$T/init.$a" 2>&1 & done; wait
bad=0; for a in d2 d3 d4 c1 c2 c3 c4; do [ -f "$T/$a/.hackathon/state/BOARD.md" ] || bad=$((bad+1)); done
[ $bad = 0 ] && ok "all 7 joined the board concurrently" || no "concurrent join" "$bad failed"

echo "# claim race: $N_TASKS tasks x 8 agents at once"
for i in $(seq 1 $N_TASKS); do hk d1 add t$i "files: f$i; done: x" >/dev/null; done
for a in $AG; do hk $a sync >/dev/null 2>&1; done
shuffle(){ if command -v shuf >/dev/null 2>&1; then shuf; else awk -v s="$RANDOM" 'BEGIN { srand(s) } { print rand() "\t" $0 }' | sort -n | cut -f2-; fi; }   # macOS has no shuf
for a in $AG; do ( for i in $(seq 1 $N_TASKS | shuffle); do hk $a claim t$i 2>&1 | head -1; done > "$T/claims.$a" ) & done; wait
b=$(rboard); dup=0; unowned=0
for i in $(seq 1 $N_TASKS); do
  w=$(cat "$T"/claims.* | grep -cE "^(CLAIMED|TOOK-OVER) t$i( |$|:)")
  [ "$w" = 1 ] || dup=$((dup+1))
  printf '%s\n' "$b" | grep -E "^\| t$i \|" | grep -q '@' || unowned=$((unowned+1))
done
[ $dup = 0 ] && ok "exactly one CLAIMED per task" || no "claim winners" "$dup tasks with !=1 winner"
[ $unowned = 0 ] && ok "every task owned on remote" || no "remote owners" "$unowned unowned"
for i in $(seq 1 $N_TASKS); do o=$(printf '%s\n' "$b" | grep -E "^\| t$i \|" | grep -o '@[a-z0-9]*' | head -1); w=$(grep -lE "^CLAIMED t$i( |$|:)" "$T"/claims.* | sed 's/.*claims\.//'); [ "@$w" = "$o" ] || { no "winner matches board t$i" "$w vs $o"; break; }; done
echo "  claims per agent: $(for a in $AG; do printf '%s=%s ' $a "$(grep -c '^CLAIMED' "$T/claims.$a")"; done)"

echo "# log flood: 8 x $N_LOGS concurrent lines"
for a in $AG; do ( for j in $(seq 1 $N_LOGS); do hk $a log "STRESS $a-$j" >/dev/null 2>&1; done ) & done; wait
for a in $AG; do hk $a sync >/dev/null 2>&1; done
c=$(rlog | grep -c 'STRESS '); [ "$c" = $((8*N_LOGS)) ] && ok "all $c log lines on remote" || no "log lines" "$c of $((8*N_LOGS))"

echo "# cross-dialect events"
hk d1 add dep1 "files: x" >/dev/null; hk d1 add after1 "files: y" --after dep1 >/dev/null
for a in $AG; do hk $a sync >/dev/null 2>&1; done
hk c1 claim dep1 >/dev/null 2>&1; hk d2 claim after1 >/dev/null 2>&1; hk d2 _bgfetch >/dev/null 2>&1; echo '{}' | hook d2 UserPromptSubmit peek >/dev/null 2>&1
hk c1 done dep1 dep1:1 >/dev/null 2>&1; hk d2 _bgfetch >/dev/null 2>&1
o=$(printf '{"tool_name":"exec","tool_input":{"command":"ls"}}' | hook d2 PostToolUse posttool)
printf '%s' "$o" | python3 -c 'import json,sys; j=json.load(sys.stdin); assert "TEAM URGENT" in j["hookSpecificOutput"]["additionalContext"]' 2>/dev/null && ok "devin posttool JSON carries the urgent event" || no "devin posttool JSON" "$o"
case $o in *DONE*dep1*) ok "claude DONE reaches devin mid-task";; *) o2=$(echo '{}' | hook d2 UserPromptSubmit peek); case $o2 in *dep1*) ok "claude DONE reaches devin (next prompt)";; *) no "claude->devin DONE" "$o | $o2";; esac;; esac
hk c2 _bgfetch >/dev/null 2>&1; echo '{}' | hook c2 UserPromptSubmit peek >/dev/null 2>&1
hk d3 log "ASK @c2: which port?" >/dev/null 2>&1; hk c2 _bgfetch >/dev/null 2>&1
o=$(printf '{"tool_name":"Bash","tool_input":{"command":"ls"}}' | hook c2 PostToolUse posttool; echo '{}' | hook c2 UserPromptSubmit peek)
case $o in *ASK*c2*) ok "devin ASK reaches claude";; *) no "devin->claude ASK" "$o";; esac

echo "# hook JSON validity under load (all agents, parallel)"
for a in $AG; do ( for k in 1 2 3; do
  for ev in "PreToolUse pretool" "PostToolUse posttool" "UserPromptSubmit peek" "SessionStart session-start" "Stop autostop" "PermissionRequest permit"; do
    tool=exec; [ ${a:0:1} = c ] && tool=Bash
    printf '{"tool_name":"%s","tool_input":{"command":"echo %s","file_path":"%s/f1"}}' $tool $k "$T/$a" | hook $a $ev 2>/dev/null
  done; done > "$T/hooks.$a" ) & done; wait
badj=0; leak=0
for a in $AG; do while IFS= read -r l; do [ -z "$l" ] && continue
  case $l in '{'*) printf '%s' "$l" | python3 -c 'import json,sys; json.load(sys.stdin)' 2>/dev/null || badj=$((badj+1))
     case $a in d*) case $l in *permissionDecision*|*'"behavior"'*) leak=$((leak+1));; esac;; esac;; esac
  done < "$T/hooks.$a"; done
[ $badj = 0 ] && ok "every JSON line parses" || no "hook JSON" "$badj bad lines"
[ $leak = 0 ] && ok "no Claude dialect in Devin hook output" || no "dialect leak" "$leak"
dplain=0; for a in d1 d2 d3 d4; do grep -qv '^{' "$T/hooks.$a" && grep -v '^{' "$T/hooks.$a" | grep -q . && dplain=$((dplain+1)); done
[ $dplain = 0 ] && ok "Devin hooks emit JSON only" || no "Devin plain-text output" "$dplain agents"

echo "# collision guard across dialects"
hk c3 log "CLAIM-FILE src/shared.ts" >/dev/null 2>&1; hk d4 sync >/dev/null 2>&1
o=$(printf '{"tool_name":"edit","tool_input":{"file_path":"%s/src/shared.ts"}}' "$T/d4" | hook d4 PreToolUse pretool)
case $o in *'"decision":"block"'*COLLISION*) ok "devin edit blocked on claude's CLAIM-FILE";; *) no "collision devin" "$o";; esac
hk d1 log "CLAIM-FILE src/other.ts" >/dev/null 2>&1; hk c4 sync >/dev/null 2>&1
o=$(printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/src/other.ts"}}' "$T/c4" | hook c4 PreToolUse pretool)
case $o in *permissionDecision*deny*COLLISION*) ok "claude edit blocked on devin's CLAIM-FILE";; *) no "collision claude" "$o";; esac

echo "# concurrent done"
for a in $AG; do ( for i in $(seq 1 $N_TASKS); do grep -qE "^CLAIMED t$i( |$|:)" "$T/claims.$a" && hk $a done t$i "f$i:1" >/dev/null 2>&1; done ) & done; wait
b=$(rboard); nd=$(for i in $(seq 1 $N_TASKS); do printf '%s\n' "$b" | grep -E "^\| t$i \|" | grep -qi done || echo x; done | wc -l | tr -d ' ')   # BSD wc pads its count
[ "$nd" = 0 ] && ok "all $N_TASKS tasks done on remote" || no "done" "$nd not done"
st=0; for a in $AG; do [ -d "$T/$a/.hackathon/.lock" ] && st=$((st+1)); done
[ $st = 0 ] && ok "no stale locks" || no "stale locks" $st
echo "passed $pass, failed $fail"; [ $fail = 0 ]
