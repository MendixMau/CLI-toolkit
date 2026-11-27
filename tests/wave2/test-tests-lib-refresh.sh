#!/usr/bin/env bash
# Usage: bash test-tests-lib-refresh.sh [path-to-bin/lib/tests-lib.sh]
#
# Fixture for bin/lib/tests-lib.sh (third field build F4-1: init skipped a tests/lib.js byte-identical to the
# previously shipped journeys-lib.js). The earlier versions are the REAL shipped files, read from this repo's git
# history (git show <commit>:project-bin/journeys-lib.js); without git history the history cases SKIP.
#   1. every earlier version in git history has its hash in bin/lib/journeys-lib-shipped.txt (the list is kept)
#   2. a tests/lib.js equal to the previous shipped version is refreshed, and says so
#   3. a CRLF copy of it (a Windows checkout) is refreshed too
#   4. an edited one is left alone, return 3, with the diff to read
#   5. a missing one is created; a current one is left silent
set -uo pipefail
SUT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/lib/tests-lib.sh}"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0"; exit 0; }
TK="$(cd "$(dirname "$SUT")/../.." && pwd)"
. "$SUT"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && echo "         got: $2"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/tests-lib.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
cur="$(_mxtk_tl_sha "$TK/project-bin/journeys-lib.js")"

# --all --full-history (review of r7): plain `git log -- <file>` simplifies history and skipped versions shipped on
# merged side branches (ca0b72..., from 90fbef7 / d585fec / 1a6b8a2 / 8f075c7, was missing from the list).
if git -C "$TK" rev-parse --git-dir >/dev/null 2>&1 && [ -n "$(git -C "$TK" log --all --full-history --format=%H -1 -- project-bin/journeys-lib.js 2>/dev/null)" ]; then
  miss=""; n=0; prev=""
  for c in $(git -C "$TK" log --all --full-history --format=%H -- project-bin/journeys-lib.js); do
    git -C "$TK" show "$c:project-bin/journeys-lib.js" > "$WORK/v.js" 2>/dev/null || continue
    h="$(_mxtk_tl_sha "$WORK/v.js")"; [ "$h" = "$cur" ] && continue
    n=$((n+1)); [ -z "$prev" ] && cp "$WORK/v.js" "$WORK/prev.js" && prev=1
    grep -qx "$h" "$TK/bin/lib/journeys-lib-shipped.txt" || miss="$miss ${c:0:7}"
  done
  [ -z "$miss" ] && ok "1. all $n earlier shipped versions in git history are in journeys-lib-shipped.txt" \
                 || bad "1. versions missing from journeys-lib-shipped.txt (append the old hash when you change journeys-lib.js):$miss"
  mkdir -p "$WORK/p2/tests"; cp "$WORK/prev.js" "$WORK/p2/tests/lib.js"
  out="$(mxtk_refresh_tests_lib "$TK" "$WORK/p2" 0 "init: ")"; rc=$?
  [ "$rc" -eq 0 ] && cmp -s "$WORK/p2/tests/lib.js" "$TK/project-bin/journeys-lib.js" && printf '%s' "$out" | grep -q '^init: refreshed tests/lib.js' \
    && ok "2. the previous shipped version is refreshed: $out" || bad "2. previous version refreshed" "rc=$rc $out"
  mkdir -p "$WORK/p3/tests"; sed 's/$/\r/' "$WORK/prev.js" > "$WORK/p3/tests/lib.js"
  out="$(mxtk_refresh_tests_lib "$TK" "$WORK/p3" 0 "")"; rc=$?
  [ "$rc" -eq 0 ] && cmp -s "$WORK/p3/tests/lib.js" "$TK/project-bin/journeys-lib.js" && ok "3. a CRLF copy of it is refreshed too" || bad "3. CRLF" "rc=$rc $out"
  mkdir -p "$WORK/p6/tests"; cp "$WORK/prev.js" "$WORK/p6/tests/lib.js"
  out="$(mxtk_refresh_tests_lib "$TK" "$WORK/p6" 1 "")"; rc=$?
  cmp -s "$WORK/p6/tests/lib.js" "$WORK/prev.js" && printf '%s' "$out" | grep -q 'would refresh' && ok "2b. a dry run only says it would" || bad "2b. dry run" "$out"
else
  echo "  skip - 1-3: no git history of project-bin/journeys-lib.js here"
fi
mkdir -p "$WORK/p4/tests"; { cat "$TK/project-bin/journeys-lib.js"; echo "// project helper"; } > "$WORK/p4/tests/lib.js"; cp "$WORK/p4/tests/lib.js" "$WORK/edited.js"
out="$(mxtk_refresh_tests_lib "$TK" "$WORK/p4" 0 "")"; rc=$?
[ "$rc" -eq 3 ] && cmp -s "$WORK/p4/tests/lib.js" "$WORK/edited.js" && printf '%s' "$out" | grep -q 'edited in the project), left as is. Read: diff' \
  && ok "4. an edited tests/lib.js is left alone, return 3, with the diff to read" || bad "4. edited" "rc=$rc $out"
mkdir -p "$WORK/p5"; out="$(mxtk_refresh_tests_lib "$TK" "$WORK/p5" 0 "")"; rc=$?
[ "$rc" -eq 0 ] && [ -f "$WORK/p5/tests/lib.js" ] && printf '%s' "$out" | grep -q 'created tests/lib.js' || { bad "5. missing created" "rc=$rc $out"; }
out2="$(mxtk_refresh_tests_lib "$TK" "$WORK/p5" 0 "")"
[ "$rc" -eq 0 ] && [ -z "$out2" ] && ok "5. a missing one is created; a current one is silent" || bad "5. current silent" "$out2"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
