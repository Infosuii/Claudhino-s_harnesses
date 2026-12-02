#!/usr/bin/env bash
# Sanjiv's extension test: hk originality (bin/ext/originality) on a tiny fixture bank. No network, browser or keys.
# One line per check ("ok: ..." / "FAIL: ..."); exits non-zero if any check fails.
HARN=$(cd "$(dirname "$0")/../.." && pwd)
HK=$HARN/bin/hk
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
fails=0
ok(){ echo "ok: $1"; }
no(){ echo "FAIL: $1${2:+ ($2)}"; fails=$((fails + 1)); }
has(){ case $2 in *"$3"*) ok "$1";; *) no "$1" "wanted '$3' in: $(printf '%s' "$2" | tail -n 3 | cut -c1-200)";; esac; }
hasnt(){ case $2 in *"$3"*) no "$1" "did not want '$3'";; *) ok "$1";; esac; }

command -v node >/dev/null 2>&1 || { echo "FAIL: node is needed for hk originality"; exit 1; }

# a throwaway project with a fixture bank in the same markdown shapes as Hack-Ideas
P=$T/proj; mkdir -p "$P"; cd "$P" || exit 1
git init -q . && git -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
B=$P/.hackathon/ref/Hack-Ideas; mkdir -p "$B/Past-Winners" "$B/General/ideas"
cat > "$B/Past-Winners/01-fake.md" <<'MD'
# Fake winners

## FakeHack (Nowhere)

