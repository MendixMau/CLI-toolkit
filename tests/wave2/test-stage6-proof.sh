#!/usr/bin/env bash
# Usage: bash test-stage6-proof.sh [path-to-gate-check.sh]
#
# Fixture for the Stage 6 proof rules of gate-check.sh (kit round 2). Pilot project round 2: the
# Stage 6 close counted results from a fix run, not from a run of the final build, and three app
# rules (1, 8, 9) were marked "partial" while the gate passed. The gate now reads tests/results.jsonl
# and docs/progress/GATE-LOG.tsv and must FAIL on: a stale result, a non-PASS result, a missing
# result, a "partial" rule without a dated ACCEPTED-RISK line. A clean project must still PASS.
#
# 2026-11-25, three holes an audit found by running the gate on a scaffolded project (cases 7 to 10):
#   7.  GATE-LOG.tsv was read for its newest timestamp only: Stage 6 passed with every row FAIL.
#   8.  ...and with no GATE-LOG.tsv at all.
#   9.  A one-byte test-report.html was the "test surface", a file nothing on the Mendix CLI route writes. The
#       surface there is tests/results.jsonl + docs/progress/STAGE6-CLOSE.md; mk() no longer writes test-report.html.
#   10. Stage 6 passed while an obligation reported FAULT. It now FAILs on that route; a waiver clears it.
# GATE-LOG lines are hand-written in the shape project-bin/mendix-gate.sh note() appends (time, row, gate, result,
# seconds): no Mendix CLI on the authoring machine, so this is not a capture from a real run.
set -uo pipefail
SUT="${1:-}"
[ -z "$SUT" ] && SUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/gate-check.sh"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
command -v python3 >/dev/null 2>&1 || { echo "SKIP: python3 not installed"; exit 0; }
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && echo "         got: $2"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/stage6-proof.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

# mk <name>: a Mendix CLI project at Stage 6 with a clean, fresh proof. Variants edit it afterwards.
# GATE-LOG last row 2026-11-09 10:00:00 local; results at 2026-11-09 11:00:00 local, so fresh.
mk() {
  local d="$WORK/$1"
  mkdir -p "$d/bin" "$d/docs/progress" "$d/tests" "$d/ui-reviews"
  : > "$d/bin/mendix-gate.sh"
  echo x > "$d/ui-reviews/ui-review-2026-11-09.html"
  printf '# Project\n' > "$d/PROJECT.md"
  mkdir -p "$d/analysis"
  printf '# SME questions\n\n| ID | Question | Status |\n|---|---|---|\n' > "$d/analysis/sme-questions.md"
  printf 'time\trow\tgate\tresult\tseconds\n2026-11-09 09:00:00\tR1\tcheck\tPASS\t2\n2026-11-09 10:00:00\tfinal\tbuild\tPASS\t90\n' > "$d/docs/progress/GATE-LOG.tsv"
  local ts; ts="$(python3 -c 'from datetime import datetime;print(datetime(2026,11,9,11,0,0).astimezone().isoformat())')"
  : > "$d/tests/results.jsonl"
  local id
  for id in T-01 T-02; do
    printf '{"t":"%s","run":"r1","id":"%s","status":"PASS"}\n' "$ts" "$id" >> "$d/tests/results.jsonl"
  done
  cat > "$d/docs/progress/STAGE6-CLOSE.md" <<'EOF'
unhappy-path-testing: 14/14 cases PASS of 14 planned (T-02) evidence tests/results.jsonl
journey-proof: 2/2 journeys PASS of 2 planned (T-01, T-02) evidence docs/progress/snapshots
security-is-not-a-later-script: S-check 0 open of 31 entities, review report 2026-11-09
app-rule 1: PASS two-session accept race, 3 runs (T-02)
app-rule 8: PASS Default config demo mode off, no keys (grep, 0 hits)
app-rule 9: PASS 6 indexes for 6 XPath filter attributes on list pages
EOF
  echo "$d"
}
# verdict <dir>: the final "Stage 6 ..." line of the gate, plus its exit code in $RC.
verdict() {
  local out; out="$(bash "$SUT" "$1" 6 2>&1)"; RC=$?
  OUT="$(printf '%s\n' "$out" | grep -E '^Stage 6 (PASSED|FAILED|NOT STARTED|PENDING)|^Why, specifically|^- ' | tr '\n' ' ')"
  FULL="$out"
}

