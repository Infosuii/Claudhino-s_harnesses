#!/usr/bin/env bash
# Tests for hk kit (sponsor kits, replay, health), hk env, hk demo-guard, hk demo-video and hk showcase. No network, browser or API keys; under 60 s.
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
for v in $UNSET DEMO_RECORD DEMO_REPLAY ANTHROPIC_BASE_URL; do unset "$v"; done
export PYTHONDONTWRITEBYTECODE=1 # the tests import kit files in place: no __pycache__ in the repo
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

echo "# round 2: hygiene"
pyc=$(git -C "$HARN" ls-files | grep -E '__pycache__|\.pyc$' | head -n 1)
[ -z "$pyc" ] && ok "no .pyc or __pycache__ is tracked" || no "no .pyc or __pycache__ is tracked" "$pyc"
miss=; for d in "$KITS"/*/; do k=$(basename "$d"); case $k in _*) continue;; esac
  grep -q '^kind=tool' "$d/kit.conf" && continue; [ -n "$(sed -n 's/^code=//p' "$d/kit.conf")" ] || continue
  grep -q '^## Demo insurance' "$d/README.md" || miss="$miss $k/README"
  [ "$(sed -n '/^## Demo insurance/,/^## /p' "$d/README.md" | grep -c '^- ')" -le 5 ] || miss="$miss $k/README(>5 lines)"
  [ ! -f "$d/client.ts" ] || grep -qE 'demo(Fetch|Call)\("'"$k"'"' "$d/client.ts" || miss="$miss $k/client.ts"
  [ ! -f "$d/client.py" ] || grep -q 'demo_urlopen("'"$k"'"' "$d/client.py" || miss="$miss $k/client.py"
  [ ! -f "$d/client.ts" ] || ! grep -qE '(^|[^A-Za-z])fetch\(' "$d/client.ts" || miss="$miss $k/client.ts(bare fetch)"
  [ ! -f "$d/client.py" ] || ! grep -q 'urllib.request.urlopen(' "$d/client.py" || miss="$miss $k/client.py(bare urlopen)"
done
lb=; for k in anthropic aws-bedrock lovable framer keenable verda creem boat; do grep -q '^## Load-bearing in 60 seconds' "$KITS/$k/README.md" || lb="$lb $k"; done
[ -z "$lb" ] && ok "each Arctic sponsor kit has a 'Load-bearing in 60 seconds' section" || no "Load-bearing in 60 seconds" "missing:$lb"
[ -z "$miss" ] && ok "every coded kit records and replays (snippets wrap each call; README has the 5-line section)" || no "every coded kit records and replays" "$miss"

echo "# hk env (fixture keys: no value may ever be printed)"
E=$T/envp; newrepo "$E"; mkdir -p "$E/.hackathon"
printf '## Load-bearing sponsor tech\n- Anthropic: thinks\n- Stripe: pays\n- Supabase: stores\n- Yarnly: spins\n' > "$E/.hackathon/INTAKE.md"
printf 'ANTHROPIC_API_KEY=sk-ant-FIXTUREVALUE-one\nSUPABASE_SECRET_KEY=\n' > "$E/.env.local"; printf 'export STRIPE_SECRET_KEY="sk_test_FIXTUREVALUE_two"\n' > "$E/.env"
envx(){ (cd "$E" && HK_ROOT=$E HK_DIR=$E/.hackathon HK_PLUGIN=$HARN bash "$HARN/bin/ext/env" "$@" 2>&1); }
o=$(envx); all=$o
has "hk env: a key in .env.local is SET" "$o" "SET      ANTHROPIC_API_KEY"; has "...and says where" "$o" "(.env.local)"
has "...a key in .env (export, quoted) is SET" "$o" "SET      STRIPE_SECRET_KEY"
has "...an empty value is MISSING" "$o" "MISSING  SUPABASE_SECRET_KEY"; has "...with where to get it" "$o" "get it: "
has "...an unset one is MISSING too" "$o" "MISSING  NEXT_PUBLIC_SUPABASE_URL"; has "...a sponsor with no kit says so" "$o" "Yarnly: no kit"
has "...the sponsors come from INTAKE.md" "$o" "from INTAKE.md"
mkdir -p "$T/bin" "$E/.vercel"; echo '{}' > "$E/.vercel/project.json"
printf '#!/bin/sh\n[ "$1 $2" = "env ls" ] && printf "%%s\\n" " name   value   environments" " NEXT_PUBLIC_SUPABASE_URL   Encrypted   Production" " ANTHROPIC_API_KEY   Encrypted   Production"\nexit 0\n' > "$T/bin/vercel"; chmod +x "$T/bin/vercel"
o=$(PATH=$T/bin:$PATH envx); all="$all$o"
has "with Vercel linked: a variable only on the host is ON HOST" "$o" "ON HOST  NEXT_PUBLIC_SUPABASE_URL"; has "...a local one also on Vercel says so" "$o" "also on Vercel"
o=$(PATH=$T/bin:$PATH envx push); all="$all$o"
has "hk env push: the exact vercel env add command" "$o" "vercel env add STRIPE_SECRET_KEY production"; hasnt "...not for what the host has" "$o" "vercel env add ANTHROPIC_API_KEY"
o=$(envx example); all="$all$o"
has "hk env example creates .env.example" "$o" ".env.example: created"
grep -qx 'ANTHROPIC_API_KEY=' "$E/.env.example" && grep -qx 'NEXT_PUBLIC_SUPABASE_URL=' "$E/.env.example" && ok "...with every required name, empty" || no "...with every required name" "$(cat "$E/.env.example")"
grep -q '^# anthropic: ' "$E/.env.example" && ok "...and a comment line for each" || no "...and a comment line for each"
grep -q 'FIXTUREVALUE' "$E/.env.example" && no ".env.example has no value" || ok ".env.example has no value"
(cd "$E" && git check-ignore -q .env.local && git check-ignore -q .env && ! git check-ignore -q .env.example) && ok "...and .env* is git-ignored except .env.example" || no "...and .env* is git-ignored except .env.example" "$(cat "$E/.gitignore")"
o=$(envx example); has "running it again adds nothing" "$o" "0 variable(s) added"
hasnt "no command printed a key's value" "$all" "FIXTUREVALUE"
o=$(cd "$E" && HK_ROOT=$E HK_DIR=$E/.hackathon HK_PLUGIN=$HARN HK_BIN=$T/fakehk bash "$HARN/bin/ext/env" 2>&1); has "the setting env=off turns hk env off" "$o" "off for this project"
o=$(HK_OFF_env=1 envx); has "HK_OFF_env=1 turns hk env off" "$o" "hk env: off"
F=$T/envnokey; newrepo "$F"; mkdir -p "$F/.hackathon"; printf '## Load-bearing sponsor tech\n- Anthropic\n- Stripe\n' > "$F/.hackathon/INTAKE.md"
o=$(cd "$F" && HK_ROOT=$F HK_DIR=$F/.hackathon HK_PLUGIN=$HARN bash "$HARN/bin/ext/env" check 2>&1); has "hk env check sums up the kit checks" "$o" "keys: 0 OK, 2 FIX"; has "...with each FIX line" "$o" "FIX  stripe:"

echo "# replay: record a fixture response, then replay it with the network blocked"
cat > "$T/fx.js" <<'EOF'
const fs = require('fs');
require('http').createServer((q, r) => { let b = ''; q.on('data', (d) => (b += d)); q.on('end', () => {
  const j = (o) => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (q.url.startsWith('/v1/messages')) return setTimeout(() => j({ content: [{ type: 'text', text: 'recorded answer' }], saw_key: !!q.headers['x-api-key'] }), 200);
  if (q.url === '/api/health') return j({ ok: true, mode: 'live', checks: [{ name: 'app', ok: true, ms: 0, detail: 'up' }, { name: 'anthropic', ok: true, ms: 9, detail: 'answered 200' }] });
  if (['/', '/plan', '/done'].includes(q.url)) return r.end('<h1>demo</h1>');
  r.statusCode = 404; r.end('not found'); }); }).listen(0, '127.0.0.1', function () { fs.writeFileSync(process.argv[2], String(this.address().port)); });
EOF
node "$T/fx.js" "$T/port" & SRV=$!; disown $SRV 2>/dev/null; trap 'kill $SRV 2>/dev/null; rm -rf "$T"' EXIT
for i in 1 2 3 4 5 6 7 8 9 10; do [ -s "$T/port" ] && break; sleep 0.2; done; PORT=$(cat "$T/port" 2>/dev/null)
R=$T/replay; mkdir -p "$R/app"; cp "$KITS/anthropic/client.py" "$KITS/_replay/replay.py" "$R/app/"
pyask='import sys; sys.path.insert(0, "app"); import client; print("ANSWER " + client.ask_claude(sys.argv[1]))'
o=$(cd "$R" && ANTHROPIC_API_KEY=sk-ant-FIXTUREVALUE-rec ANTHROPIC_BASE_URL=http://127.0.0.1:$PORT DEMO_RECORD=1 python3 -c "$pyask" "Where can Maya sleep?" 2>&1)
has "python: DEMO_RECORD=1 calls the sponsor as usual" "$o" "ANSWER recorded answer"
n=$(ls "$R/.demo-cache/anthropic" 2>/dev/null | grep -c '\.json$'); [ "$n" = 1 ] && ok "...and saves the response to .demo-cache/anthropic/<hash>.json" || no "...saves one response" "found $n"
grep -rqiE 'FIXTUREVALUE|x-api-key|authorization' "$R/.demo-cache" && no "...without the key or any header" || ok "...without the key or any header"
grep -qx '\*' "$R/.demo-cache/.gitignore" 2>/dev/null && ok "...and the cache is git-ignored" || no "...and the cache is git-ignored"
s0=$(date +%s); o=$(cd "$R" && ANTHROPIC_API_KEY=x ANTHROPIC_BASE_URL=http://10.255.255.1:9 DEMO_REPLAY=1 python3 -c "$pyask" "Where can Maya sleep?" 2>&1); s1=$(date +%s)
has "python: DEMO_REPLAY=1 serves it with the API host unroutable" "$o" "ANSWER recorded answer"; [ $((s1 - s0)) -le 4 ] && ok "...at once (the network is never tried)" || no "...at once" "$((s1 - s0)) s"
o=$(cd "$R" && ANTHROPIC_API_KEY=x ANTHROPIC_BASE_URL=http://10.255.255.1:9 DEMO_REPLAY=1 python3 -c "$pyask" "A prompt never recorded" 2>&1)
has "...a prompt that wasn't recorded gets the newest recording of the same call" "$o" "ANSWER recorded answer"
o=$(cd "$T" && ANTHROPIC_API_KEY=x DEMO_REPLAY=1 python3 -c "import sys; sys.path.insert(0, '$R/app'); import client; client.ask_claude('hi')" 2>&1)
has "...nothing recorded: one clear error" "$o" "nothing recorded for anthropic"
if node --experimental-strip-types --no-warnings -e 'const a: number = 1' >/dev/null 2>&1; then
  RT=$T/replayts; mkdir -p "$RT/k"; cp "$KITS/_replay/replay.ts" "$RT/k/"; sed 's#"./replay"#"./replay.ts"#' "$KITS/anthropic/client.ts" > "$RT/k/client.ts"
  tsask='import("./k/client.ts").then(async (m) => console.log("ANSWER " + await m.askClaude(process.argv[1]))).catch((e) => console.log("ERR " + e.message))'
  o=$(cd "$RT" && ANTHROPIC_API_KEY=sk-ant-FIXTUREVALUE-ts ANTHROPIC_BASE_URL=http://127.0.0.1:$PORT DEMO_RECORD=1 node --experimental-strip-types --no-warnings -e "$tsask" "hello" 2>&1)
  has "typescript: DEMO_RECORD=1 records" "$o" "ANSWER recorded answer"
  o=$(cd "$RT" && ANTHROPIC_API_KEY=x ANTHROPIC_BASE_URL=http://10.255.255.1:9 DEMO_REPLAY=1 node --experimental-strip-types --no-warnings -e "$tsask" "hello" 2>&1)
  has "typescript: DEMO_REPLAY=1 replays with the network blocked" "$o" "ANSWER recorded answer"
  grep -rq 'FIXTUREVALUE' "$RT/.demo-cache" && no "...no key saved (ts)" || ok "...no key saved (ts)"
  HT=$T/healthts; mkdir -p "$HT/.demo-cache/anthropic"; cp "$KITS/health/client.ts" "$HT/h.ts"; echo '{}' > "$HT/.demo-cache/anthropic/a.json"
  o=$(cd "$HT" && node --experimental-strip-types --no-warnings -e 'import("./h.ts").then(async (m) => console.log(JSON.stringify(await m.runHealth(["anthropic", "stripe"]))))' 2>&1)
  has "health (ts): returns {ok, mode, checks:[{name, ok, ms, detail}]}" "$o" '"checks":[{"name":"app","ok":true,"ms":0,"detail":"up, mode live"}'
  has "...a sponsor that fails with recordings is ok via replay" "$o" '"name":"anthropic","ok":true'; has "...says so" "$o" "ok via replay (ANTHROPIC_API_KEY not set"
  has "...one with nothing recorded fails" "$o" '"name":"stripe","ok":false'; has "...so ok is false" "$o" '{"ok":false,"mode":"live"'
else ok "skipped the typescript round trip (this node can't strip types)"; fi
HP=$T/healthpy; mkdir -p "$HP/.demo-cache/anthropic"; echo '{}' > "$HP/.demo-cache/anthropic/a.json"
o=$(cd "$HP" && DEMO_REPLAY=1 python3 -c "import json, sys; sys.path.insert(0, '$KITS/health'); import client; print(json.dumps(client.run_health(['anthropic', 'stripe'])))" 2>&1)
has "health (python): the same shape" "$o" '"checks": [{"name": "app", "ok": true, "ms": 0, "detail": "up, mode replay"}'
has "...with DEMO_REPLAY=1 a recorded sponsor is ok" "$o" '"detail": "replay (1 recorded)"'; has "...and one without recordings is not" "$o" '"name": "stripe", "ok": false'
o=$(hk "$P" kit add health); has "hk kit add health: Next.js gets app/api/health/route.ts" "$o" "app/api/health/route.ts"
grep -q '^export const KITS: string\[\] = \["anthropic", "stripe"\];' "$P/app/api/health/client.ts" && ok "...checking the sponsors already added" || no "...checking the sponsors already added" "$(grep KITS "$P/app/api/health/client.ts")"
o=$(hk "$P" kit add elevenlabs); has "...and a later hk kit add joins the list" "$o" '"anthropic", "elevenlabs"'
[ -f "$P/app/api/elevenlabs/replay.ts" ] && ok "hk kit add copies replay.ts next to the client" || no "hk kit add copies replay.ts"
o=$(hk "$Q" kit add health --lang py); has "plain Python: src/health/client.py" "$o" "src/health/client.py"

echo "# hk demo-guard (a local fixture server)"
G=$T/guard; newrepo "$G"; mkdir -p "$G/.hackathon/demo" "$G/.demo-cache/anthropic"; echo '{}' > "$G/.demo-cache/anthropic/a.json"
printf '## Load-bearing sponsor tech\n- Anthropic: answers\n' > "$G/.hackathon/INTAKE.md"; printf 'ANTHROPIC_API_KEY=sk-ant-FIXTUREVALUE-g\n' > "$G/.env.local"
printf '## Plan\n- Demo path (3-5 steps a judge will see): open `/`, then `/plan`\n  1. finish on /done\n- Live URL: http://127.0.0.1:%s\n' "$PORT" > "$G/.hackathon/PLAN.md"
printf '#!/bin/sh\n[ "$1" = log ] && printf "%%s\\n" "$2" >> "%s/board.log"\nexit 0\n' "$T" > "$T/loghk"; chmod +x "$T/loghk"
guard(){ (cd "$G" && HK_ROOT=$G HK_DIR=$G/.hackathon HK_PLUGIN=$HARN HK_BIN=$T/loghk node "$HARN/bin/ext/demo-guard" "$@" 2>&1); }
[ -f "$T/av.mp4" ] && cp "$T/av.mp4" "$G/.hackathon/demo/demo.mp4"
o=$(guard); rc=$?
has "check 1: the Live URL answers and the demo pages load" "$o" "PASS 1 app: answers in"; has "...every page on the Demo path" "$o" "demo pages load: / /plan /done"
has "check 2: /api/health is ok" "$o" "PASS 2 health: ok"; has "check 3: the keys are set" "$o" "PASS 3 keys: 1 set"
has "check 4: the replay cache exists" "$o" "PASS 4 replay: recorded: anthropic 1"
if [ -f "$T/av.mp4" ]; then has "check 5: the backup video passes its check" "$o" "PASS 5 video"; has "...so DEMO-GUARD PASS, all clear" "$o" "DEMO-GUARD PASS http://127.0.0.1:$PORT: all clear"
  grep -q "DEMO-GUARD PASS http://127.0.0.1:$PORT: all clear" "$T/board.log" 2>/dev/null && ok "...logged to the board" || no "...logged to the board" "$(cat "$T/board.log" 2>/dev/null)"
else has "check 5 without ffmpeg: FAIL with the fix" "$o" "FAIL 5 video"; fi
[ $rc = 0 ] && ok "...exit 0" || no "...exit 0" "rc=$rc"
hasnt "...no key printed" "$o" "FIXTUREVALUE"
printf '## Plan\n- Demo path: open `/` then `/broken`\n- Live URL: http://127.0.0.1:%s\n' "$PORT" > "$G/.hackathon/PLAN.md"
o=$(guard); has "a demo page that 404s: FAIL" "$o" "FAIL 1 app: demo page /broken 404"; has "...with the exact fix" "$o" "fix: fix that route, or correct PLAN.md's Demo path (/broken)"
has "...the first failing check is logged" "$o" "DEMO-GUARD FAIL http://127.0.0.1:$PORT: app: demo page /broken 404"
rm -rf "$G/.demo-cache"; o=$(guard "http://127.0.0.1:$PORT"); has "no recordings: FAIL with how to record" "$o" "FAIL 4 replay: nothing recorded for anthropic"; has "...the fix" "$o" "DEMO_RECORD=1"
o=$(guard http://127.0.0.1:9); has "nothing answers: FAIL 1, and health is skipped" "$o" "FAIL 2 health: skipped"
o=$(guard "http://127.0.0.1:$PORT/nope"); has "the URL argument wins over PLAN.md" "$o" "hk demo-guard http://127.0.0.1:$PORT/nope"
o=$(cd "$G" && HK_OFF_demo_guard=1 node "$HARN/bin/ext/demo-guard" 2>&1); has "HK_OFF_demo_guard=1 turns it off" "$o" "hk demo-guard: off"
o=$(cd "$G" && HK_ROOT=$G HK_BIN=$T/fakehk node "$HARN/bin/ext/demo-guard" 2>&1); has "the setting demo_guard=off turns it off" "$o" "off for this project"

echo "# hk showcase (a fixture Next.js-style project; no network, no browser)"
F=$T/show
( set -e
mkdir -p "$F" && cd "$F" && git init -q
mkdir -p app/plan app/about app/api/plan app/api/checkout lib .hackathon/state
echo '{"name":"shelterly","scripts":{"dev":"next dev"},"dependencies":{"next":"16.0.0","react":"19.0.0","@supabase/supabase-js":"2.0.0"}}' > package.json
echo 'ANTHROPIC_API_KEY=' > .env.example
printf 'export default function Home() { return <a href="/plan">Find a bed</a>; }\n' > app/page.tsx
printf '"use client";\nexport default function Plan() { const go = () => fetch("/api/plan", { method: "POST" }); return <button onClick={go}>Plan</button>; }\n' > app/plan/page.tsx
printf 'export default function About() { return <p>About</p>; }\n' > app/about/page.tsx
printf 'import { askClaude } from "../../../lib/claude";\nimport { saveRow } from "../../../lib/db";\nexport async function POST(req: Request) { const t = await askClaude("x"); await saveRow(t); return Response.json({ t }); }\n' > app/api/plan/route.ts
printf 'import { charge } from "../../../lib/pay";\n// FAKE: payouts to shelters are simulated, no money moves\nexport async function POST() { return Response.json(await charge()); }\n' > app/api/checkout/route.ts
printf 'export async function askClaude(p: string) {\n  const r = await fetch("https://api.anthropic.com/v1/messages", { method: "POST", body: p });\n  return r.text();\n}\n' > lib/claude.ts
printf 'export async function charge() {\n  return fetch("https://api.stripe.com/v1/checkout/sessions", { method: "POST" });\n}\n' > lib/pay.ts
printf 'import { createClient } from "@supabase/supabase-js";\nexport async function saveRow(t: string) { return createClient("u", "k").from("plans").insert({ t }); }\n' > lib/db.ts
printf '# Old title\nSome intro.\n\n## License\nMIT, see LICENSE.\n\n## Getting Started\nkept too\n' > README.md
cat > .hackathon/INTAKE.md <<'EOF'
# Intake
## Load-bearing sponsor tech
- Anthropic: plans the night
- Stripe: pays the shelter
- Keenable: finds open shelters
EOF
cat > .hackathon/PLAN.md <<'EOF'
# Plan
## Plan
- One-line pitch: For people sleeping rough tonight who can't get through to a shelter, Shelterly lets them book a bed in one tap.
- User: a person sleeping rough tonight
- Pain: every shelter phone line is busy after 9pm
- Action: book a bed in one tap
- Demo path (3-5 steps a judge will see):
  1. open `/` and tap Find a bed
  2. on `/plan`, Claude picks the nearest open bed (files: lib/claude.ts, app/api/plan/route.ts)
  3. confirm, and the shelter is paid
- Stack: Next.js 16, Supabase
- Mocked, not integrated (FAKE:): shelter payouts
- Team (handle: skills, usage-window start): @naman (kits, video), @abhi (core), @om (design)
- Live URL: http://127.0.0.1:9
EOF
cat > .hackathon/PITCH.md <<'EOF'
# Pitch: Shelterly (3 min demo + 1 min Q&A)

## Script
- 0:00-0:20 Opening: Maya has called six shelters tonight and every line is busy.
- 0:20-2:10 Live demo: tap, Claude finds the bed, confirm.
- 2:10-2:35 Why now: models can read messy shelter lists in seconds.
- 2:35-3:00 The ask: pilot with two councils.

## Q&A
1. Q: Is the booking real? A: The bed hold is real; payouts are simulated.
Not built (room to grow is judged):
- SMS booking for people without data: how we'd add it: Twilio inbound SMS to the same /api/plan route
- Council dashboard: how we'd add it: a read-only view on the Supabase table

## Commercial line
Councils pay per placement because it saves outreach hours (estimate).

## Backup video shots
1. Home page.
EOF
printf '09:10 @naman DONE scaffold\n12:58 @om DEMO RED: plan route timed out\n13:20 @naman BLOCKED: supabase key missing\n14:07 @abhi DEMO GREEN: full path on localhost\n15:30 @naman DEMO RECORDED https://youtu.be/abc123\n' > .hackathon/state/LOG.md
git remote add origin https://user:secrettoken@github.com/acme/shelterly.git
git add -A >/dev/null 2>&1 && git -c user.email=t@t -c user.name=t commit -q -m init
 ) >/dev/null 2>&1 || no "the showcase fixture builds"
readme0=$(cksum < "$F/README.md")
show(){ (cd "$F" && HK_ROOT=$F HK_DIR=$F/.hackathon HK_PLUGIN=$HARN HK_BIN=$T/loghk node "$HARN/bin/ext/showcase" "$@" 2>&1); }
s0=$(date +%s); o=$(HK_NO_BROWSER=1 show); rc=$?; s1=$(date +%s)
SD=$F/.hackathon/showcase
has "hk showcase prints its summary" "$o" "SHOWCASE .hackathon/showcase/"; [ $rc = 0 ] && ok "...exit 0" || no "...exit 0" "rc=$rc"
[ $((s1 - s0)) -le 30 ] && ok "...in under 30 s here" || no "...fast" "$((s1 - s0)) s"
for f in architecture.svg architecture.mmd README.project.md submission.md; do [ -s "$SD/$f" ] || no "writes $f"; done; ok "writes architecture.svg, .mmd, README.project.md and submission.md"
python3 -c "import sys, xml.etree.ElementTree as E; E.parse(sys.argv[1])" "$SD/architecture.svg" 2>/dev/null && ok "the SVG is valid XML" || no "the SVG is valid XML"
svgt=$(cat "$SD/architecture.svg"); mmd=$(cat "$SD/architecture.mmd")
for w in Anthropic Stripe '>/<' '>/plan<' '/api/plan' Supabase LOAD-BEARING 'lib/claude.ts:2'; do case $svgt in *"$w"*) ;; *) no "the SVG has $w";; esac; done
ok "the SVG has every sponsor, each demo-path screen, the API route, the data store, the call site, LOAD-BEARING"
hasnt "...a MISSING sponsor is not drawn" "$svgt" "Keenable"
n1=$(grep -c '<g><rect' "$SD/architecture.svg"); n2=$(grep -cE '^ +[a-z][a-z0-9]*[[(]' "$SD/architecture.mmd")
[ "$n1" = "$n2" ] && ok "the Mermaid has the same $n1 nodes" || no "the Mermaid has the same nodes" "svg $n1, mmd $n2"
for w in Anthropic Stripe '"/plan"' Supabase 'class p0 lb'; do case $mmd in *"$w"*) ;; *) no "the Mermaid has $w";; esac; done; ok "...with the sponsors, the screens and LOAD-BEARING styled"
r=$(cat "$SD/README.project.md")
miss=; for h in "## The problem" "## How it works" "## Sponsor tech" "## Demo" "## Run it locally" "## What's real and what's mocked" "## What's next" "## Team"; do case $r in *"$h"*) ;; *) miss="$miss | $h";; esac; done
[ -z "$miss" ] && ok "the README has every section" || no "the README has every section" "missing$miss"
has "...opens with the one-line pitch" "$(sed -n 3p "$SD/README.project.md")" "> For people sleeping rough"
[ "$(wc -l < "$SD/README.project.md")" -lt 120 ] && ok "...under 120 lines" || no "...under 120 lines"
has "...the FAKE: item is listed as mocked" "$(sed -n '/^## What.s real/,/^## /p' "$SD/README.project.md")" "payouts to shelters are simulated"
has "...the load-bearing call and where" "$r" '**Anthropic**: load-bearing, called at `lib/claude.ts:2`'
has "...the demo video from the board" "$r" "https://youtu.be/abc123"; has "...run it in 3 commands" "$r" "npm run dev"
has "...what's next from PITCH.md's Not built" "$r" "SMS booking for people without data"; has "...the team from PLAN.md" "$r" "@naman (kits, video)"
sub=$(cat "$SD/submission.md")
miss=; for h in "Project name" "Tagline" "Inspiration" "What it does" "How we built it" "Challenges we ran into" "Accomplishments" "What we learned" "What's next" "Built with" "Links"; do case $sub in *"## $h"*) ;; *) miss="$miss | $h";; esac; done
[ -z "$miss" ] && ok "submission.md has every form field" || no "submission.md has every form field" "missing$miss"
has "...built-with tags from the sponsors and frameworks" "$sub" "Anthropic, Stripe, Next.js"; has "...the repo link" "$sub" "https://github.com/acme/shelterly"
hasnt "...with the credentials stripped from the remote URL" "$sub$r" "secrettoken"
has "screenshots: skipped cleanly with no browser" "$o" "screens    skipped: no browser"
o=$(show --no-screens); has "...or with --no-screens" "$o" "skipped: --no-screens"
o=$(show); has "...and when nothing answers at the URL" "$o" "nothing answers at http://127.0.0.1:9"
grep -q "SHOWCASE 0 screens, diagram 1 sponsors load-bearing" "$T/board.log" 2>/dev/null && ok "logs SHOWCASE for the team (FYI)" || no "logs SHOWCASE" "$(tail -n 2 "$T/board.log" 2>/dev/null)"
[ "$(cksum < "$F/README.md")" = "$readme0" ] && ok "the real README.md is untouched without --apply-readme" || no "README.md untouched"
o=$(show --apply-readme); has "--apply-readme merges it" "$o" "README.md merged"
[ "$(sed -n 1p "$F/README.md")" = "# Shelterly" ] && ok "...the generated README comes first" || no "...the generated README comes first" "$(sed -n 1p "$F/README.md")"
grep -q '^## License' "$F/README.md" && grep -q 'MIT, see LICENSE' "$F/README.md" && ok "...an old section it lacks is kept" || no "...an old section it lacks is kept"
[ "$(grep -c '^## Demo$' "$F/README.md")" = 1 ] && ok "...no section twice" || no "...no section twice"
[ "$(cksum < "$SD/README.before.md")" = "$readme0" ] && ok "...the old README is saved first" || no "...the old README is saved first"
o=$(cd "$F" && HK_OFF_showcase=1 node "$HARN/bin/ext/showcase" 2>&1); has "HK_OFF_showcase=1 turns it off" "$o" "hk showcase: off"
o=$(cd "$F" && HK_ROOT=$F HK_BIN=$T/fakehk node "$HARN/bin/ext/showcase" 2>&1); has "the setting showcase=off turns it off" "$o" "off for this project"
E2=$T/showempty; newrepo "$E2"; o=$(cd "$E2" && HK_ROOT=$E2 HK_PLUGIN=$HARN HK_NO_BROWSER=1 node "$HARN/bin/ext/showcase" 2>&1); rc=$?
has "no PLAN.md: one line, and the rest is still written" "$o" "note: PLAN.md: none"; [ -s "$E2/.hackathon/showcase/README.project.md" ] && [ $rc = 0 ] && ok "...exit 0 with a README to fill in" || no "...exit 0 with a README"

echo; echo "naman.sh: passed $pass, failed $fail"; [ $fail = 0 ]
