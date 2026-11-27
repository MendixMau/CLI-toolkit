#!/usr/bin/env bash
# Usage: bash tests/wave2/test-init-blank-fail.sh [path-to-bin/init-project.sh]
#
# A FAILED blank-app fix must leave its log ignored (independent review of r6, 2026-11-27: init wrote the
# .init-blank.log ignore line only at its end, after the success path, so the exit 2 of a failed run-lisp left an
# unignored log, which holds run-lisp's quoted source lines, in the project). A fake Mendix CLI, named mendix-linux
# so init skips the host JDK probe (container mode), makes `create-project` write an .mpr and `run-lisp` fail with
# exit 44 (the CLI's real exit for a script error, mendixcli-lisp-rules.md rule 14) and an error line.
#   1. init exits 2 and says the fix failed
#   2. .init-blank.log exists and .gitignore lists it (git check-ignore agrees in a git repo)
#   3. the generated admin password does not appear in the log (the redaction still runs)
set -uo pipefail
SUT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/init-project.sh}"
[ -f "$SUT" ] || { echo "SKIP: no init-project.sh at $SUT"; echo "SCORE: 0/0"; exit 0; }
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && echo "         got: $2"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/init-fail.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/fake" "$WORK/home"
cat > "$WORK/fake/mendix-linux" <<'EOF'
#!/bin/sh
case "$1" in
  create-project) while [ $# -gt 0 ]; do [ "$1" = --output-dir ] && d="$2"; [ "$1" = --app-name ] && n="$2"; shift; done
                  mkdir -p "$d"; : > "$d/$n.mpr"; exit 0 ;;
  run-lisp) f="$3"; echo "error MML1003 at line 3: $(sed -n 3p "$f")" >&2; exit 44 ;;
  *) exit 0 ;;
esac
EOF
chmod +x "$WORK/fake/mendix-linux"
P="$WORK/proj"; mkdir -p "$P"; git -C "$P" init -q 2>/dev/null || true
out="$(HOME="$WORK/home" MENDIX_BIN="$WORK/fake/mendix-linux" MENDIX_MCP_PORT=1 bash "$SUT" "$P" --blank Fake 2>&1)"; rc=$?
[ "$rc" -eq 2 ] && grep -q 'blank-app fix failed' <<<"$out" && ok "1. a failed blank-fix exits 2 and says so" || bad "1. exit" "rc=$rc $out"
if [ -f "$P/.init-blank.log" ] && grep -qxF '.init-blank.log' "$P/.gitignore" 2>/dev/null; then
  if git -C "$P" rev-parse --git-dir >/dev/null 2>&1; then
    git -C "$P" check-ignore -q .init-blank.log && ok "2. the failure log is ignored (.gitignore line; git check-ignore agrees)" || bad "2. git does not ignore it"
  else ok "2. the failure log is listed in .gitignore"; fi
else bad "2. failure log not ignored" "$(ls -a "$P"; cat "$P/.gitignore" 2>/dev/null)"; fi
pw="$(head -1 "$WORK/home/.mendix-mcp/proj.admin-password" 2>/dev/null)"
[ -n "$pw" ] && ! grep -qF "$pw" "$P/.init-blank.log" && grep -q 'admin password: see' "$P/.init-blank.log" && ok "3. the log is redacted (no password, the pointer instead)" || bad "3. redaction" "$(cat "$P/.init-blank.log" 2>/dev/null)"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
