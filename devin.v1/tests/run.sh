#!/usr/bin/env bash
# devin.v1 checks: hk engine under the Devin hook dialect, hooks as wired in
# hooks.json, and skill/frontmatter integrity. Runs on Linux/macOS/Git-Bash.
set -u
cd "$(dirname "$0")/.."; P=$(pwd); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fail=0; ok(){ printf 'ok  %s\n' "$1"; }; bad(){ printf 'BAD %s\n' "$1"; fail=1; }
export HK_HOOK_FORMAT=devin

# --- scratch project + local remote -------------------------------------------------
git init -q --bare "$T/remote.git"
mkdir "$T/proj" && cd "$T/proj"
git init -q && git config user.email t@t && git config user.name t
echo x > f.txt && git add -A && git commit -qm init
git remote add origin "$T/remote.git" && git push -q -u origin HEAD 2>/dev/null || git push -q origin HEAD

HK=$P/bin/hk; HKD=$P/bin/hkd
export HK_ROOT=$T/proj

bash "$HK" install-project --mcp none >/dev/null || bad "install-project"
bash "$HK" init devin1 >/dev/null || bad "init"
bash "$HK" add t1 "files: f.txt; done: exists" >/dev/null || bad "add"
bash "$HK" claim t1 >/dev/null || bad "claim"

# --- hook output dialect ------------------------------------------------------------
out=$(printf '{"tool_name":"exec","tool_input":{"command":"echo hi"},"cwd":"%s"}' "$T/proj" | bash "$HKD" PreToolUse pretool)
case $out in *'"decision"'*|'') ok "pretool (clean)";; *) bad "pretool output: $out";; esac

out=$(printf '{"tool_name":"exec","tool_input":{"command":"rm -rf /tmp/x"},"cwd":"%s"}' "$T/proj" | bash "$HKD" PermissionRequest permit)
case $out in *'"decision":"approve"'*|*'"decision":"block"'*|'') ok "permit json";; *) bad "permit output: $out";; esac

out=$(echo '{}' | bash "$HKD" SessionStart session-start)
case $out in *additionalContext*|'') ok "session-start wraps context";; *) bad "session-start: $out";; esac

out=$(echo '{}' | bash "$HKD" PostCompaction rules)
case $out in *hookEventName*PostCompaction*|'') ok "post-compact rules";; *) bad "post-compact: $out";; esac

# no Claude-format leak in any wrapped output
for e in PreToolUse PermissionRequest; do
  out=$(printf '{"tool_name":"exec","tool_input":{"command":"true"},"cwd":"%s"}' "$T/proj" | bash "$HKD" $e pretool 2>/dev/null)
  case $out in *permissionDecision*|*'"behavior"'*) bad "claude dialect leaked ($e)";; esac
done
case $(echo '{}' | bash "$HKD" PostToolUse posttool) in *permissionDecision*) bad "claude dialect leaked (posttool)";; *) ok "dialect clean";; esac

# --- files ---------------------------------------------------------------------------
(cd "$P" && node -e 'for (const f of ["hooks.json", ".devin-plugin/plugin.json", "skill-overrides.json"]) JSON.parse(require("fs").readFileSync(f, "utf8"))') \
  && ok "json manifests" || bad "json manifests"
for f in "$P"/skills/*/SKILL.md; do
  head -6 "$f" | grep -q '^name:' && head -6 "$f" | grep -q '^description:' \
    || bad "frontmatter: ${f#$P/}"
done
grep -rl '/hackathon:' "$P"/skills/*/SKILL.md | grep -v unslop | grep -v frontend-design \
  && bad "claude command names left in skills" || ok "skill command names"
# the skills are generated from hackathon-team-v5/commands (scripts/build-hosts.js): a hand edit or a stale override is caught here
R=$(cd "$P/.." && pwd); [ -f "$R/scripts/build-hosts.js" ] && { node "$R/scripts/build-hosts.js" --check >/dev/null 2>&1 && ok "skills match the Claude commands (build-hosts --check)" || bad "skills out of date: node scripts/build-hosts.js"
  K=$(mktemp -d); cp -R "$R/scripts" "$R/hackathon-team-v5" "$R/devin.v1" "$R/codex.v1" "$K/"; echo "drift" >> "$K/devin.v1/skills/claim/SKILL.md"
  node "$K/scripts/build-hosts.js" --check 2>&1 | grep -q 'devin.v1/skills/claim/SKILL.md' && ok "a hand edit to a Devin skill fails the check" || bad "a hand edit to a Devin skill went unnoticed"
  node -e 'const f=process.argv[1],j=JSON.parse(require("fs").readFileSync(f));j.setup["6. Models, in one line"]=undefined;j.setup["9. Gone"]="x";require("fs").writeFileSync(f,JSON.stringify(j))' "$K/devin.v1/skill-overrides.json"
  node "$K/scripts/build-hosts.js" --check 2>&1 | grep -q 'no line starts with "9. Gone"' && ok "a stale override fails the build" || bad "a stale override went unnoticed"; rm -rf "$K"; }
grep -c 'trigger: manual' "$P"/rules/*.md | grep -c ':0$' >/dev/null && bad "rules missing manual trigger" || ok "rules manual trigger"

[ $fail = 0 ] && echo "devin.v1: all checks passed" || echo "devin.v1: FAILURES"
exit $fail
