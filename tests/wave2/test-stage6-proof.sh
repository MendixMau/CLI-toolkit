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
# Cases 1-15 use GATE-LOG lines hand-written in the shape project-bin/mendix-gate.sh note() appends (time, row,
# gate, result, seconds): they need shapes no captured log has (FAIL/FAULT rows, no build run). Case 16 runs the
# CAPTURED field-run files (fixtures/field-build1/, field run build1, 2026-11-26) and the breaks made on them.
# Case 15: F-14, a shortened plan() passed as complete.
set -uo pipefail
SUT="${1:-}"
[ -z "$SUT" ] && SUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/gate-check.sh"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
TK="$(cd "$(dirname "$SUT")/.." && pwd)"
. "$TK/bin/lib/portable.sh"
resolve_py >/dev/null || { echo "SKIP: no Python 3 (the gate needs it)"; echo "SCORE: 0/0 nothing to test"; exit 0; }
command -v node >/dev/null 2>&1 || { echo "SKIP: node not installed (results lines come from the real tests/lib.js)"; echo "SCORE: 0/0 nothing to test"; exit 0; }
# 2026-11-25: results.jsonl lines are no longer typed by hand. REC runs the REAL project-bin/journeys-lib.js
# (plan()/step()/record()) in one process = one run, at a clock the case picks (local time):
#   REC <dir> <local time> plan:<id>:<n> | pass:<id> | fail:<id> ...
# Cases 11-14: run completeness (single step rerun, partial run, old-format file without plan lines).
LIB="$TK/project-bin/journeys-lib.js"
HARNESS="$TK/tests/wave2/fixtures/journeys-lib-harness.js"
REC() { node "$HARNESS" record "$LIB" "$@" >/dev/null 2>&1 || echo "  harness failed: $*" >&2; }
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
  REC "$d" 2026-11-09T11:00:00 plan:T-01:1 pass:T-01 plan:T-02:1 pass:T-02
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
REC "$d" 2026-11-09T11:30:00 plan:T-02:1 fail:T-02; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-02: last run is FAIL, not PASS'; then ok "non-PASS last result fails"
else bad "non-PASS result should fail" "rc=$RC $OUT"; fi

# 3b. an older FAIL followed by a newer all-PASS run is fine (only the newest run counts)
d="$(mk recovered)"
REC "$d" 2026-11-09T10:30:00 plan:T-02:1 fail:T-02; verdict "$d"
[ "$RC" -eq 0 ] && ok "older FAIL with a newer PASS run passes" || bad "newest run should decide" "rc=$RC $OUT"

# 3c. one failing step inside the newest run fails the test
d="$(mk stepfail)"
: > "$d/tests/results.jsonl"; REC "$d" 2026-11-09T11:00:00 plan:T-01:2 pass:T-01 fail:T-01 plan:T-02:1 pass:T-02; verdict "$d"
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
# 7b. a deliberate break labelled control-<what>: the same rule as Stage 5 (bin/lib/gate_log.py, re-review 2026-11-27)
d="$(mk controlnewest)"; tsv '2026-11-09 10:30:00' control-left-broken check FAIL 2 >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'newest check run is FAIL (2026-11-09 10:30:00, row control-left-broken)'; then
  ok "a control FAIL that is the newest check fails Stage 6"
else bad "a newest control FAIL should fail" "rc=$RC $OUT"; fi
d="$(mk controlrestored)"
{ tsv '2026-11-09 10:30:00' control-break check FAIL 2; tsv '2026-11-09 10:40:00' restore check PASS 2; } >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
[ "$RC" -eq 0 ] && ok "a control FAIL followed by a newer real check PASS passes" || bad "a restored control FAIL should pass" "rc=$RC $OUT"
d="$(mk controlpass)"
{ tsv '2026-11-09 10:30:00' control-break check FAIL 2; tsv '2026-11-09 10:40:00' control-restore check PASS 2; } >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'A control-<what> PASS never restores a gate: re-check under a non-control label after restoring'; then
  ok "a control-labelled PASS after the break does not restore Stage 6, and the FAIL says so (review 2026-11-27)"
else bad "control PASS message" "rc=$RC $OUT"; fi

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

# 11. false green A: one step rerun alone after a fix is the newest run, all PASS, but not the whole test
fullT01() { : > "$1/tests/results.jsonl"; REC "$1" 2026-11-09T11:00:00 plan:T-01:3 pass:T-01 pass:T-01 pass:T-01 plan:T-02:1 pass:T-02; }
d="$(mk full3)"; fullT01 "$d"; verdict "$d"
[ "$RC" -eq 0 ] && ok "a complete 3-step run passes" || bad "a complete run should pass" "rc=$RC $OUT"
d="$(mk rerun1)"; fullT01 "$d"; REC "$d" 2026-11-09T11:30:00 plan:T-01:3 pass:T-01; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-01: last run is incomplete: 1 step(s) recorded, 3 planned'; then
  ok "a single step rerun (plan 3, 1 step) fails as incomplete"
