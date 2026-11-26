#!/usr/bin/env bash
# Usage: bash test-field-build1-gates.sh [path-to-gate-check.sh]
#
# Findings of field run build1 (Mendix CLI 11.16.1, Linux x64, 2026-11-26), replayed on the files that run
# captured (fixtures/field-build1/: GATE-LOG.tsv, results.jsonl, STAGE6-CLOSE.md, build-plan.md, the hand-derived
# summary.tsv; PROJECT.md is a hand-written register in that project's shape). bin/status.sh is found beside the
# subject. Cases:
#   F-19  a derived "Stage P, needs attention" readout survived a whole build of stage queries that printed Stage P
#         PASS/WAIVED, and final-look read it as NOT YET DUE
#   F-20  a fully waived obligation printed "PASS — 0 of 0 discharged (1 waived)"
#   F-2   the artifact check said module-brief PENDING while Stage 4 accepted the brief merged into the plan
#   F-17  journeys evidence is tests/results.jsonl; a derived summary.tsv's "fail" header blocked Stage 5
#   F-21  status.sh counted a GATE-LOG label with no scripts/*.scm as a script gate-pass
#   F-23  the --adopt usage did not say Stage P is not covered
set -uo pipefail
SUT="${1:-}"
[ -z "$SUT" ] && SUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/gate-check.sh"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
TK="$(cd "$(dirname "$SUT")/.." && pwd)"
. "$TK/bin/lib/portable.sh"
resolve_py >/dev/null 2>&1 || { echo "SKIP: no Python 3 (the gate needs it)"; echo "SCORE: 0/0 nothing to test"; exit 0; }
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not installed (the open-questions collector needs it)"; echo "SCORE: 0/0 nothing to test"; exit 0; }
CAP="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/field-build1"
export TZ=UTC   # mendix-gate.sh wrote local time on a UTC machine
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && echo "         got: $2"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/field-build1.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

# mk <name>: the build1 project at its final state, module Requisitions opened, review with a denominator.
mk() {
  local d="$WORK/$1" s
  mkdir -p "$d/bin" "$d/docs/progress" "$d/tests" "$d/architecture/modules/Requisitions" "$d/design/ui-reviews" "$d/scripts"
  : > "$d/bin/mendix-gate.sh"
  cp "$CAP/PROJECT.md" "$d/PROJECT.md"
  printf 'Waived obligation look/Requisitions: fixture, the LOOK proof is not what these cases test\n' >> "$d/PROJECT.md"
  cp "$CAP/GATE-LOG.tsv" "$d/docs/progress/GATE-LOG.tsv"
  cp "$CAP/results.jsonl" "$d/tests/results.jsonl"
  cp "$CAP/STAGE6-CLOSE.md" "$d/docs/progress/STAGE6-CLOSE.md"
  cp "$CAP/build-plan.md" "$d/architecture/build-plan.md"
  for s in $(grep -oE 'scripts/[0-9][0-9a-z]*-[A-Za-z0-9-]+\.scm' "$CAP/build-plan.md" | sort -u); do : > "$d/$s"; done
  echo '<p>Requisitions review: 6 of 6 pages looked at</p>' > "$d/design/ui-reviews/ui-review-Requisitions-2026-11-26.html"
  echo "$d"
}
cur() { awk '/^## Current stage/{f=1;next} f && /^\*\*/{print;exit}' "$1/PROJECT.md"; }

echo "== F-19: a stale derived readout and final-look =="
d="$(mk f19)"
out="$(bash "$SUT" --no-html "$d" 5 2>&1)"; RC=$?
case "$(cur "$d")" in
  "**Stage 7 — Cutover**, in progress — gates passed: P, 0, 1, 2, 3, 4, 5, 6"*) ok "a stage-5 query rewrites the readout that named Stage P (P is WAIVED in this run)" ;;
  *) bad "readout not moved" "rc=$RC $(cur "$d")" ;;
esac
d="$(mk f19b)"
out="$(bash "$SUT" --no-html "$d" 6 2>&1)"; RC=$?
if printf '%s\n' "$out" | grep -q '^Obligation final-look re-read: this run passes Stages P to 5' \
   && printf '%s\n' "$out" | grep -q '^Obligation final-look PENDING'; then
  ok "final-look deferred on the stale readout is re-read once P..5 pass in the same run"
