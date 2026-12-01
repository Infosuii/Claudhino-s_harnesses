#!/usr/bin/env bash
# Tests for hk kit (sponsor starter kits) and hk demo-video. No network, browser or API keys needed; under 60 s.
set -u
HARN=$(cd "$(dirname "$0")/../.." && pwd -P)
HK=$HARN/bin/hk; KITS=$HARN/kits; DV=$HARN/bin/ext/demo-video
pass=0; fail=0
ok(){ echo "ok: $1"; pass=$((pass+1)); }
no(){ echo "FAIL: $1${2:+ -- $2}"; fail=$((fail+1)); }
has(){ case $2 in *"$3"*) ok "$1";; *) no "$1" "expected '$3' in: $(printf '%s' "$2" | head -c 300)";; esac; }
hasnt(){ case $2 in *"$3"*) no "$1" "did not expect '$3'";; *) ok "$1";; esac; }
T=$(mktemp -d 2>/dev/null || mktemp -d -t hkn); trap 'rm -rf "$T"' EXIT
# no key from this machine may leak into the checks: unset every env var a kit names
UNSET=$(cat "$KITS"/*/kit.conf | sed -nE 's/^(env|optional)=//p' | tr ' ' '\n' | grep -E '^[A-Z0-9_]+$' | sort -u)
for v in $UNSET; do unset "$v"; done
newrepo(){ mkdir -p "$1" && (cd "$1" && git init -q && git -c user.email=t@t -c user.name=t commit -q --allow-empty -m init); }
hk(){ (cd "$1" && shift && bash "$HK" "$@" 2>&1); }

echo "# kits: every folder is complete"
n=0; for d in "$KITS"/*/; do k=$(basename "$d"); case $k in _*) continue;; esac; [ "$(sed -n "s/^kind=//p" "$d/kit.conf" 2>/dev/null)" = tool ] || n=$((n+1))
  [ -f "$d/README.md" ] && [ -f "$d/check.sh" ] && [ -f "$d/kit.conf" ] || { no "$k has README.md, check.sh and kit.conf"; continue; }
  [ -x "$d/check.sh" ] || no "$k/check.sh is executable"
  l=$(wc -l < "$d/README.md" | tr -d ' '); [ "$l" -lt 80 ] || no "$k/README.md is under 80 lines" "$l lines"
  miss=; for e in $(sed -nE 's/^(env|optional)=//p' "$d/kit.conf"); do grep -q "$e" "$d/README.md" || miss="$miss $e"; done
  [ -z "$miss" ] || no "$k/README.md lists its env vars" "missing:$miss"
  [ -n "$(sed -n 's/^env=//p' "$d/kit.conf")" ] || grep -qiE 'no-code kit|no key of its own' "$d/README.md" || no "$k: no env vars, so its README says it is a no-code kit"
  for c in $(sed -n 's/^code=//p' "$d/kit.conf"); do
    if [ "$c" = ts ]; then [ -f "$d/client.ts" ] && [ -f "$d/route.ts" ] || no "$k has client.ts and route.ts"
    else [ -f "$d/client.$c" ] || no "$k has client.$c"; fi; done
  grep -qiE 'docs|https://' "$d/README.md" || no "$k/README.md has doc links"
done
[ "$n" -ge 12 ] && ok "12 kits, each with README.md (<80 lines, env vars listed), check.sh and kit.conf" || no "12 kits" "found $n"
for k in anthropic aws-bedrock lovable framer keenable verda creem boat elevenlabs supabase vercel stripe; do [ -d "$KITS/$k" ] || no "kit $k exists"; done
big=$(find "$KITS" -type f -size +1000k | head -n 1); [ -z "$big" ] && ok "no kit file over 1 MB" || no "no kit file over 1 MB" "$big"
rt=$(grep -lE '^export const (runtime|dynamic|revalidate)' "$KITS"/*/route.ts | head -n 1)
[ -z "$rt" ] && ok "no route.ts exports runtime/dynamic/revalidate (Next 16 cacheComponents refuses them)" || no "no route.ts exports runtime" "$rt"
sec=$(grep -rnE '(sk_live_[A-Za-z0-9]{10}|sk-ant-api[0-9]{2}-[A-Za-z0-9_-]{10}|xi-api-key: *[a-f0-9]{20}|sb_secret_[A-Za-z0-9]{10}|keen_[A-Za-z0-9]{16}|boat_[A-Za-z0-9]{16})' "$KITS" | head -n 1)
[ -z "$sec" ] && ok "no key-shaped secret in any kit" || no "no key-shaped secret in any kit" "$sec"

echo "# hk kit list / show"
P=$T/proj; newrepo "$P"
o=$(hk "$P" kit list); has "kit list names every sponsor" "$o" "anthropic"; has "...with its one-liner" "$o" "Merchant of Record"
has "...lovable included" "$o" "lovable"
o=$(hk "$P" kit show stripe); has "kit show prints the README" "$o" "# Stripe"
o=$(hk "$P" kit show Claude); has "kit show finds a kit by alias (Claude -> anthropic)" "$o" "# Anthropic"
o=$(hk "$P" kit show nope); rc=$?; has "an unknown sponsor: one line with the kits" "$o" "no kit for 'nope'"; [ $rc = 0 ] && ok "...exit 0" || no "...exit 0" "rc=$rc"

echo "# hk kit add"
mkdir -p "$P/app" && echo '{"dependencies":{"next":"15.0.0","react":"19.0.0"}}' > "$P/package.json" && echo .env.local > "$P/.gitignore"
o=$(hk "$P" kit add anthropic); has "Next.js app: copies the route and client under app/api" "$o" "app/api/anthropic/route.ts"
[ -f "$P/app/api/anthropic/route.ts" ] && cmp -s "$P/app/api/anthropic/client.ts" "$KITS/anthropic/client.ts" && ok "...the files are there, unchanged" || no "...the files are there"
has "...prints the env vars to set" "$o" "ANTHROPIC_API_KEY=..."; has "...and the install line" "$o" "install:"
hasnt "...no .gitignore warning when .env.local is ignored" "$o" "NOT git-ignored"
echo "// mine" > "$P/app/api/anthropic/route.ts"; rm "$P/app/api/anthropic/client.ts"
o=$(hk "$P" kit add anthropic); has "an existing file is kept" "$o" "kept (already there, not overwritten): app/api/anthropic/route.ts"
[ "$(cat "$P/app/api/anthropic/route.ts")" = "// mine" ] && ok "...and not overwritten" || no "...and not overwritten"
[ -f "$P/app/api/anthropic/client.ts" ] && ok "...while the missing file is added" || no "...while the missing file is added"
o=$(hk "$P" kit add stripe --lang py); has "--lang py: copies client.py under src/sponsors" "$o" "src/sponsors/stripe/client.py"
has "...with the pip line" "$o" "pip install stripe"
o=$(hk "$P" kit add framer --lang py); has "a kit without that language says which it has" "$o" "has no py snippet"
o=$(hk "$P" kit add lovable); has "a no-code kit copies nothing" "$o" "no-code kit"
Q=$T/plain; newrepo "$Q"; o=$(hk "$Q" kit add keenable); has "no package.json: plain client under src/sponsors" "$o" "src/sponsors/keenable/client.ts"
has "...and warns .env.local isn't git-ignored" "$o" "NOT git-ignored"
o=$(hk "$Q" kit add keenable); has "running add twice adds nothing" "$o" "nothing added"

echo "# hk kit check (no keys, no network)"
o=$(hk "$P" kit check all); rc=$?
has "check all, no keys: FIX with the fix" "$o" "FIX  anthropic: ANTHROPIC_API_KEY is not set"
[ "$(printf '%s\n' "$o" | grep -cE '^(OK|FIX) ')" -ge 12 ] && ok "...one line per kit" || no "...one line per kit" "$o"
[ $rc = 0 ] && ok "...exit 0" || no "...exit 0" "rc=$rc"
hasnt "...nothing tried the network" "$o" "couldn't reach"
mkdir -p "$P/.hackathon"; printf '# Intake\n\n## Load-bearing sponsor tech\n- ElevenLabs: voices the briefing\n- Stripe (payments): checkout\n- Yarnly: spins\n\n## Theme\nx\n' > "$P/.hackathon/INTAKE.md"
o=$(hk "$P" kit check); has "no argument: INTAKE.md's sponsors are checked" "$o" "FIX  elevenlabs:"; has "...each of them" "$o" "FIX  stripe:"
hasnt "...and only them" "$o" "anthropic"; has "...a sponsor without a kit says so" "$o" "Yarnly: no kit"
o=$(hk "$P" kit check supabase); has "check one sponsor" "$o" "FIX  supabase: NEXT_PUBLIC_SUPABASE_URL is not set"

echo "# hk demo-video: the steps file"
cat > "$T/good.md" <<'EOF'
# Demo
goto http://localhost:3000
say "Maya has nowhere to sleep tonight."
click Find shelter
type #where | 12 Baker Street
press Enter
wait 2
- goto /results
say “One tap reserves the bed.”
EOF
o=$(hk "$P" demo-video --check --steps "$T/good.md"); has "valid steps are accepted" "$o" "steps OK: 8 steps, 2 say lines"
printf 'goto http://localhost:3000\nsay "hi"\njump around\nwait forever\ntype #x\npress Hyper\n' > "$T/bad.md"
o=$(hk "$P" demo-video --check --steps "$T/bad.md"); rc=$?
has "bad steps are rejected with the line number" "$o" "line 3: unknown step 'jump'"
has "...every bad line" "$o" "line 4: wait needs seconds"; has "...type without its text" "$o" "line 5: type needs"; has "...an unknown key" "$o" "line 6: unknown key 'Hyper'"
[ $rc = 0 ] && ok "...exit 0" || no "...exit 0" "rc=$rc"
printf 'click Go\ngoto http://x.test\n' > "$T/order.md"; o=$(hk "$P" demo-video --check --steps "$T/order.md"); has "a click before any goto is refused" "$o" "line 1: 'click' before any goto"
printf 'goto /relative\n' > "$T/rel.md"; o=$(hk "$P" demo-video --check --steps "$T/rel.md"); has "a relative URL needs a full one first" "$o" "line 1: relative URL"
o=$(hk "$P" demo-video --steps "$T/none.md"); has "a missing steps file: one line, how to write it" "$o" "no steps file"

echo "# hk demo-video: caption timing"
printf 'goto http://localhost:3000\nsay "First line"\nwait 2\nsay "Second line"\n' > "$T/srt.md"
o=$(node "$DV" _srt "$T/srt.md" 3,1)
has "cue 1 runs for its audio length" "$o" "00:00:00,000 --> 00:00:03,000"
has "cue 2 waits for cue 1 to finish (plus the 0.25 s gap)" "$o" "00:00:03,250 --> 00:00:04,250"
has "...and keeps its own length" "$o" "Second line"
has "the planned length is the last cue plus the tail" "$o" "TOTAL 5.45"
printf 'goto http://localhost:3000\nsay "A"\nwait 5\nsay "B"\n' > "$T/srt2.md"
o=$(node "$DV" _srt "$T/srt2.md" 1,1); has "a long wait pushes the next cue back" "$o" "00:00:05,000 --> 00:00:06,000"; has "...and the plan ends a tail after it" "$o" "TOTAL 7.20"

echo "# hk demo-video: the ffprobe verdict"
if command -v ffmpeg >/dev/null 2>&1 && command -v ffprobe >/dev/null 2>&1; then
  ffmpeg -v error -y -f lavfi -i testsrc=size=320x180:rate=10 -f lavfi -i sine=frequency=440 -t 2 -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest "$T/av.mp4" 2>/dev/null \
    || ffmpeg -v error -y -f lavfi -i testsrc=size=320x180:rate=10 -f lavfi -i sine=frequency=440 -t 2 -c:v mpeg4 -c:a aac -shortest "$T/av.mp4"
  ffmpeg -v error -y -f lavfi -i testsrc=size=320x180:rate=10 -t 2 -c:v mpeg4 "$T/silent.mp4"
  o=$(node "$DV" _verify "$T/av.mp4" 2); has "video and audio: PASS" "$o" "PASS audio stream"; has "...duration within 10% of plan: PASS" "$o" "PASS duration 2.0s"; has "...CHECK PASS" "$o" "CHECK PASS"
  o=$(node "$DV" _verify "$T/silent.mp4" 2); has "a silent video FAILs" "$o" "FAIL audio stream: none"; has "...and the whole check fails" "$o" "CHECK FAIL"
  o=$(node "$DV" _verify "$T/av.mp4" 3); has "a duration 33% off the plan FAILs" "$o" "FAIL duration 2.0s vs plan 3.0s"
  o=$(node "$DV" _verify "$T/av.mp4" 2 --small 30000000); has "a 720p copy over 25 MB FAILs" "$o" "FAIL 720p copy 30.0 MB"
else ok "skipped (no ffmpeg)"; fi

echo "# off switches"
o=$(cd "$P" && HK_OFF_kits=1 bash "$HK" kit list 2>&1); has "HK_OFF_kits=1 turns hk kit off" "$o" "hk kit: off"; hasnt "...and it prints no kits" "$o" "anthropic"
o=$(cd "$P" && HK_OFF_demo_video=1 bash "$HK" demo-video --check --steps "$T/good.md" 2>&1); has "HK_OFF_demo_video=1 turns hk demo-video off" "$o" "hk demo-video: off"
printf '#!/bin/sh\n[ "$1 $2" = "config get" ] && echo off\nexit 0\n' > "$T/fakehk"; chmod +x "$T/fakehk"
o=$(HK_BIN=$T/fakehk HK_ROOT=$P HK_DIR=$P/.hackathon HK_PLUGIN=$HARN bash "$HARN/bin/ext/kit" list 2>&1); has "the setting kits=off turns hk kit off" "$o" "off for this project"
o=$(HK_BIN=$T/fakehk HK_ROOT=$P HK_DIR=$P/.hackathon HK_PLUGIN=$HARN node "$DV" --check --steps "$T/good.md" 2>&1); has "the setting demo_video=off turns hk demo-video off" "$o" "off for this project"
printf '#!/bin/sh\nexit 1\n' > "$T/nohk"; chmod +x "$T/nohk"
o=$(HK_BIN=$T/nohk HK_ROOT=$P HK_DIR=$P/.hackathon HK_PLUGIN=$HARN bash "$HARN/bin/ext/kit" list 2>&1); has "an unregistered setting (config get fails) means on" "$o" "Sponsor kits"

echo; echo "naman.sh: passed $pass, failed $fail"; [ $fail = 0 ]