# 1. clean pass
d="$(mk clean)"; verdict "$d"
[ "$RC" -eq 0 ] && ok "clean fresh proof passes (exit 0)" || bad "clean fresh proof should pass" "rc=$RC $OUT"

# 2. stale result: model changed after the tests ran
d="$(mk stale)"; printf '2026-11-09 12:30:00\tfix\tbuild\tPASS\t90\n' >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'older than the last model change' && printf '%s' "$FULL" | grep -q 're-run it against the final build'; then
  ok "result older than the last GATE-LOG row fails and says what to do"
else bad "stale result should fail with a re-run instruction" "rc=$RC $OUT"; fi

# 3. non-PASS result (newest run of T-02 failed)
d="$(mk nonpass)"
ts2="$(python3 -c 'from datetime import datetime;print(datetime(2026,11,9,11,30,0).astimezone().isoformat())')"
printf '{"t":"%s","run":"r2","id":"T-02","status":"FAIL"}\n' "$ts2" >> "$d/tests/results.jsonl"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-02: last run is FAIL, not PASS'; then ok "non-PASS last result fails"
else bad "non-PASS result should fail" "rc=$RC $OUT"; fi

# 3b. an older FAIL followed by a newer all-PASS run is fine (only the newest run counts)
d="$(mk recovered)"
tsold="$(python3 -c 'from datetime import datetime;print(datetime(2026,11,9,10,30,0).astimezone().isoformat())')"
printf '{"t":"%s","run":"r0","id":"T-02","status":"FAIL"}\n' "$tsold" >> "$d/tests/results.jsonl"; verdict "$d"
[ "$RC" -eq 0 ] && ok "older FAIL with a newer PASS run passes" || bad "newest run should decide" "rc=$RC $OUT"

# 3c. one failing step inside the newest run fails the test
d="$(mk stepfail)"
printf '{"t":"%s","run":"r1","id":"T-01","status":"FAIL"}\n' "$ts2" >> "$d/tests/results.jsonl"; verdict "$d"
[ "$RC" -eq 1 ] && ok "a failing step in the newest run fails the test" || bad "step FAIL should fail" "rc=$RC $OUT"

# 4. named test with no record, and no results file at all
d="$(mk unrecorded)"; printf 'journey-proof: 3 journeys PASS (T-01, T-02, T-03)\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-03 has no record'; then ok "named test without a result fails"
else bad "unrecorded test should fail" "rc=$RC $OUT"; fi
d="$(mk noresults)"; rm "$d/tests/results.jsonl"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'tests/results.jsonl does not exist'; then ok "missing results.jsonl fails"
else bad "missing results.jsonl should fail" "rc=$RC $OUT"; fi

# 5. partial rule without and with ACCEPTED-RISK
d="$(mk partial)"; sed -i.bak 's/^app-rule 9: .*/app-rule 9: partial 2 of 47 entities indexed/' "$d/docs/progress/STAGE6-CLOSE.md"; rm -f "$d/docs/progress/STAGE6-CLOSE.md.bak"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q "rule(s) 9 marked 'partial'" && printf '%s' "$FULL" | grep -q 'ACCEPTED-RISK'; then
  ok "partial rule without ACCEPTED-RISK fails and shows the line to add"