else bad "a single step rerun should fail" "rc=$RC $OUT"; fi
d="$(mk rerun0)"; fullT01 "$d"; REC "$d" 2026-11-09T11:30:00 pass:T-01; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-01: last run has no plan line'; then
  ok "a single step rerun with no plan() fails by name"
else bad "an unplanned rerun should fail" "rc=$RC $OUT"; fi
d="$(mk overrun)"; : > "$d/tests/results.jsonl"; REC "$d" 2026-11-09T11:00:00 plan:T-01:1 pass:T-01 pass:T-01 plan:T-02:1 pass:T-02; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-01: last run is incomplete: 2 step(s) recorded, 1 planned'; then
  ok "more steps than planned fails (the count is a declaration, not a floor)"
else bad "an overrun should fail" "rc=$RC $OUT"; fi

# 12. false green B: the script died outside step() after two of three steps; the partial run is all PASS
d="$(mk partialrun)"; fullT01 "$d"; REC "$d" 2026-11-09T11:30:00 plan:T-01:3 pass:T-01 pass:T-01; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-01: last run is incomplete: 2 step(s) recorded, 3 planned'; then
  ok "a partial run (2 of 3 steps, all PASS) fails"
else bad "a partial run should fail" "rc=$RC $OUT"; fi
d="$(mk planonly)"; fullT01 "$d"; REC "$d" 2026-11-09T11:30:00 plan:T-01:3; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-01: last run recorded a plan but no step'; then
  ok "a run that died before its first step fails"
else bad "a plan-only run should fail" "rc=$RC $OUT"; fi

# 13. old-format results.jsonl (a tests/lib.js from before plan(): step lines only). REC with no plan op writes
#     exactly the old lib's step line {t, run, id, status, scenario, step}; the second file is the old fixture's
#     hand-typed shape {t, run, id, status}. Verdict now: FAIL by name (was PASS), no crash.
d="$(mk oldformat)"; : > "$d/tests/results.jsonl"; REC "$d" 2026-11-09T11:00:00 pass:T-01 pass:T-02; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-01: last run has no plan line' && printf '%s' "$FULL" | grep -q 'T-02: last run has no plan line' \
   && printf '%s' "$FULL" | grep -q 'copy the toolkit.s project-bin/journeys-lib.js to tests/lib.js'; then
  ok "an old-format all-PASS file fails and says how to fix it"
else bad "old-format all-PASS should fail by name" "rc=$RC $OUT"; fi
d="$(mk oldtyped)"
printf '{"t":"2026-11-09T11:00:00+00:00","run":"r1","id":"T-01","status":"PASS"}\n{"t":"2026-11-09T11:00:00+00:00","run":"r1","id":"T-02","status":"PASS"}\nnot json\n' > "$d/tests/results.jsonl"
verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'last run has no plan line' && ! printf '%s' "$FULL" | grep -q 'Traceback'; then
  ok "the old hand-typed shape is read without a crash and fails by name"
else bad "old typed shape should fail without a crash" "rc=$RC $OUT"; fi

# 14. an old-format newest run with a FAIL keeps its old verdict and message
d="$(mk oldfail)"; : > "$d/tests/results.jsonl"; REC "$d" 2026-11-09T11:00:00 pass:T-01 fail:T-02 ; REC "$d" 2026-11-09T11:00:01 pass:T-01; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-02: last run is FAIL, not PASS'; then
  ok "an old-format FAIL still reads 'last run is FAIL'"
else bad "old-format FAIL message changed" "rc=$RC $OUT"; fi

# 15. F-14 false green: a shortened plan() is a declaration, not a complete test. The newest run may not plan
#     fewer steps than the largest complete all-PASS run of that id, unless STAGE6-CLOSE.md states the count.
d="$(mk shrunk)"; fullT01 "$d"; REC "$d" 2026-11-09T11:30:00 plan:T-01:1 pass:T-01; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-01: last run plans 1 step(s), fewer than the 3 of a complete all-PASS run of T-01' \
   && printf '%s' "$FULL" | grep -q "'T-01: 1 steps <why>'"; then
  ok "plan('T-01', 1) after a complete 3-step run fails and names the stated-count escape"
else bad "a shortened plan should fail" "rc=$RC $OUT"; fi
printf 'T-01: 1 steps the other two steps moved to T-02 on purpose\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
[ "$RC" -eq 0 ] && ok "a stated 'T-01: 1 steps' line in STAGE6-CLOSE.md lets the shorter test pass" || bad "a stated count should pass" "rc=$RC $OUT"
d="$(mk stateddiff)"; fullT01 "$d"; printf 'T-01: 2 steps the approve step moved to T-02\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q "T-01: last run plans 3 step(s), but STAGE6-CLOSE.md states 'T-01: 2 steps'"; then
  ok "a stated count the newest run does not match fails"