- **PillPal** (FakeHack 2026, 1st place, $5k) — a voice agent phones elderly patients every morning to confirm they took their blood pressure tablets and alerts a family member when a dose is missed. *Why it won:* a named daily pain for one user. *Tech:* speech synthesis, phone API, scheduler. [link](https://example.com/pillpal)
- **RoofRadar** (FakeHack 2026, 2nd place) — satellite imagery detects bare south-facing roofs in a city and ranks them by solar panel payback so councils can target grants. *Why it won:* a map judges understand. *Tech:* computer vision, open satellite data. [link](https://example.com/roofradar)
- **TuneTrade** (OtherHack 2025, Grand Prize) — a marketplace where touring bands swap guitar pedals with escrow and a reputation score. *Why it won:* funny and polished. *Tech:* payments, reviews. [link](https://example.com/tunetrade)
MD
cat > "$B/General/ideas/G9-test.md" <<'MD'
# G9. Test ideas

### G9-01. Dose Check
- **One-liner:** A tablet box that tells a daughter by text when her father skips his morning heart medicine.
- **Pain:** Missed doses go unnoticed for days.
- **Twist:** The box, not the patient, reports.
- **Demo moment:** The box stays shut and a phone buzzes.

### G9-02. Pedal Swap
- **One-liner:** Bands in one city lend each other guitar pedals for a gig with a deposit held until return.
- **Pain:** Pedals are expensive and idle.
MD
cat > "$B/General/RANKING-round1.md" <<'MD'
# Ranking
| Rank | ID | Idea | Overall |
|---|---|---|---|
| 1 | G9-01 | [Dose Check](ideas/G9-test.md) | **4.10** |
| 2 | G9-02 | [Pedal Swap](ideas/G9-test.md) | **3.50** |
MD
export HK_GH=false   # never let `hk ideas` reach for the network in this test

clone="A voice agent that phones elderly patients every morning to check they took their blood pressure tablets, and alerts a family member when a dose is missed."
partial="An AI voice agent that phones patients after they leave hospital to ask how recovery is going and warns the ward nurse about problems."
other="A strategy board game about stacking pancakes with friends on a rainy afternoon."

out=$(bash "$HK" originality "$clone" 2>&1); has "a near-duplicate of a winner is CLONE" "$out" "VERDICT: CLONE"
has "...and names the winner, with its link" "$out" "PillPal (FakeHack 2026)"; has "...and prints the link" "$out" "https://example.com/pillpal"
has "...and says it is a heuristic" "$out" "heuristic"
has "...and lists the closest bank idea" "$out" "G9-01 Dose Check"
out=$(bash "$HK" originality "$other" 2>&1); has "an unrelated idea is DISTINCT" "$out" "VERDICT: DISTINCT"
out=$(bash "$HK" originality "$partial" 2>&1); has "a partial overlap is OVERLAPS" "$out" "VERDICT: OVERLAPS"

# --json: valid JSON with a verdict and the lists
j=$(bash "$HK" originality "$clone" --json 2>&1)
if printf '%s' "$j" | node -e 'const j=JSON.parse(require("fs").readFileSync(0,"utf8")); if(j.verdict!=="CLONE"||!Array.isArray(j.winners)||!Array.isArray(j.ideas)||!j.heuristic) process.exit(1)' 2>/dev/null
then ok "--json is valid JSON with verdict, winners and ideas"; else no "--json is valid JSON with verdict, winners and ideas" "$(printf '%s' "$j" | head -c 200)"; fi

# off switch
out=$(HK_OFF_originality=1 bash "$HK" originality "$clone" 2>&1); rc=$?
has "HK_OFF_originality=1 disables it" "$out" "off"; hasnt "...and prints no verdict" "$out" "VERDICT"; [ "$rc" = 0 ] && ok "...and exits 0" || no "...and exits 0" "rc=$rc"

# missing bank: one line, exit 0
mv "$P/.hackathon/ref/Hack-Ideas" "$T/bank.away"
out=$(bash "$HK" originality "$clone" 2>&1); rc=$?
[ "$rc" = 0 ] && ok "a missing bank exits 0" || no "a missing bank exits 0" "rc=$rc"
n=$(printf '%s\n' "$out" | grep -c 'originality:'); [ "$n" = 1 ] && ok "...with one clear line" || no "...with one clear line" "$out"
has "...that says what to run" "$out" "hk ideas"
mv "$T/bank.away" "$P/.hackathon/ref/Hack-Ideas"

# an empty idea is a usage line, exit 0
out=$(bash "$HK" originality 2>&1); rc=$?; [ "$rc" = 0 ] && has "no idea given: one usage line, exit 0" "$out" "originality:" || no "no idea given exits 0" "rc=$rc"

# speed on the fixture
s=$(date +%s); bash "$HK" originality "$clone" >/dev/null 2>&1; e=$(date +%s)
[ $((e - s)) -lt 2 ] && ok "runs in under 2 seconds" || no "runs in under 2 seconds" "$((e - s))s"

# ---- round 2: --batch (one verdict line per idea), the time limit, and plans/TAGS.md as extra context ----
mkdir -p "$B/Events/fake/plans"
cat > "$B/Events/fake/plans/G9-02.md" <<'MD'
# Plan G9-02

## One-line pitch
For a touring drummer who needs a snare for one gig, Pedal Swap lets them borrow a local band's snare with a deposit held in escrow.

## Demo path
1. A drummer in Oulu requests a snare drum for Friday.
2. A local band approves; the deposit is held.
MD
printf '%s\n' "# TAGS" "G9-01 | Dose Check | Claude | health | Box stays shut; phone buzzes" > "$B/General/TAGS.md"
F=$T/batch.txt
printf '%s\n' "# five ideas, one per line" "Pill Phone | $clone" "Pancakes | $other" "" "$partial" > "$F"
out=$(bash "$HK" originality --batch "$F" 2>&1); rc=$?
[ "$rc" = 0 ] && ok "--batch exits 0" || no "--batch exits 0" "rc=$rc"
n=$(printf '%s\n' "$out" | grep -c '^ORIGINALITY '); [ "$n" = 3 ] && ok "--batch prints one ORIGINALITY line per idea (blank and # lines skipped)" || no "--batch prints one line per idea" "$n lines: $out"
has "--batch: the copy is CLONE, under its own name" "$out" "ORIGINALITY CLONE Pill Phone:"
has "--batch: the unrelated idea is DISTINCT" "$out" "ORIGINALITY DISTINCT Pancakes:"
has "--batch: an unnamed idea gets its first words as the name" "$out" "ORIGINALITY OVERLAPS An AI voice agent that"
long=$(printf '%s\n' "$out" | awk '{ if (length($0) > m) m = length($0) } END { print m }')
[ "$long" -lt 200 ] && ok "--batch lines stay short ($long chars at most)" || no "--batch lines stay short" "$long chars"
out=$(printf 'Pill Phone | %s\n' "$clone" | bash "$HK" originality --batch - 2>&1); has "--batch - reads stdin" "$out" "ORIGINALITY CLONE Pill Phone"
j=$(bash "$HK" originality --batch "$F" --json 2>&1)
if printf '%s' "$j" | node -e 'const a=JSON.parse(require("fs").readFileSync(0,"utf8")); if(!Array.isArray(a)||a.length!==3||a[0].verdict!=="CLONE"||a[1].verdict!=="DISTINCT") process.exit(1)' 2>/dev/null
then ok "--batch --json is an array with one verdict per idea"; else no "--batch --json is an array with one verdict per idea" "$(printf '%s' "$j" | head -c 200)"; fi
out=$(bash "$HK" originality --batch "$T/nope.txt" 2>&1); rc=$?
[ "$rc" = 0 ] && has "--batch with a missing file: one line, exit 0" "$out" "cannot read the batch file" || no "--batch missing file exits 0" "rc=$rc"
out=$(HK_OFF_originality=1 bash "$HK" originality --batch "$F" 2>&1); has "--batch honours the off switch" "$out" "off"; hasnt "...and prints no verdict" "$out" "ORIGINALITY "
# 5 ideas under 3 seconds
F5=$T/five.txt; for i in 1 2 3 4 5; do printf 'Idea %s | %s\n' "$i" "$clone"; done > "$F5"
s=$(date +%s); bash "$HK" originality --batch "$F5" >/dev/null 2>&1; e=$(date +%s)
[ $((e - s)) -lt 3 ] && ok "--batch of 5 ideas runs in under 3 seconds" || no "--batch of 5 ideas runs in under 3 seconds" "$((e - s))s"
# a ready plan is extra context: words only in its demo path find its parent bank idea
j=$(bash "$HK" originality --json "A drummer in Oulu requests a snare drum for Friday and a local band approves while the deposit is held" 2>&1)
if printf '%s' "$j" | node -e 'const j=JSON.parse(require("fs").readFileSync(0,"utf8")); if(!j.ideas||j.ideas[0].id!=="G9-02") process.exit(1)' 2>/dev/null
then ok "a ready plan's demo path finds its bank idea"; else no "a ready plan's demo path finds its bank idea" "$(printf '%s' "$j" | head -c 300)"; fi
out=$(bash "$HK" originality --batch 2>&1); has "--batch with no file: one usage line" "$out" "--batch needs a file"

# ---- hk pulse: the time-and-credits forecaster, on a fixture board and a fixed clock (HK_NOW) ----
PU=$T/pulse; mkdir -p "$PU/.hackathon/state" "$PU/.hackathon/.hh"; ( cd "$PU" && git init -q . && git -c user.email=t@t -c user.name=t commit -q --allow-empty -m init )
W=$PU/.hackathon/state
cat > "$W/BOARD.md" <<'MD'
| id | owner | status | deps | ref |
|---|---|---|---|---|
| t1 | @a | done | - | skeleton; files: app/page.tsx; done: deployed |
| t2 | @b | done | - | files: lib/data.ts; done: fixture |
| t3 | @a | done | - | files: lib/api.ts; done: api |
| t4 | @a | doing | - | files: components/Main.tsx; done: main screen |
| t5 | - | todo | - | files: app/api/scan/route.ts; done: scan |
| t6 | - | todo | - | files: components/Result.tsx; done: result |
| t7 | @b | doing | - | files: docs/extra.md; done: nice-to-have docs |
| t8 | - | todo | - | files: scripts/seed.ts; done: seed |
MD
printf '| id | size | budget |\n|---|---|---|\n| t1 | s | - |\n| t2 | m | - |\n| t3 | m | - |\n| t4 | m | - |\n| t5 | h | - |\n| t6 | m | - |\n| t7 | m | - |\n| t8 | s | - |\n' > "$W/TASKMETA.md"
printf '| id | usage | tokens | limits |\n|---|---|---|---|\n| @a | - | opus:900000:5000000 sonnet:100000:900000 | 5h:62:1796310000 |\n| @b | - | sonnet:300000:2000000 | 5h:62:1796310000 |\n' > "$W/COST.md"
printf '| id | seen |\n|---|---|\n| @a | 1796301600 |\n| @b | 1796299500 |\n' > "$W/SEEN.md"
cat > "$W/LOG.md" <<'MD'
# 2026-12-03
09:05 @a CLAIMED t1
09:40 @a DONE t1 -> done (usage: out 40k, in 900k)
09:45 @b CLAIMED t2
10:30 @b DONE t2 -> ok (usage: out 210k, in 3M)
10:35 @a CLAIMED t3
11:20 @a DONE t3 -> ok (usage: out 90k, in 1M)
11:25 @a CLAIMED t4
11:50 @b CLAIMED t7
MD
printf '2026-12-03T17:00\n' > "$PU/.hackathon/deadline"; printf '2026-12-03T09:00\n' > "$PU/.hackathon/start"
printf '# Plan\n## Plan\n- Demo path (3-5 steps a judge will see):\n  1. open app/page.tsx screen\n  2. paste a link, components/Main.tsx shows the scan from app/api/scan/route.ts\n  3. components/Result.tsx shows the verdict\n- Stack: x\n' > "$PU/.hackathon/PLAN.md"
# 2026-12-03 13:00 UTC = 1796302800; the fixture's local time is UTC
LOGF=$T/pulse-logged.txt; STUB=$T/hk-stub; printf '#!/bin/sh\ncase "$1" in log) echo "$2" >> "%s";; esac\nexit 0\n' "$LOGF" > "$STUB"; chmod +x "$STUB"
pulse(){ ( cd "$PU" && TZ=UTC HK_NOW=${NOW:-1796302800} HK_DIR=$PU/.hackathon HK_ROOT=$PU HK_BIN=${PBIN:-$STUB} HK_FREEZE_AT=60 "$@" ); }
PX=$HARN/bin/ext/pulse
pj(){ pulse node "$PX" --json --no-log 2>&1; }
jq1(){ node -e 'const j=JSON.parse(process.argv[1]); const r=eval(process.argv[2]); process.stdout.write(String(r))' "$1" "$2" 2>/dev/null; }

out=$(pulse node "$PX" --no-log 2>&1); rc=$?
[ $rc = 0 ] && ok "hk pulse exits 0" || no "hk pulse exits 0" "rc=$rc"
has "pulse prints the status line with elapsed and time to the stop" "$out" "PULSE CRITICAL  +4h00m in, 4h00m to the deadline, 3h00m to the feature stop (16:00)"
j=$(pj)
[ "$(jq1 "$j" 'j.time.donePts+"/"+j.time.totalPts')" = "5/16" ] && ok "points: s=1 m=2 h=4, 5 of 16 done" || no "points: s=1 m=2 h=4, 5 of 16 done" "$(jq1 "$j" 'JSON.stringify(j.time)')"
[ "$(jq1 "$j" 'j.time.pace')" = "1.25" ] && ok "pace is done points over elapsed hours (5 pts in 4 h = 1.25)" || no "pace is 1.25 pts/h" "$(jq1 "$j" 'j.time.pace')"
[ "$(jq1 "$j" 'j.time.demoPathRemainingPts+"/"+j.time.demoPathMinutes')" = "7/336" ] && ok "demo path left: 7 pts (a task in progress counts half) = 336 min at that pace" || no "demo path left 7 pts / 336 min" "$(jq1 "$j" 'j.time.demoPathRemainingPts+"/"+j.time.demoPathMinutes')"
[ "$(jq1 "$j" 'j.time.risk+" "+j.status')" = "critical CRITICAL" ] && ok "work that cannot finish even by the deadline is CRITICAL" || no "CRITICAL when the demo path cannot finish" "$(jq1 "$j" 'j.time.risk+" "+j.status')"
[ "$(jq1 "$j" 'j.sinks.length+" "+j.sinks[0].id+" "+j.sinks[0].owner+" "+j.sinks[0].minsIn+" "+j.sinks[0].onPath')" = "1 t4 @a 95 true" ] && ok "a size-m task 95 min in is a sink, with owner and demo-path flag" || no "t4 flagged as a sink" "$(jq1 "$j" 'JSON.stringify(j.sinks)')"
has "SINKS names it" "$out" "t4 @a 95m (size m, 90m) ON PATH"
[ "$(jq1 "$j" 'j.decisions[0].kind+" "+j.decisions[0].id')" = "cut t7" ] && ok "the first decision cuts the off-path task in progress" || no "off-path cut first" "$(jq1 "$j" 'JSON.stringify(j.decisions.map(d=>d.kind+":"+d.id))')"
[ "$(jq1 "$j" 'j.decisions.filter(d=>d.kind==="cut"&&["t4","t5","t6"].includes(d.id)).length')" = "0" ] && ok "a demo-path task is never proposed for a cut" || no "a demo-path task was proposed for a cut"
[ "$(jq1 "$j" 'j.decisions.length<=5')" = "true" ] && ok "at most 5 decisions" || no "at most 5 decisions"
[ "$(jq1 "$j" 'j.credits.windows[0].hitAt.slice(0,16)')" = "2026-12-03T14:50" ] && ok "the plan limit's hit time is projected (62% in 3 h of a 5 h window: about 14:50)" || no "limit hit time about 14:50" "$(jq1 "$j" 'JSON.stringify(j.credits.windows)')"
has "LIMITS shows the projected hit" "$out" "5h 62% used, LIMIT ~14:50 (resets 15:00)"
[ "$(jq1 "$j" 'j.credits.topTasks.map(x=>x.id).join(",")')" = "t2,t3,t1" ] && ok "top tasks by tokens, from the DONE lines" || no "top tasks by tokens" "$(jq1 "$j" 'JSON.stringify(j.credits.topTasks)')"
[ "$(jq1 "$j" 'j.credits.teamOutputTokens+" "+j.credits.burnPerHour')" = "1300000 325000" ] && ok "team burn: 1.3M output tokens in 4 h is 325k/h" || no "team burn 325k/h" "$(jq1 "$j" 'j.credits.teamOutputTokens+" "+j.credits.burnPerHour')"
node -e 'JSON.parse(process.argv[1])' "$j" 2>/dev/null && ok "--json is valid JSON" || no "--json is valid JSON"
out=$(pulse node "$PX" --quiet --no-log 2>&1); [ -n "$out" ] && ok "--quiet prints when the status is not OK" || no "--quiet prints when the status is not OK"
# a settable sink limit
j2=$(pulse env HK_PULSE_SINK_M=120 node "$PX" --json --no-log 2>&1); [ "$(jq1 "$j2" 'j.sinks.length')" = "0" ] && ok "the sink limit is settable (HK_PULSE_SINK_M=120)" || no "the sink limit is settable"
j2=$(pulse node "$PX" --json --no-log --sink m=60 2>&1); [ "$(jq1 "$j2" 'j.sinks.length')" = "2" ] && ok "the sink limit is settable (--sink m=60 also flags t7)" || no "--sink m=60" "$(jq1 "$j2" 'JSON.stringify(j.sinks)')"
# the log line and its 20-minute throttle (a stub hk records what it is asked to log)
rm -f "$LOGF" "$PU/.hackathon/.hh/pulse-logged"
pulse node "$PX" >/dev/null 2>&1; l1=$(cat "$LOGF" 2>/dev/null)
case $l1 in "PULSE CRITICAL +240m: cut t7"*) ok "logs one PULSE <status> +<elapsed>m: <top decision> line";; *) no "PULSE line format" "$l1";; esac
pulse node "$PX" >/dev/null 2>&1; [ "$(wc -l < "$LOGF" | tr -d ' ')" = 1 ] && ok "a second run within 20 minutes logs nothing" || no "20-minute throttle"
NOW=$((1796302800 + 19 * 60)) pulse node "$PX" >/dev/null 2>&1; [ "$(wc -l < "$LOGF" | tr -d ' ')" = 1 ] && ok "still throttled at 19 minutes" || no "still throttled at 19 minutes"
NOW=$((1796302800 + 21 * 60)) pulse node "$PX" >/dev/null 2>&1; [ "$(wc -l < "$LOGF" | tr -d ' ')" = 2 ] && ok "logs again after 20 minutes" || no "logs again after 20 minutes"
# OK status: a later deadline and no plan limits: --quiet stays silent and nothing is logged
cp "$PU/.hackathon/deadline" "$T/dl.bak"; cp "$W/COST.md" "$T/cost.bak"
printf '2026-12-04T09:00\n' > "$PU/.hackathon/deadline"; printf '| id | usage | tokens |\n|---|---|---|\n| @a | - | sonnet:100000:900000 |\n' > "$W/COST.md"
rm -f "$LOGF" "$PU/.hackathon/.hh/pulse-logged"
out=$(pulse node "$PX" --quiet 2>&1); [ -z "$out" ] && ok "--quiet is silent when the status is OK" || no "--quiet is silent when OK" "$out"
[ ! -s "$LOGF" ] && ok "...and logs nothing" || no "...and logs nothing"
out=$(pulse node "$PX" --no-log 2>&1); has "OK status line" "$out" "PULSE OK"
has "no limit known is said plainly, with the burn still shown" "$out" "no limit known"
cp "$T/dl.bak" "$PU/.hackathon/deadline"; cp "$T/cost.bak" "$W/COST.md"
# missing data: one line, exit 0
mkdir -p "$T/empty/.hackathon"; out=$( cd "$T/empty" && HK_DIR=$T/empty/.hackathon HK_BIN=$STUB node "$PX" 2>&1 ); rc=$?
[ $rc = 0 ] && has "no board: one line saying what is missing" "$out" "no team board" || no "no board exits 0" "rc=$rc"
mv "$PU/.hackathon/deadline" "$T/dl.gone"; out=$(pulse node "$PX" --no-log 2>&1); rc=$?; mv "$T/dl.gone" "$PU/.hackathon/deadline"
[ $rc = 0 ] && has "no deadline: one line saying what is missing" "$out" "no deadline" || no "no deadline exits 0" "rc=$rc"
printf '| id | usage |\n|---|---|\n' > "$W/COST.md"; out=$(pulse node "$PX" --no-log 2>&1); cp "$T/cost.bak" "$W/COST.md"
has "no usage data: says so and still forecasts time" "$out" "no usage data in COST.md yet"
has "...the time forecast is still there" "$out" "TIME "
# the off switch
out=$(pulse env HK_OFF_pulse=1 node "$PX" 2>&1); has "HK_OFF_pulse=1 turns it off" "$out" "pulse: off"
# fast and read-only: through the real hk seam, under 2 s, and the board files are untouched
sum1=$(cat "$W"/*.md | cksum)
s=$(date +%s); out=$(cd "$PU" && TZ=UTC HK_NOW=1796302800 HK_FREEZE_AT=60 bash "$HK" pulse --no-log 2>&1); e=$(date +%s)
has "works as hk pulse through the extension seam" "$out" "PULSE CRITICAL"
[ $((e - s)) -lt 2 ] && ok "hk pulse runs in under 2 seconds" || no "hk pulse runs in under 2 seconds" "$((e - s))s"
[ "$sum1" = "$(cat "$W"/*.md | cksum)" ] && ok "hk pulse never changes the board files" || no "hk pulse never changes the board files"
[ -f "$HARN/commands/pulse.md" ] && grep -q 'hk pulse' "$HARN/commands/pulse.md" && grep -q 'Never\*\* run a release' "$HARN/commands/pulse.md" && ok "commands/pulse.md runs hk pulse and never acts itself" || no "commands/pulse.md"

echo "sanjiv.sh: $fails failed"
[ "$fails" = 0 ]