else bad "partial rule should fail" "rc=$RC $OUT"; fi
printf '# Decisions\n2026-11-09 ACCEPTED-RISK: app rule 9 only 2 of 47 entities indexed, list pages are small in the pilot\n' > "$d/docs/progress/DECISIONS.md"; verdict "$d"
[ "$RC" -eq 0 ] && ok "partial rule with a dated ACCEPTED-RISK line passes" || bad "accepted partial should pass" "rc=$RC $OUT"
printf '# Decisions\nACCEPTED-RISK: app rule 9 no date here\n' > "$d/docs/progress/DECISIONS.md"; verdict "$d"
[ "$RC" -eq 1 ] && ok "ACCEPTED-RISK without a date does not count" || bad "undated risk should not count" "rc=$RC $OUT"
printf '# Decisions\n2026-11-09 ACCEPTED-RISK: app rule 8 is another rule\n' > "$d/docs/progress/DECISIONS.md"; verdict "$d"
[ "$RC" -eq 1 ] && ok "ACCEPTED-RISK for another rule does not count" || bad "wrong-rule risk should not count" "rc=$RC $OUT"

# 6. rules 1, 8, 9 are gate rows: a missing row is pending, a bare status word fails
d="$(mk norow)"; grep -v '^app-rule 8:' "$d/docs/progress/STAGE6-CLOSE.md" > "$d/x" && mv "$d/x" "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
if [ "$RC" -eq 3 ] && printf '%s' "$FULL" | grep -q 'app-rule 8'; then ok "missing app-rule 8 row holds the gate (pending)"
else bad "missing rule row should pend" "rc=$RC $OUT"; fi
d="$(mk todo)"; sed -i.bak 's/^app-rule 1: .*/app-rule 1: TODO/' "$d/docs/progress/STAGE6-CLOSE.md"; rm -f "$d/docs/progress/STAGE6-CLOSE.md.bak"; verdict "$d"
[ "$RC" -eq 1 ] && ok "app-rule 1 without PASS evidence fails" || bad "TODO row should fail" "rc=$RC $OUT"
d="$(mk na)"; sed -i.bak 's/^app-rule 9: .*/app-rule 9: N\/A no list pages with XPath filters in this app/' "$d/docs/progress/STAGE6-CLOSE.md"; rm -f "$d/docs/progress/STAGE6-CLOSE.md.bak"; verdict "$d"
[ "$RC" -eq 0 ] && ok "N/A with a reason passes" || bad "N/A with reason should pass" "rc=$RC $OUT"

# 7. the gate RESULTS are read: the newest check run and the newest build run must both be PASS
tsv() { printf '%s\t%s\t%s\t%s\t%s\n' "$@"; }
d="$(mk checkfail)"; tsv '2026-11-09 10:30:00' fix check FAIL 2 >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'newest check run is FAIL'; then ok "newest check FAIL fails Stage 6"
else bad "a FAIL newest check should fail" "rc=$RC $OUT"; fi
d="$(mk buildfail)"; tsv '2026-11-09 10:30:00' final build FAIL 90 >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'newest build run is FAIL'; then ok "newest build FAIL fails Stage 6"
else bad "a FAIL newest build should fail" "rc=$RC $OUT"; fi
d="$(mk allfail)"
{ tsv time row gate result seconds; tsv '2026-11-09 09:00:00' R1 check FAIL 2; tsv '2026-11-09 10:00:00' final build FAIL 90; } > "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'newest check run is FAIL' && printf '%s' "$FULL" | grep -q 'newest build run is FAIL'; then
  ok "a log with every row FAIL fails and names both gates"
else bad "an all-FAIL log should fail" "rc=$RC $OUT"; fi
d="$(mk checkfault)"; tsv '2026-11-09 10:30:00' fix check FAULT 2 >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
[ "$RC" -eq 1 ] && ok "a newest check that could not run (FAULT) is not a PASS" || bad "FAULT newest check should fail" "rc=$RC $OUT"
d="$(mk regreen)"
{ tsv '2026-11-09 10:10:00' fix check FAIL 2; tsv '2026-11-09 10:20:00' fix check PASS 2; tsv '2026-11-09 10:25:00' final build PASS 90; } >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
[ "$RC" -eq 0 ] && ok "an older FAIL with a newer PASS of the same gate passes" || bad "the newest run should decide" "rc=$RC $OUT"

