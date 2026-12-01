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

echo "sanjiv.sh: $fails failed"
[ "$fails" = 0 ]
