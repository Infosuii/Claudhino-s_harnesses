#!/bin/bash
# usage: run.sh <plugin dir> <workdir>   times the per-event hook commands (ms, mean of 5)
P=$1; W=$2; cd "$W/alice" || exit 1
export HK_NO_CLAUDE_CLI=1 HK_ROOT=$PWD CLAUDE_PROJECT_DIR=$PWD GIT_CONFIG_GLOBAL=$W/gc GIT_CONFIG_NOSYSTEM=1 HK_NET_TIMEOUT=2
t(){ local name=$1; shift; local s e i sum=0
  for i in 1 2 3 4 5; do s=$(perl -MTime::HiRes=time -e 'printf "%d", time()*1000'); "$@" >/dev/null 2>&1 </dev/null; e=$(perl -MTime::HiRes=time -e 'printf "%d", time()*1000'); sum=$((sum+e-s)); done
  printf '%-28s %5d ms\n' "$name" $((sum/5)); }
HK="bash $P/bin/hk"
t "prompt (clock+peek)" $HK prompt
t "peek" $HK peek
t "clock --quiet" $HK clock --quiet-unless-late
t "posttool" $HK posttool
t "pretool(Edit)" bash -c "echo '{\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$PWD/a\"}}' | $HK pretool"
t "session-start" $HK session-start
t "rules" $HK rules
t "status" $HK status
t "board" $HK board
t "next" $HK next
t "digest" $HK digest --since 600m
t "doctor" $HK doctor
t "cost" $HK cost
t "hhw prompt" bash $P/bin/hhw prompt
t "hhw post" bash -c "echo '{\"tool_name\":\"Bash\"}' | bash $P/bin/hhw post"
t "hhw guard" bash -c "echo '{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"ls\"}}' | bash $P/bin/hhw guard"
t "claim t1 (write)" $HK claim t1
t "release t1 (write)" $HK release t1
