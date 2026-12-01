#!/bin/bash
# usage: setup.sh <plugin dir> <workdir> <ntasks>  -> a project + bare remote + 2 clones (alice, bob), N tasks on the board
P=$1; W=$2; N=${3:-50}
rm -rf "$W"; mkdir -p "$W"; cd "$W"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t GIT_CONFIG_GLOBAL=$W/gc GIT_CONFIG_NOSYSTEM=1 HK_NO_CLAUDE_CLI=1
git config --global init.defaultBranch main
git init -q seed && cd seed && echo x > a && git add -A && git commit -qm i && cd ..
git init -q --bare remote.git && cd seed && git remote add origin ../remote.git && git push -q origin main && cd ..
for n in alice bob; do git clone -q remote.git $n; (cd $n && HK_ROOT=$PWD bash "$P/bin/hk" install-project --mcp none >/dev/null 2>&1; git add -A; git commit -qm hk >/dev/null; git push -q origin main); done
(cd alice && HK_ROOT=$PWD bash "$P/bin/hk" init Alice >/dev/null 2>&1); (cd bob && git pull -q && HK_ROOT=$PWD bash "$P/bin/hk" init Bob >/dev/null 2>&1)
cd alice; WT=.hackathon/state
# bulk-add N tasks directly (fast), then commit+push the state branch once
i=0; while [ $i -lt "$N" ]; do echo "| t$i | - | todo | - | files: src/m$i/; done: ok |"; i=$((i+1)); done >> $WT/BOARD.md
i=0; while [ $i -lt "$N" ]; do echo "$(date -u +%H:%M) @alice DONE x$i -> ref"; i=$((i+1)); done >> $WT/LOG.md
(cd $WT && git add -A && git commit -qm bulk && git push -q origin hackathon-state)
echo ready
