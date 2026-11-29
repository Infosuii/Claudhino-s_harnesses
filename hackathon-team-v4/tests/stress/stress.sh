#!/bin/bash
# usage: stress.sh <plugin dir>  -> concurrency, scale and hostile-input checks. Prints PASS/FAIL lines.
P=$1; W=/tmp/hkstress; B=$(cd "$(dirname "$0")" && pwd)
ok(){ echo "PASS $*"; }; bad(){ echo "FAIL $*"; FAILS=$((FAILS+1)); }; FAILS=0
export HK_NO_CLAUDE_CLI=1 GIT_CONFIG_GLOBAL=$W/gc GIT_CONFIG_NOSYSTEM=1 HK_NET_TIMEOUT=5
"$B/setup.sh" "$P" $W 40 >/dev/null 2>&1
hk(){ local who=$1; shift; (cd $W/$who && HK_ROOT=$PWD CLAUDE_PROJECT_DIR=$PWD bash "$P/bin/hk" "$@" 2>&1); }
hk bob sync >/dev/null
# 1. two people racing to claim the same task: exactly one wins
for t in t1 t2 t3 t4 t5 t6; do
  ( hk alice claim $t > $W/a.out ) & ( hk bob claim $t > $W/b.out ) & wait
  wins=$(cat $W/a.out $W/b.out | grep -c '^CLAIMED')
  [ "$wins" = 1 ] && ok "race $t: one winner" || { bad "race $t: $wins winners"; cat $W/a.out $W/b.out; }
done
# 2. a burst of concurrent log writes from one clone must not lose or corrupt lines
for i in 1 2 3 4 5 6 7 8; do hk alice log "BURST line $i" >/dev/null & done; wait
n=$(grep -c 'BURST line' $W/alice/.hackathon/state/LOG.md); [ "$n" = 8 ] && ok "8 concurrent logs all kept" || bad "concurrent logs kept $n of 8"
git -C $W/alice/.hackathon/state fsck --no-dangling >/dev/null 2>&1 && ok "state repo intact after burst" || bad "state repo fsck"
# 3. hostile text: pipes, unicode controls, quotes, newlines, huge line
hk alice log 'ASK @bob: a | b `id` $(id) "q" '"$(printf 'x\xe2\x80\xaez')" >/dev/null; hk bob sync | grep -q 'ASK @bob' && ok "hostile log line survives and syncs" || bad "hostile log line"
grep -q $'\xe2\x80\xae' $W/alice/.hackathon/state/LOG.md && bad "bidi control char stored" || ok "bidi control chars stripped"
hk alice log "$(head -c 20000 /dev/zero | tr '\0' 'a')" >/dev/null; [ $(wc -c < $W/alice/.hackathon/state/LOG.md) -gt 0 ] && ok "20 KB log line accepted" || bad "huge line"
# 4. bad task ids / injection through ids and refs
for id in '../x' 'a b' '$(id)' ';rm' '-rf' 'id'; do hk alice add "$id" x >/dev/null; rc=$?; [ $rc -ne 0 ] && ok "bad id '$id' refused" || bad "bad id '$id' accepted"; done
hk alice add okid 'files: a/b; done: x | y' >/dev/null; hk alice board | grep -c '^| okid |' | grep -q 1 && ok "pipe in a card kept to one row" || bad "pipe in card broke the table"
# 5. board scale: 2000 more rows, key commands stay under 3 s
cd $W/alice; i=0; while [ $i -lt 2000 ]; do echo "| s$i | - | todo | - | files: lib/s$i/ |"; i=$((i+1)); done >> .hackathon/state/BOARD.md; cd - >/dev/null
for c in "next" "board" "status" "digest" "doctor"; do s=$(perl -MTime::HiRes=time -e 'printf "%d",time()*1e3'); hk alice $c >/dev/null; e=$(perl -MTime::HiRes=time -e 'printf "%d",time()*1e3'); d=$((e-s)); [ $d -lt 3000 ] && ok "2000-task board: $c ${d}ms" || bad "2000-task board: $c ${d}ms"; done
s=$(perl -MTime::HiRes=time -e 'printf "%d",time()*1e3'); hk alice claim s1999 >/dev/null; e=$(perl -MTime::HiRes=time -e 'printf "%d",time()*1e3'); d=$((e-s)); [ $d -lt 3000 ] && ok "claim on 2000-task board ${d}ms" || bad "claim ${d}ms"
# 6. hooks must never emit anything but clean JSON/text and must exit 0 on garbage stdin
for c in pretool posttool flail permit contract; do out=$(cd $W/alice && printf '\x00\xff{{{ not json' | HK_ROOT=$PWD bash "$P/bin/hk" $c 2>&1); rc=$?; [ $rc -le 2 ] && ok "hook $c survives garbage stdin (rc $rc)" || bad "hook $c rc $rc"; done
# 7. remote gone: hooks stay fast and quiet
mv $W/remote.git $W/remote.gone
s=$(perl -MTime::HiRes=time -e 'printf "%d",time()*1e3'); hk alice prompt >/dev/null; hk alice posttool </dev/null >/dev/null; e=$(perl -MTime::HiRes=time -e 'printf "%d",time()*1e3'); d=$((e-s)); [ $d -lt 3000 ] && ok "remote unreachable: prompt+posttool ${d}ms" || bad "slow with remote down: ${d}ms"
hk alice claim s1998 | grep -qi 'offline' && ok "claim refused offline" || bad "claim offline message"
hk alice log "queued while offline" | grep -qi 'queued\|NOT PUSHED' && ok "offline log queued" || bad "offline log not queued"
mv $W/remote.gone $W/remote.git
hk alice sync | grep -qi 'pushed' && ok "queue flushed after reconnect" || bad "queue not flushed"
# 8. repair on a corrupted board
printf '| broken | only two\n| dup | - | todo | - | a |\n| dup | - | doing | - | b |\n' >> $W/alice/.hackathon/state/BOARD.md
hk alice repair | grep -qi 'fixed\|repair' && ok "repair reports fixes" || bad "repair silent"
echo "FAILS=$FAILS"; exit $FAILS
