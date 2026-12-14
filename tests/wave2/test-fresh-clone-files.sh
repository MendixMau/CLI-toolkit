#!/usr/bin/env bash
# Usage: bash tests/wave2/test-fresh-clone-files.sh /path/to/bin/sync-project.sh
#
# A fresh clone of a Mendix CLI project lacks what is gitignored or was never written (field round 3,
# a fresh-clone reproducibility test of an unattended build): .mendix-port (so `bin/mendix-serve.sh start`
# said "no port"), a theme-cache/ entry (app/theme-cache/ was committed and conflicted on pull) and
# tests/package.json (journeys: "Cannot find module 'playwright'"). sync-project.sh, the documented
# after-clone step, now restores all three, never overwrites, and is idempotent; the .gitignore it
# extends is the captured init-written one (fixtures/fresh-clone-files/CAPTURE.md), LF and CRLF.
set -uo pipefail
SYNC="${1:?usage: test-fresh-clone-files.sh /path/to/bin/sync-project.sh}"
TK="$(cd "$(dirname "$SYNC")/.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/fresh-clone-files"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
export MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_LEAKGUARD_DENYFILE="$WORK/deny"
unset MENDIX_MCP_URL MENDIX_MCP_PORT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }

clone() {  # clone <name> [crlf] → a committed project as a fresh clone has it
  local d="$WORK/$1"
  mkdir -p "$d/bin" "$d/app/theme-cache/web" "$d/tests"
  cp "$TK/project-bin/mendix-serve.sh" "$d/bin/"
  printf '# PROJECT.md\n' > "$d/PROJECT.md"
  printf 'body{}\n' > "$d/app/theme-cache/web/theme.compiled.css"
  if [ "${2:-}" = crlf ]; then sed 's/$/\r/' "$FX/init-written.gitignore" > "$d/.gitignore"; else cp "$FX/init-written.gitignore" "$d/.gitignore"; fi
  git -C "$d" init -q && git -C "$d" add -A && git -C "$d" -c user.email=t@t -c user.name=t commit -qm clone
  printf '%s' "$d"
}

echo "fresh clone: sync restores .mendix-port, theme-cache/, tests/package.json"
d="$(clone lf)"
out="$(bash "$SYNC" "$d" 2>&1)"
[ -s "$d/.mendix-port" ] && grep -qE '^[0-9]+$' "$d/.mendix-port" && ok ".mendix-port created with a port" || bad ".mendix-port: $(cat "$d/.mendix-port" 2>&1)"
grep -qx 'theme-cache/' "$d/.gitignore" && ok "theme-cache/ added to .gitignore" || bad "no theme-cache/ line"
case "$out" in *"untrack it: git rm -r --cached app/theme-cache/"*) ok "the tracked app/theme-cache/ is named with the untrack command" ;; *) bad "no untrack note" ;; esac
grep -q '"playwright": "[0-9]' "$d/tests/package.json" 2>/dev/null && ok "tests/package.json pins playwright" || bad "tests/package.json: $(cat "$d/tests/package.json" 2>&1)"
case "$out" in *"npm install"*) ok "the sync output says npm install" ;; *) bad "no npm install step printed" ;; esac
port="$(cat "$d/.mendix-port")"; printf '{"devDependencies":{"playwright":"9.9.9"}}\n' > "$d/tests/package.json"
bash "$SYNC" "$d" >/dev/null 2>&1
[ "$(cat "$d/.mendix-port")" = "$port" ] && ok "second sync keeps the port" || bad "port changed on re-run"
[ "$(grep -cx 'theme-cache/' "$d/.gitignore")" = 1 ] && ok "second sync does not re-add theme-cache/" || bad "theme-cache/ duplicated"
grep -q '9.9.9' "$d/tests/package.json" && ok "an existing tests/package.json is never overwritten" || bad "package.json overwritten"

d="$(clone crlf crlf)"; bash "$SYNC" "$d" >/dev/null 2>&1
[ "$(grep -c $'^theme-cache/\r$' "$d/.gitignore")" = 1 ] && ok "CRLF .gitignore: theme-cache/ appended once, in CRLF" || bad "CRLF: $(grep -n theme-cache "$d/.gitignore" | od -c | head -2)"
[ "$(grep -c '^\.mendix-port' "$d/.gitignore")" = 1 ] && ok "CRLF .gitignore: existing entries not re-appended" || bad "CRLF duplicates"

d="$(clone envport)"; MENDIX_MCP_PORT=7363 bash "$SYNC" "$d" >/dev/null 2>&1
[ ! -e "$d/.mendix-port" ] && ok "MENDIX_MCP_PORT set (a harness owns the server) → no .mendix-port" || bad ".mendix-port written despite MENDIX_MCP_PORT"

echo "passed $PASS, failed $FAIL"
[ "$FAIL" -eq 0 ]