else bad "a stated count mismatch should fail" "rc=$RC $OUT"; fi
#     C4 (review 2026-11-27): a stated count with no reason does not lower the floor
d="$(mk statedbare)"; fullT01 "$d"; REC "$d" 2026-11-09T11:30:00 plan:T-01:1 pass:T-01
printf 'T-01: 1 steps\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q "T-01: STAGE6-CLOSE.md states 'T-01: 1 steps' with no reason"; then
  ok "a bare 'T-01: 1 steps' (no reason) fails by name"
else bad "a bare stated count should fail" "rc=$RC $OUT"; fi
sed -i.bak 's/^T-01: 1 steps$/- T-01: 1 steps — ok/' "$d/docs/progress/STAGE6-CLOSE.md"; rm -f "$d/docs/progress/STAGE6-CLOSE.md.bak"; verdict "$d"
[ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q "with no reason" && ok "a 2-letter reason is not a reason" || bad "a too-short reason should fail" "rc=$RC $OUT"
#     a FAILED (or incomplete) bigger run sets no floor: only a run that proved N steps says the test has N
d="$(mk nofloor)"; REC "$d" 2026-11-09T10:30:00 plan:T-01:3 pass:T-01 fail:T-01 pass:T-01; REC "$d" 2026-11-09T10:40:00 plan:T-01:5 pass:T-01; verdict "$d"
[ "$RC" -eq 0 ] && ok "failed and incomplete bigger runs set no floor" || bad "only complete all-PASS runs set the floor" "rc=$RC $OUT"

# 16. CAPTURED input (field run build1, Mendix CLI 11.16.1, Linux x64, 2026-11-26): the real GATE-LOG.tsv,
#     tests/results.jsonl (written by the real tests/lib.js) and STAGE6-CLOSE.md, in fixtures/field-build1/. The
#     deliberate breaks of that run are prefixes of the captured files, cut where the field run cut them:
#       break 1  gate run after the tests   GATE-LOG lines 1-21 (09:07:39 check), results lines 1-176
#       break 2a one-step rerun, no plan    results lines 1-225
#       break 2b one-step rerun, plan 1     results lines 1-227   (the field gate said PASS: F-14)
#     mendix-gate.sh wrote local time on a UTC machine, so these cases run with TZ=UTC.
CAP="$TK/tests/wave2/fixtures/field-build1"
mkcap() {  # mkcap <name> <gate-log lines> <results lines>
  local d; d="$(mk "$1")"
  head -n "$2" "$CAP/GATE-LOG.tsv" > "$d/docs/progress/GATE-LOG.tsv"
  head -n "$3" "$CAP/results.jsonl" > "$d/tests/results.jsonl"
  cp "$CAP/STAGE6-CLOSE.md" "$d/docs/progress/STAGE6-CLOSE.md"
  echo "$d"
}
capverdict() { local out; out="$(TZ=UTC bash "$SUT" "$1" 6 2>&1)"; RC=$?; FULL="$out"; OUT="$(printf '%s\n' "$out" | grep -m1 '^Stage 6 (')"; }
NG="$(wc -l < "$CAP/GATE-LOG.tsv" | tr -d ' ')"; NR="$(wc -l < "$CAP/results.jsonl" | tr -d ' ')"
d="$(mkcap capfinal "$NG" "$NR")"; capverdict "$d"
[ "$RC" -eq 0 ] && ok "captured final state ($NR result lines, $NG gate-log lines) passes Stage 6" || bad "captured final state should pass" "rc=$RC $OUT"
d="$(mkcap capbreak1 21 176)"; capverdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-01: last PASS is older than the last model change or gate run in GATE-LOG.tsv (2026-11-26 09:07:39)'; then
  ok "captured break 1 (gate run after the tests) fails as the field gate did"
else bad "captured break 1 should fail" "rc=$RC $OUT"; fi
d="$(mkcap capbreak2a "$NG" 225)"; capverdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-02: last run has no plan line'; then
  ok "captured break 2a (one step, no plan) fails as the field gate did"
else bad "captured break 2a should fail" "rc=$RC $OUT"; fi
d="$(mkcap capbreak2b "$NG" 227)"; capverdict "$d"
if [ "$RC" -eq 1 ] && printf '%s' "$FULL" | grep -q 'T-02: last run plans 1 step(s), fewer than the 4 of a complete all-PASS run of T-02'; then
  ok "captured break 2b (plan('T-02', 1), one PASS step) now fails (was PASS in the field: F-14)"
else bad "captured break 2b should fail" "rc=$RC $OUT"; fi

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
