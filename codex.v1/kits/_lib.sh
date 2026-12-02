# Shared by kits/*/check.sh (sourced, never run). One cheap call, 8 s at most, one line: OK or FIX <what to do>.
# Keys come from the environment, else from the project's .env.local or .env (HK_ROOT, else the current folder).
# A key is never printed, logged or put on a command line: curl reads the auth header from stdin.
KIT=${KIT:-kit}
ok(){ echo "OK   $KIT: $*"; exit 0; }
fix(){ echo "FIX  $KIT: $*"; exit 0; }
envget(){ # envget NAME -> its value (environment first, then .env.local, then .env)
  case $1 in ''|*[!A-Za-z0-9_]*) return 0;; esac
  _v=$(printenv "$1" 2>/dev/null); [ -n "$_v" ] && { printf '%s' "$_v"; return 0; }
  for _f in "${HK_ROOT:-.}/.env.local" "${HK_ROOT:-.}/.env"; do [ -f "$_f" ] || continue
    _v=$(tr -d '\r' < "$_f" | grep -E "^(export +)?$1=" | tail -n 1 | sed -E "s/^(export +)?$1=//; s/^[\"']//; s/[\"'][[:space:]]*\$//; s/[[:space:]]+\$//")
    [ -n "$_v" ] && { printf '%s' "$_v"; return 0; }; done; return 0; }
need(){ # need NAME "where to get it" -> sets KEY, or prints FIX and exits
  KEY=$(envget "$1"); [ -n "$KEY" ] || fix "$1 is not set: get one at $2, then put $1=... in .env.local"; }
# req METHOD URL "Header: v<newline>Header: v" [BODY] -> CODE (000 = no answer) and RESP (first 300 bytes)
req(){ command -v curl >/dev/null 2>&1 || fix "curl is missing: brew install curl"
  _t=$(mktemp 2>/dev/null || echo "/tmp/kit.$$")
  if [ -n "${4:-}" ]; then CODE=$(printf '%s\n' "$3" | curl -sS -o "$_t" -w '%{http_code}' --max-time 8 -X "$1" -H @- --data-binary "$4" "$2" 2>/dev/null) || true
  else CODE=$(printf '%s\n' "$3" | curl -sS -o "$_t" -w '%{http_code}' --max-time 8 -X "$1" -H @- "$2" 2>/dev/null) || true; fi
  CODE=${CODE:-000}; RESP=$(head -c 300 "$_t" 2>/dev/null | tr '\n\r' '  '); rm -f "$_t"; }
# verdict "what worked" "where to make a new key": the common answers to CODE
verdict(){
  case $CODE in
    2??) ok "$1";;
    000) fix "couldn't reach ${URLHOST:-the API} (8 s limit): check the network (venue wifi, VPN) and the URL, then retry";;
    401|403) fix "the key was refused ($CODE): make a new one at $2 and update .env.local";;
    402) fix "billing: out of credits or no payment method ($CODE): add credits at $2";;
    429) fix "rate limited right now (429): the key works; wait a minute or raise the plan's limit";;
    *) fix "HTTP $CODE: $(printf '%s' "$RESP" | cut -c1-140)";;
  esac; }