else bad "final-look should be re-read" "$(printf '%s\n' "$out" | grep 'final-look' | tr '\n' ' ')"; fi
d="$(mk f19c)"; sed -i.bak 's/^\*\*Stage P — Kickoff\*\*.*/**Stage P — Kickoff** typed by hand/' "$d/PROJECT.md"; rm -f "$d/PROJECT.md.bak"
bash "$SUT" --no-html "$d" 5 >/dev/null 2>&1
[ "$(cur "$d")" = "**Stage P — Kickoff** typed by hand" ] && ok "a hand-written readout is still left alone" || bad "hand line replaced" "$(cur "$d")"

echo "== F-20: a waived obligation reads WAIVED =="
d="$(mk f20)"; out="$(bash "$SUT" --no-html "$d" 2>&1)"
l="$(printf '%s\n' "$out" | grep -m1 '^Obligation look ')"
case "$l" in *"WAIVED — 1 of 1 unit(s) waived in the register, 0 performed: fixture"*) ok "look/Requisitions waived prints WAIVED with the reason" ;;
  *) bad "expected WAIVED" "$l" ;; esac
printf '%s\n' "$out" | grep -q 'PASS — 0 of 0 discharged' && bad "a '0 of 0 discharged' PASS is still printed" || ok "no '0 of 0 discharged' PASS line"

echo "== F-2: a brief merged into the plan is the module-brief artifact =="
l="$(printf '%s\n' "$out" | grep -m1 '^Artifact module-brief ')"
case "$l" in *"PRESENT — $d/architecture/build-plan.md"*) ok "module-brief PRESENT from '## Module brief — Requisitions'" ;; *) bad "expected PRESENT" "$l" ;; esac
d="$(mk f2b)"; sed -i.bak 's/^## Module brief — Requisitions/## Notes/' "$d/architecture/build-plan.md"; rm -f "$d/architecture/build-plan.md.bak"
l="$(bash "$SUT" --no-html "$d" 2>&1 | grep -m1 '^Artifact module-brief ')"
case "$l" in *PENDING*) ok "without the section the artifact is PENDING again" ;; *) bad "expected PENDING" "$l" ;; esac

echo "== F-17: journeys evidence is tests/results.jsonl =="
d="$(mk f17)"; out="$(bash "$SUT" --no-html "$d" 5 2>&1)"; RC=$?
l="$(printf '%s\n' "$out" | grep -m1 '^Obligation journeys ')"
case "$l" in *"PASS — 1 of 1 discharged"*) ok "journeys discharged by tests/results.jsonl with no summary.tsv" ;; *) bad "journeys should pass" "$l" ;; esac
: > "$d/tests/results.jsonl"; l="$(bash "$SUT" --no-html "$d" 5 2>&1 | grep -m1 '^Obligation journeys ')"
case "$l" in *PENDING*) ok "an empty tests/results.jsonl leaves journeys PENDING" ;; *) bad "empty results should not discharge" "$l" ;; esac
d="$(mk f17b)"; mkdir -p "$d/.claude/loop/verify/Requisitions"; cp "$CAP/derived-summary.tsv" "$d/.claude/loop/verify/Requisitions/summary.tsv"
touch -t 202611260900 "$d/design/ui-reviews/ui-review-Requisitions-2026-11-26.html"   # the summary is the newest report, as in the field
out="$(bash "$SUT" --no-html "$d" 5 2>&1)"; RC=$?
if [ "$RC" -eq 0 ] && printf '%s\n' "$out" | grep -q '^Report disposition (findings filed?): MANUAL — .*summary.tsv, a verify-module.sh log the Mendix CLI route never writes' \
   && ! printf '%s\n' "$out" | grep -q 'BLOCKED by report-disposition-check'; then
  ok "the captured derived summary.tsv no longer blocks Stage 5 (was exit 1), and is not read as a pass"
else bad "derived summary.tsv should not block" "rc=$RC $(printf '%s\n' "$out" | grep -E '^Report disposition|BLOCKED' | tr '\n' ' ')"; fi

echo "== F-21: status.sh counts scripts, not labels =="
if [ -f "$TK/bin/status.sh" ]; then
  d="$(mk f21)"; l="$(bash "$TK/bin/status.sh" "$d" 2>&1 | grep -m1 'scripts:')"
  case "$l" in *"16 written, 16 gate-pass, 16 done-"*) ok "16 written, 16 gate-pass (the break label has no script), 16 done-" ;; *) bad "wrong counts" "$l" ;; esac
else bad "bin/status.sh not found beside the subject"; fi

echo "== F-23: --adopt says Stage P is not covered =="
l="$(bash "$SUT" 2>&1)"
printf '%s' "$l" | grep -q -- '--adopt <stage>.*Stage P is NOT covered' && ok "usage names --adopt and that Stage P is not covered" || bad "usage text" "$l"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
