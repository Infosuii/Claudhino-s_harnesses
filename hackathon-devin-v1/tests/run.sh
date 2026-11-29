#!/usr/bin/env bash
# hackathon-devin-v1 checks: hk engine under the Devin hook dialect, hooks as wired in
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
python3 -c "import json; json.load(open('$P/hooks.json')); json.load(open('$P/.devin-plugin/plugin.json'))" \
  && ok "json manifests" || bad "json manifests"
for f in "$P"/skills/*/SKILL.md; do
  head -6 "$f" | grep -q '^name:' && head -6 "$f" | grep -q '^description:' \
    || bad "frontmatter: ${f#$P/}"
done
grep -rl '/hackathon:' "$P"/skills/*/SKILL.md | grep -v unslop | grep -v frontend-design \
  && bad "claude command names left in skills" || ok "skill command names"
grep -c 'trigger: manual' "$P"/rules/*.md | grep -c ':0$' >/dev/null && bad "rules missing manual trigger" || ok "rules manual trigger"

[ $fail = 0 ] && echo "hackathon-devin-v1: all checks passed" || echo "hackathon-devin-v1: FAILURES"
exit $fail
