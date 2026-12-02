#!/usr/bin/env bash
# Om: /hackathon:polish (commands/polish.md) and, when a Hack-Design clone is given, its autopilot scoring.
# No network, no browser, no keys. HACK_DESIGN_DIR=<clone> adds the scoring checks (needs Node 22.18+).
HARN=$(cd "$(dirname "$0")/../.." && pwd)
fail=0
ok(){ echo "ok: $1"; }
no(){ echo "FAIL: $1"; fail=1; }
P=$HARN/commands/polish.md
has(){ grep -qF -- "$2" "$P" && ok "$1" || no "$1 (missing: $2)"; }

[ -f "$P" ] && ok "commands/polish.md exists" || { no "commands/polish.md exists"; exit 1; }
[ "$(head -n1 "$P")" = "---" ] && sed -n '2,5p' "$P" | grep -q '^description: .' && sed -n '2,5p' "$P" | grep -q '^argument-hint: ' \
  && ok "front matter: description and argument-hint" || no "front matter: description and argument-hint"
has "reads the off switch" "hk config get polish"
has "honours HK_OFF_polish" "HK_OFF_polish=1"
has "runs the design gate" "hk design-gate"
has "stops when FROZEN, naming the UI owner" "DESIGN FROZEN"
has "needs DESIGN.md, else /hackathon:design" "run /hackathon:design first"
has "reads the clock" "hk clock"
has "past the feature stop: BLOCKING only" "fix only \`BLOCKING\` items"
has "past the freeze: report only" "report only, no edits"
has "caps the loop at 4 rounds" "Rounds (at most 4)"
has "stops early at 90 or two rounds without gain" "two rounds in a row give no gain"
has "fixes only the top 3" "fix ONLY the first 3 items"
has "runs the autopilot as JSON" "run autopilot -- <url> --json"
has "one line a round" "round <n>: score <A> to <B>, fixed: <x>, <y>, <z>"
has "POLISH log line in the contract format" 'hk log "POLISH <first>/100 to <last>/100 in <n> rounds: <top fix left, or clean>"'
has "never touches the locked design" "Never change \`.hackathon/DESIGN.md\`"
has "never commits for the user" "Never commit for the user"
has "sets up .design like the builder" "gh repo clone CriticalRegion/Hack-Design .design -- --depth 1 && npm --prefix .design ci"
grep -q 'gh repo clone CriticalRegion/Hack-Design .design -- --depth 1 && npm --prefix .design ci' "$HARN/agents/builder.md" \
  && ok "...the same clone line as agents/builder.md" || no "...the same clone line as agents/builder.md"

# round 2: shell-aware polish and fast mode
has "argument-hint takes fast and a url" "argument-hint: [fast] [url]"
has "fast mode is documented" "/hackathon:polish fast"
has "fast mode: one round" "one round, \`BLOCKING\` fixes only"
has "fast mode skips the LOOK checklist" "skip in fast mode"
has "fast mode finishes in under 5 minutes" "under 5 minutes"
has "reads the shell marker file" ".hack-shell.json"
has "compares with the shell's baseline score" "baseline"
has "never restyles a shell" "Never restyle, re-theme or re-lay-out a shell"
has "marker rule: fix only the top item when nothing regressed" "fix only the first item of \`top\`"
has "the 4-round cap is still there with the shell rule" "Rounds (at most 4)"
[ "$(grep -c 'hack-shell.json' "$P")" -ge 1 ] && ok "marker file named" || no "marker file named"

D=${HACK_DESIGN_DIR:-}
if [ -z "$D" ]; then echo "ok: skipped scoring checks (HACK_DESIGN_DIR unset)"
elif [ ! -f "$D/scripts/lib/score.ts" ]; then no "HACK_DESIGN_DIR=$D has scripts/lib/score.ts"
else
  if [ -d "$D/shells" ]; then
    n=0; bad=0
    for sd in "$D"/shells/*/; do
      case "$sd" in */_shared/) continue;; esac
      n=$((n+1)); m=$sd/SHELL.md
      for h in "## Screens" "## Data to replace" "## Demo moment"; do grep -qxF "$h" "$m" 2>/dev/null || bad=$((bad+1)); done
    done
    [ "$n" -ge 6 ] && ok "Hack-Design has $n shells" || no "Hack-Design has 6 shells (found $n)"
    [ "$bad" -eq 0 ] && ok "every SHELL.md has the three headings" || no "every SHELL.md has the three headings ($bad missing)"
    sl=$(cd "$D" && node scripts/shells.ts 2>/dev/null | awk -F' [|] ' 'NF==3' | wc -l | tr -d ' ')
    case "$sl" in 0|"") echo "ok: skipped npm run shells check (needs Node 22.18+)";; *) [ "$sl" -ge 6 ] && ok "npm run shells prints one 'name | use when | screens' line per shell" || no "npm run shells lines: $sl";; esac
  fi
  T=$(mktemp -d "${TMPDIR:-/tmp}/om-test.XXXXXX"); trap 'rm -rf "$T"' EXIT
  cat > "$T/score.mjs" <<'JS'
const { group, rank, score } = await import(process.argv[2]);
// the worked example in docs/AUTOPILOT.md, deliberately out of order
const fixture = [
  { check: "tap-target", severity: "POLISH", detail: "tap targets", count: 3 },
  { check: "placeholder-copy", severity: "SERIOUS", detail: "Submit", where: "Submit" },
  { check: "horizontal-scroll", severity: "BLOCKING", detail: "900px wide", where: "div.wide-table", width: 390 },
  { check: "horizontal-scroll", severity: "BLOCKING", detail: "900px wide", where: "div.wide-table", width: 1280 },
  { check: "a11y:color-contrast", severity: "SERIOUS", detail: "low contrast", count: 5 },
];
const issues = rank(group(fixture));
console.log(`score=${score(issues)} empty=${score([])}`);
console.log(`order=${issues.map((i) => i.severity).join(",")}`);
console.log(`first=${issues[0].check} second=${issues[1].check}`);
JS
  out=$(node "$T/score.mjs" "file://$D/scripts/lib/score.ts" 2>&1)
  if printf '%s' "$out" | grep -q 'Unknown file extension\|ERR_UNKNOWN_FILE_EXTENSION'; then
    echo "ok: skipped scoring checks (this Node can't run .ts; needs 22.18+)"
  else
    doc=$(grep -o 'round(100 × e^−0.41) = \*\*[0-9]*\*\*' "$D/docs/AUTOPILOT.md" 2>/dev/null | grep -o '[0-9]*\*\*$' | tr -d '*')
    [ -n "$doc" ] && ok "docs/AUTOPILOT.md documents the fixture score ($doc)" || no "docs/AUTOPILOT.md documents the fixture score"
    printf '%s' "$out" | grep -q "^score=${doc:-66} " && ok "the fixture scores as documented (${doc:-66})" || no "the fixture scores as documented: $(printf '%s' "$out" | head -n 3 | tr '\n' ' ')"
    printf '%s' "$out" | grep -q 'empty=100' && ok "no problems scores 100" || no "no problems scores 100"
    printf '%s' "$out" | grep -q '^order=BLOCKING,SERIOUS,SERIOUS,POLISH$' && ok "ranks BLOCKING before SERIOUS before POLISH" || no "ranks BLOCKING before SERIOUS before POLISH: $out"
    printf '%s' "$out" | grep -q '^first=horizontal-scroll second=a11y:color-contrast$' && ok "same problem at two widths counts once; bigger penalty first" || no "grouping and tie order: $out"
  fi
fi
exit $fail
