#!/usr/bin/env bash
# Usage: bash test-journeys-lib.sh [path-to-journeys-lib.js]
#
# Fixture for project-bin/journeys-lib.js (installed into projects as tests/lib.js). No browser and no Mendix app:
# fixtures/journeys-lib-harness.js loads the REAL lib with stub page / browser objects and asserts the rules the
# Stage 6 gate relies on: an empty step is FAIL, a failed screenshot is FAIL and shot() creates its folder,
# pickCombo prefers an exact match / fails on ambiguity / reads back, plan() lines, a second session, the
# settings that replaced one pilot's names. What it cannot prove: Playwright and Mendix behaviour (real selectors,
# the combo box DOM, the logout POST); see the lib's header.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUT="${1:-$HERE/../../project-bin/journeys-lib.js}"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
command -v node >/dev/null 2>&1 || { echo "SKIP: node not installed"; echo "SCORE: 0/0 nothing to test"; exit 0; }
P=0; F=0
if grep -nE 'CP-2|/p/dashboard|procurement@|finance@' "$SUT"; then
  F=$((F+1)); echo "  FAIL - pilot-specific names are back in the lib (lines above)"
else P=$((P+1)); echo "  ok   - no pilot tag, pilot route or pilot persona map in the lib"; fi
node --check "$SUT" && { P=$((P+1)); echo "  ok   - node --check"; } || { F=$((F+1)); echo "  FAIL - node --check"; }
out="$(node "$HERE/fixtures/journeys-lib-harness.js" selftest "$SUT" 2>&1)"; rc=$?
printf '%s\n' "$out" | grep -v '^SCORE:'
s="$(printf '%s\n' "$out" | sed -n 's/^SCORE: \([0-9]*\)\/\([0-9]*\)$/\1 \2/p')"
if [ -n "$s" ]; then set -- $s; P=$((P+$1)); F=$((F+$2-$1)); else F=$((F+1)); echo "  FAIL - harness did not finish (rc=$rc)"; fi
[ "$rc" -ne 0 ] && [ -n "$s" ] && [ "$1" = "$2" ] && { F=$((F+1)); echo "  FAIL - harness exit $rc with no failed assertion"; }
# Field run build1 helpers (F-13 CONTROL mode, F-15 loginRefused, F-16 rowByText / messageDialog); build2 F-11 nav.
out="$(node "$HERE/fixtures/journeys-lib-r2-harness.js" "$SUT" 2>&1)"; rc=$?
printf '%s\n' "$out" | grep -v '^SCORE:'
s="$(printf '%s\n' "$out" | sed -n 's/^SCORE: \([0-9]*\)\/\([0-9]*\)$/\1 \2/p')"
if [ -n "$s" ]; then set -- $s; P=$((P+$1)); F=$((F+$2-$1)); else F=$((F+1)); echo "  FAIL - r2 harness did not finish (rc=$rc)"; fi
[ "$rc" -ne 0 ] && [ -n "$s" ] && [ "$1" = "$2" ] && { F=$((F+1)); echo "  FAIL - r2 harness exit $rc with no failed assertion"; }
echo ""
echo "SCORE: $P/$((P+F))"
[ "$F" -eq 0 ]