# 8. no gate log, or one gate never run: held (pending), never passed
d="$(mk nolog)"; rm "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
if [ "$RC" -eq 3 ] && printf '%s' "$FULL" | grep -q 'GATE-LOG.tsv has no check or build run'; then ok "missing GATE-LOG.tsv holds the gate (pending)"
else bad "a missing GATE-LOG.tsv should pend" "rc=$RC $OUT"; fi
d="$(mk nobuild)"
{ tsv time row gate result seconds; tsv '2026-11-09 09:00:00' R1 check PASS 2; } > "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
if [ "$RC" -eq 3 ] && printf '%s' "$FULL" | grep -q 'GATE-LOG.tsv has no build run'; then ok "a log with no build run holds the gate (pending)"
else bad "a log without a build run should pend" "rc=$RC $OUT"; fi

# 9. the test surface on the Mendix CLI route is results.jsonl + STAGE6-CLOSE.md, never test-report.html
#    (case 1 already passes with no test-report.html)
d="$(mk onebyte)"; rm "$d/tests/results.jsonl" "$d/docs/progress/STAGE6-CLOSE.md"; echo x > "$d/test-report.html"; verdict "$d"
if [ "$RC" -eq 3 ] && printf '%s' "$FULL" | grep -q 'no test surface yet' && printf '%s' "$FULL" | grep -q 'tests/results.jsonl'; then
  ok "a one-byte test-report.html is not a test surface on the Mendix CLI route"
else bad "test-report.html alone should not open the gate" "rc=$RC $OUT"; fi
#    off the route (no bin/mendix-gate.sh) the old surface still passes, GATE-LOG or not
d="$(mk offroute)"; rm "$d/bin/mendix-gate.sh" "$d/tests/results.jsonl" "$d/docs/progress/STAGE6-CLOSE.md" "$d/docs/progress/GATE-LOG.tsv"; echo x > "$d/test-report.html"; verdict "$d"
[ "$RC" -eq 0 ] && ok "a project not on the Mendix CLI route keeps the test-report.html surface" || bad "off-route behaviour changed" "rc=$RC $OUT"

# 10. an obligation FAULT (a mark that cannot be read as evidence) stops a Stage 6 PASS; a waiver clears it
fault() {  # an opened module whose review states no denominator: `look` reports FAULT (dated before the PROOF-OF-LOOK rule)
  mkdir -p "$1/architecture/modules/Orders" "$1/design/ui-reviews"
  echo '<p>Orders review: looks fine</p>' > "$1/design/ui-reviews/ui-review-2026-08-01.html"
}
d="$(mk obfault)"; fault "$d"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'obligation(s) report FAULT: look' && printf '%s' "$FULL" | grep -q -- '--waive'; then
  ok "obligation look FAULT fails Stage 6 and names the waiver"
else bad "an obligation FAULT should fail Stage 6" "rc=$RC $OUT"; fi
printf 'Waived obligation look/Orders: integration module, no pages\n' >> "$d/PROJECT.md"; verdict "$d"
[ "$RC" -eq 0 ] && ok "a 'Waived obligation look/Orders' line clears it" || bad "the waiver should clear the FAULT" "rc=$RC $OUT"
d="$(mk obfaultoff)"; fault "$d"; rm "$d/bin/mendix-gate.sh"; echo x > "$d/test-report.html"; verdict "$d"
[ "$RC" -eq 0 ] && ok "off the Mendix CLI route an obligation FAULT stays informational" || bad "off-route FAULT should not block" "rc=$RC $OUT"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
