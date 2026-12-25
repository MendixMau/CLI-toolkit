#!/usr/bin/env bash
# Usage: bash test-stage6-proof.sh [path-to-gate-check.sh]
#
# Fixture for the Stage 6 proof rules of gate-check.sh (kit round 2). Pilot project round 2: the
# Stage 6 close counted results from a fix run, not from a run of the final build, and three app
# rules (1, 8, 9) were marked "partial" while the gate passed. The gate now reads tests/results.jsonl
# and docs/progress/GATE-LOG.tsv and must FAIL on: a stale result, a non-PASS result, a missing
# result, a "partial" rule without a dated ACCEPTED-RISK line. A clean project must still PASS.
set -uo pipefail
SUT="${1:-}"
[ -z "$SUT" ] && SUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/gate-check.sh"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/lib/portable.sh"
PY="$(resolve_py)" || { echo "SKIP: no Python 3 found"; exit 0; }
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && echo "         got: $2"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/stage6-proof.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

g() { local d="$1"; shift; git -C "$d" -c user.name=t -c user.email=t@t -c commit.gpgsign=false -c core.autocrlf=false "$@"; }
# mk_base: a Mendix CLI project at Stage 6 with a clean, fresh proof. mk <name> copies it (one cp instead of a git init,
# a commit and a Python start per case: process starts are what costs time on Git Bash). Variants edit their copy.
# GATE-LOG last row 2026-11-09 10:00:00 local; results at 2026-11-09 11:00:00 local, so fresh.
mk_base() {
  local d="$WORK/_base"
  mkdir -p "$d/bin" "$d/docs/progress" "$d/tests" "$d/ui-reviews"
  : > "$d/bin/mendix-gate.sh"
  echo x > "$d/test-report.html"; echo x > "$d/ui-reviews/ui-review-2026-11-09.html"
  printf '# Project\n\nRubric vs spec: 6 of 6 aspects compared, 0 conflicts\n' > "$d/PROJECT.md"
  mkdir -p "$d/analysis"
  printf '# SME questions\n\n| ID | Question | Status |\n|---|---|---|\n' > "$d/analysis/sme-questions.md"
  printf 'time\trow\tgate\tresult\tseconds\n2026-11-09 09:00:00\tR1\tcheck\tPASS\t2\n2026-11-09 10:00:00\tfinal\tbuild\tPASS\t90\n' > "$d/docs/progress/GATE-LOG.tsv"
  local ts; ts="$("$PY" -c 'from datetime import datetime;print(datetime(2026,11,9,11,0,0).astimezone().isoformat())')"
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
final-unhappy: 41 of 44 cases, 3 defects, package app.zip
EOF
  printf '| Id | Module | Kind | Run |\n|---|---|---|---|\n| T-01 | Orders | journey |  |\n| T-02 | Orders | lock | `bash tests/lock.sh` |\n' > "$d/docs/progress/TEST-PLAN.md"
  mkdir -p "$d/app"; echo model > "$d/app/App.mpr"
  g "$d" init -q; g "$d" add -A; g "$d" commit -qm release
  printf 'pre-judge: works 9 of 9, ui 20 of 20, testing 3 of 3, 0 P1, commit %s\n' "$(g "$d" rev-parse --short HEAD)" >> "$d/docs/progress/STAGE6-CLOSE.md"
}
mk() { cp -Rp "$WORK/_base" "$WORK/$1"; echo "$WORK/$1"; }
# verdict <dir>: the final "Stage 6 ..." line of the gate, plus its exit code in $RC.
verdict() {
  local out; out="$(bash "$SUT" "$1" 6 2>&1)"; RC=$?
  OUT="$(printf '%s\n' "$out" | grep -E '^Stage 6 (PASSED|FAILED|NOT STARTED|PENDING)|^Why, specifically|^- ' | tr '\n' ' ')"
  FULL="$out"   # read it with <<<"$FULL": `printf | grep -q` under pipefail fails now and then when grep quits first (SIGPIPE)
}

# --- helpers the cases share ---
ts2="$("$PY" -c 'from datetime import datetime;print(datetime(2026,11,9,11,30,0).astimezone().isoformat())')"
drop_fu() { grep -v '^final-unhappy:' "$1/docs/progress/STAGE6-CLOSE.md" > "$1/x"; mv "$1/x" "$1/docs/progress/STAGE6-CLOSE.md"; }
automode() {
  printf '# Project
Interview mode: auto
Rubric vs spec: 6 of 6 aspects compared, 0 conflicts

## Decisions

| Stage | Decision | Status | Notes |
|---|---|---|---|
| 3 | Module boundaries: Orders | ASSUMED | consentBy: auto-mode, consentAt: 2026-11-05T10:00Z |
' > "$1/PROJECT.md"
}
dropuh() { grep -v '^unhappy-path-testing:' "$1/docs/progress/STAGE6-CLOSE.md" > "$1/x"; mv "$1/x" "$1/docs/progress/STAGE6-CLOSE.md"; }
MC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/module-close"
expect() {  # expect <label> <rc> <text>
  if [ "$RC" -eq "$2" ] && grep -qF -- "$3" <<<"$FULL"; then ok "$1"; else bad "$1" "rc=$RC $OUT"; fi
}
setpj() { sed -i.bak "s/^pre-judge: .*/$2/" "$1/docs/progress/STAGE6-CLOSE.md"; rm -f "$1/docs/progress/STAGE6-CLOSE.md.bak"; }
# captured: 10 journeys + a testflow + a restart proof; the restart proof could not run in close-short (11 of 12)
suite() {
  cp "$MC/TEST-PLAN.md" "$1/docs/progress/TEST-PLAN.md"; cp "$MC/$2.results.jsonl" "$1/tests/results.jsonl"
  sed -i.bak 's/T-01, T-02/T-01, T-03/' "$1/docs/progress/STAGE6-CLOSE.md"; rm -f "$1/docs/progress/STAGE6-CLOSE.md.bak"
}
# Integrity runs: record() of project-bin/integrity-lib.js writes these lines, to its own file, with no test id.
integ() { INTEGRITY_ROOT="$1" node -e 'const I=require(process.argv[1]);I.invariant("INV-5",process.argv[2]==="pass","fixture")' "$(cd "$(dirname "$SUT")/.." && pwd)/project-bin/integrity-lib.js" "$2" >/dev/null; }

case_clean() {
# 1. clean pass
d="$(mk clean)"; verdict "$d"
[ "$RC" -eq 0 ] && ok "clean fresh proof passes (exit 0)" || bad "clean fresh proof should pass" "rc=$RC $OUT"
}

case_stale() {
# 2. stale result: model changed after the tests ran
d="$(mk stale)"; printf '2026-11-09 12:30:00\tfix\tbuild\tPASS\t90\n' >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
if [ "$RC" -eq 1 ] && grep -q 'older than the last model change' <<<"$FULL" && grep -q 're-run it against the final build' <<<"$FULL"; then
  ok "result older than the last GATE-LOG row fails and says what to do"
else bad "stale result should fail with a re-run instruction" "rc=$RC $OUT"; fi
}

case_release() {
# 2b. round 4: the release build's own rows change no model and must not stale the tests before them.
# Row label, gate and result columns are captured from field GATE-LOGs (ham-build-sampleappa
# docs/progress/GATE-LOG.tsv: `release build PASS 118`, `release package-start PASS 21`;
# ham-build-sampleappe: `CardOps:release build PASS 31`); only the times are moved onto
# this fixture's timeline (after the 11:00 results).
d="$(mk release)"
printf '2026-11-09 12:00:00\trelease\tbuild\tPASS\t118\n2026-11-09 12:01:00\trelease\tpackage-start\tPASS\t21\n2026-11-09 12:02:00\tCardOps:release\tbuild\tPASS\t31\n' >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
[ "$RC" -eq 0 ] && ok "release build/package-start rows (SampleAppA, SampleAppE shapes) do not stale the tests" || bad "release rows should not stale the proof" "rc=$RC $OUT"
# `build release` also notes its strip (project-bin/mendix-gate.sh: `note release-strip PASS 0`); no field
# GATE-LOG has one yet, so this row is that note() format, not a capture.
printf '2026-11-09 12:03:00\trelease\trelease-strip\tPASS\t0\n2026-11-09 12:04:00\tCardOps:release\trelease-strip\tFAIL\t0\n' >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
[ "$RC" -eq 0 ] && ok "release-strip rows do not stale the tests" || bad "release-strip rows should not stale the proof" "rc=$RC $OUT"
printf '2026-11-09 12:30:00\tcore-04\tcheck\tPASS\t7\n' >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
if [ "$RC" -eq 1 ] && grep -q 'older than the last model change' <<<"$FULL"; then ok "a check row after the release build still stales them"
else bad "a model row after release should stale" "rc=$RC $OUT"; fi
}

case_testflow() {
# 2c. the testflow gate (mendix-gate.sh test) starts the app and writes no model: its rows do not stale the tests.
# Row/gate/result columns captured from the 0.9.0-beta field run's GATE-LOG (EssentialsBank copy, 2026-12-21:
# `Catalog.TEST_F09_Pass test PASS 64`, `Catalog test FAIL 61`, `Partners test PENDING 4`); only the times are moved.
d="$(mk testflow)"
printf '2026-11-09 12:00:00\tCatalog.TEST_F09_Pass\ttest\tPASS\t64\n2026-11-09 12:01:00\tCatalog\ttest\tFAIL\t61\n2026-11-09 12:02:00\tPartners\ttest\tPENDING\t4\n' >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
[ "$RC" -eq 0 ] && ok "testflow gate rows (0.9 field shapes) do not stale the tests" || bad "test rows should not stale the proof" "rc=$RC $OUT"
}

case_refused() {
# 2d. a REFUSED write (mendix-gate.sh note "<gate>" REFUSED 0: another writer held <App>.mpr.lock, or check errors before a
# layout) wrote nothing: it does not stale the tests. Shape from note() (layout/upgrade REFUSED rows), not a field capture.
d="$(mk refused)"
printf '2026-11-09 12:00:00\t11.18\tupgrade\tREFUSED\t0\n2026-11-09 12:01:00\tm9\tlayout\tREFUSED\t0\n' >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
[ "$RC" -eq 0 ] && ok "REFUSED rows (nothing written) do not stale the tests" || bad "REFUSED rows should not stale the proof" "rc=$RC $OUT"
printf '2026-11-09 12:30:00\t11.18\tupgrade\tPASS\t34\n' >> "$d/docs/progress/GATE-LOG.tsv"; verdict "$d"
[ "$RC" -eq 1 ] && ok "control: the PASS upgrade after them still stales the tests" || bad "upgrade PASS should stale" "rc=$RC $OUT"
}

case_nonpass() {
# 3. non-PASS result (newest run of T-02 failed)
d="$(mk nonpass)"
printf '{"t":"%s","run":"r2","id":"T-02","status":"FAIL"}\n' "$ts2" >> "$d/tests/results.jsonl"; verdict "$d"
if [ "$RC" -eq 1 ] && grep -q 'T-02: last run is FAIL, not PASS' <<<"$FULL"; then ok "non-PASS last result fails"
else bad "non-PASS result should fail" "rc=$RC $OUT"; fi
# 3a. SKIPPED (the cascade of another journey's red, tests/lib.js record()) is no pass either
d="$(mk skipped)"
printf '{"t":"%s","run":"r2","id":"T-02","status":"SKIPPED","cascade":"T-01/save"}\n' "$ts2" >> "$d/tests/results.jsonl"; verdict "$d"
if [ "$RC" -eq 1 ] && grep -q 'T-02: last run is SKIPPED, not PASS' <<<"$FULL"; then ok "a SKIPPED last result fails"
else bad "SKIPPED should fail" "rc=$RC $OUT"; fi
}

case_recovered() {
# 3b. an older FAIL followed by a newer all-PASS run is fine (only the newest run counts)
d="$(mk recovered)"
tsold="$("$PY" -c 'from datetime import datetime;print(datetime(2026,11,9,10,30,0).astimezone().isoformat())')"
printf '{"t":"%s","run":"r0","id":"T-02","status":"FAIL"}\n' "$tsold" >> "$d/tests/results.jsonl"; verdict "$d"
[ "$RC" -eq 0 ] && ok "older FAIL with a newer PASS run passes" || bad "newest run should decide" "rc=$RC $OUT"
}

case_stepfail() {
# 3c. one failing step inside the newest run fails the test
d="$(mk stepfail)"
printf '{"t":"%s","run":"r1","id":"T-01","status":"FAIL"}\n' "$ts2" >> "$d/tests/results.jsonl"; verdict "$d"
[ "$RC" -eq 1 ] && ok "a failing step in the newest run fails the test" || bad "step FAIL should fail" "rc=$RC $OUT"
}

case_unrecorded() {
# 4. named test with no record, and no results file at all
d="$(mk unrecorded)"; printf 'journey-proof: 3 journeys PASS (T-01, T-02, T-03)\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
if [ "$RC" -eq 1 ] && grep -q 'T-03 has no record' <<<"$FULL"; then ok "named test without a result fails"
else bad "unrecorded test should fail" "rc=$RC $OUT"; fi
}

case_noresults() {
d="$(mk noresults)"; rm "$d/tests/results.jsonl"; verdict "$d"
if [ "$RC" -eq 1 ] && grep -q 'tests/results.jsonl does not exist' <<<"$FULL"; then ok "missing results.jsonl fails"
else bad "missing results.jsonl should fail" "rc=$RC $OUT"; fi
}

case_partial() {
# 5. partial rule without and with ACCEPTED-RISK
d="$(mk partial)"; sed -i.bak 's/^app-rule 9: .*/app-rule 9: partial 2 of 47 entities indexed/' "$d/docs/progress/STAGE6-CLOSE.md"; rm -f "$d/docs/progress/STAGE6-CLOSE.md.bak"; verdict "$d"
if [ "$RC" -eq 1 ] && grep -q "rule(s) 9 marked 'partial'" <<<"$FULL" && grep -q 'ACCEPTED-RISK' <<<"$FULL"; then
  ok "partial rule without ACCEPTED-RISK fails and shows the line to add"
else bad "partial rule should fail" "rc=$RC $OUT"; fi
printf '# Decisions\n2026-11-09 ACCEPTED-RISK: app rule 9 only 2 of 47 entities indexed, list pages are small in the pilot\n' > "$d/docs/progress/DECISIONS.md"; verdict "$d"
[ "$RC" -eq 0 ] && ok "partial rule with a dated ACCEPTED-RISK line passes" || bad "accepted partial should pass" "rc=$RC $OUT"
printf '# Decisions\nACCEPTED-RISK: app rule 9 no date here\n' > "$d/docs/progress/DECISIONS.md"; verdict "$d"
[ "$RC" -eq 1 ] && ok "ACCEPTED-RISK without a date does not count" || bad "undated risk should not count" "rc=$RC $OUT"
printf '# Decisions\n2026-11-09 ACCEPTED-RISK: app rule 8 is another rule\n' > "$d/docs/progress/DECISIONS.md"; verdict "$d"
[ "$RC" -eq 1 ] && ok "ACCEPTED-RISK for another rule does not count" || bad "wrong-rule risk should not count" "rc=$RC $OUT"
}

case_norow() {
# 6. rules 1, 8, 9 are gate rows: a missing row is pending, a bare status word fails
d="$(mk norow)"; grep -v '^app-rule 8:' "$d/docs/progress/STAGE6-CLOSE.md" > "$d/x" && mv "$d/x" "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
if [ "$RC" -eq 3 ] && grep -q 'app-rule 8' <<<"$FULL"; then ok "missing app-rule 8 row holds the gate (pending)"
else bad "missing rule row should pend" "rc=$RC $OUT"; fi
}

case_todo() {
d="$(mk todo)"; sed -i.bak 's/^app-rule 1: .*/app-rule 1: TODO/' "$d/docs/progress/STAGE6-CLOSE.md"; rm -f "$d/docs/progress/STAGE6-CLOSE.md.bak"; verdict "$d"
[ "$RC" -eq 1 ] && ok "app-rule 1 without PASS evidence fails" || bad "TODO row should fail" "rc=$RC $OUT"
}

case_na() {
d="$(mk na)"; sed -i.bak 's/^app-rule 9: .*/app-rule 9: N\/A no list pages with XPath filters in this app/' "$d/docs/progress/STAGE6-CLOSE.md"; rm -f "$d/docs/progress/STAGE6-CLOSE.md.bak"; verdict "$d"
[ "$RC" -eq 0 ] && ok "N/A with a reason passes" || bad "N/A with reason should pass" "rc=$RC $OUT"
}

case_nofinal() {
# 7. final whole-app unhappy pass (unhappy-path-testing.md "The final pass"): absent = PENDING, no denominator = FAIL.
# The other lines of this close file are the shape of the 7 field builds' STAGE6-CLOSE.md (none had the line yet: the
# field run on copies of ham-build-sampleappa, -purchase-requests, -sampleappb and -sampleappe printed
# this PENDING); the line itself is new, so its accepted form is the one the skill prints.
d="$(mk nofinal)"; drop_fu "$d"; verdict "$d"
if [ "$RC" -eq 3 ] && grep -q 'no final-unhappy line' <<<"$FULL" && grep -q '<pass> of <total> cases' <<<"$FULL"; then
  ok "missing final-unhappy line holds the gate (pending) and shows the line to add"
else bad "missing final-unhappy line should pend" "rc=$RC $OUT"; fi
}

case_finalnoden() {
d="$(mk finalnoden)"; drop_fu "$d"; printf 'final-unhappy: 41 cases PASS, 3 defects, package app.zip\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
if [ "$RC" -eq 1 ] && grep -q 'without its denominator' <<<"$FULL"; then ok "final-unhappy line without a denominator fails"
else bad "final-unhappy without denominator should fail" "rc=$RC $OUT"; fi
}

case_finalzero() {
d="$(mk finalzero)"; drop_fu "$d"; printf 'final-unhappy: 0 of 0 cases, 0 defects, package app.zip\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
[ "$RC" -eq 1 ] && ok "final-unhappy 0 of 0 fails" || bad "0 of 0 should fail" "rc=$RC $OUT"
}

case_finalover() {
d="$(mk finalover)"; drop_fu "$d"; printf 'final-unhappy: 45 of 44 cases, 0 defects, package app.zip\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
[ "$RC" -eq 1 ] && ok "final-unhappy pass above total fails" || bad "45 of 44 should fail" "rc=$RC $OUT"
}

case_finalone() {
d="$(mk finalone)"; drop_fu "$d"; printf 'final-unhappy: 1 of 1 case, 1 defect, package release-0412.mpk\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
[ "$RC" -eq 0 ] && ok "singular case/defect form passes" || bad "1 of 1 case should pass" "rc=$RC $OUT"
}

case_finaltemplate() {
d="$(mk finaltemplate)"; drop_fu "$d"; printf 'final-unhappy: 41 of 44 cases, 3 defects, package <name>\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
[ "$RC" -eq 1 ] && ok "final-unhappy line with the template's <name> left in fails" || bad "template <name> should fail" "rc=$RC $OUT"
}

case_finalmulti() {
# Multi-app (apps/<App>/): one line per app; every line must parse, not only the last.
d="$(mk finalmulti)"; drop_fu "$d"
printf 'final-unhappy: 12 of 12 cases, 0 defects, package Hub/app.zip\nfinal-unhappy: 9 cases, 1 defect, package Inbox/app.zip\nfinal-unhappy: 20 of 21 cases, 1 defect, package Cases/app.zip\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
if [ "$RC" -eq 1 ] && grep -q 'Inbox/app.zip' <<<"$FULL"; then ok "one bad line among three fails and is named"
else bad "a bad line that is not the last should fail" "rc=$RC $OUT"; fi
sed -i.bak 's/^final-unhappy: 9 cases, 1 defect/final-unhappy: 8 of 9 cases, 1 defect/' "$d/docs/progress/STAGE6-CLOSE.md"; rm -f "$d/docs/progress/STAGE6-CLOSE.md.bak"; verdict "$d"
[ "$RC" -eq 0 ] && ok "three well-formed per-app lines pass" || bad "three good lines should pass" "rc=$RC $OUT"
}

case_automiss() {
# 8. auto mode (review of PR #64): a missing final-unhappy line must not turn the auto-mode FAIL into a PENDING.
# Field builds (SampleAppA, SampleAppE, ...) are unattended runs whose Stage 6 read FAIL, rc 1, with ✋ decisions waiting.
d="$(mk automiss)"; automode "$d"; drop_fu "$d"; verdict "$d"
if [ "$RC" -eq 1 ] && grep -q 'hand-gate decision' <<<"$FULL" && grep -q 'underlying check: PENDING — no final-unhappy line' <<<"$FULL" \
   && ! grep -q 'Stage 6.*nothing there yet' <<<"$FULL"; then
  ok "auto mode, line missing: Stage 6 stays FAIL (rc 1), names the missing line underneath"
else bad "auto mode with the line missing should stay FAIL rc 1" "rc=$RC $OUT"; fi
}

case_autohas() {
d="$(mk autohas)"; automode "$d"; verdict "$d"
if [ "$RC" -eq 1 ] && grep -q 'underlying check: PASS' <<<"$FULL"; then ok "control: auto mode with the line, FAIL on the decisions only (underlying PASS)"
else bad "auto mode control" "rc=$RC $OUT"; fi
}

case_nounhappy() {
# 9. 2026-12-15: unhappy testing is the one final pass. No per-module "unhappy-path-testing:" line is required, and an
# older project's line is accepted and ignored: an id named only there is not checked (control: the same id on the
# journey-proof line still is).
d="$(mk nounhappy)"; dropuh "$d"; verdict "$d"
[ "$RC" -eq 0 ] && ok "no unhappy-path-testing line: passes (final-unhappy is the unhappy proof)" || bad "missing per-module unhappy line should not hold the gate" "rc=$RC $OUT"
}

case_oldunhappy() {
d="$(mk oldunhappy)"; dropuh "$d"; printf 'unhappy-path-testing: 14/14 cases PASS (T-02, T-07)\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
[ "$RC" -eq 0 ] && ok "older unhappy-path-testing line naming an unrecorded id is ignored" || bad "old unhappy line should be ignored" "rc=$RC $OUT"
printf 'journey-proof: also T-07\n' >> "$d/docs/progress/STAGE6-CLOSE.md"; verdict "$d"
if [ "$RC" -eq 1 ] && grep -q 'T-07 has no record' <<<"$FULL"; then ok "control: the same id on another proof line is still checked"
else bad "id on journey-proof line should still be checked" "rc=$RC $OUT"; fi
}

case_pj() {
# 10. The pre-judge gate (build-judge.md): held without its line, failed on a shortfall, a changed app, a short suite, an
# unproven fresh start; an "all green" with no counts is a WARN. The plan and results of 10e/10f are captured (fixtures/module-close).
d="$(mk pj)"; verdict "$d"; expect "10a control: the gate passes and prints the suites it counted" 0 'journey 1/1, lock 1/1'
sha="$(g "$d" rev-parse --short HEAD)"
setpj "$d" ""; verdict "$d"; expect "10b no pre-judge line: pending" 3 'no pre-judge line'
automode "$d"; verdict "$d"; expect "10b auto mode without the line: stays FAIL" 1 'underlying check: PENDING — no pre-judge line'
}

case_pjnorubric() {
d="$(mk pjnorubric)"; printf '# Project\n' > "$d/PROJECT.md"; verdict "$d"; expect "10c rubric never compared with the spec: pending" 3 "no 'Rubric vs spec"
}

case_pjshort() {
d="$(mk pjshort)"; sha="$(g "$d" rev-parse --short HEAD)"
setpj "$d" "pre-judge: works 9 of 9, ui 16 of 20, testing 3 of 3, 0 P1, commit $sha"; verdict "$d"; expect "10d ui 16 of 20 fails" 1 'ui 16 of 20'
setpj "$d" "pre-judge: works 9 of 9, ui 20 of 20, testing 3 of 3, 1 P1, commit $sha"; verdict "$d"; expect "10d an open P1 fails" 1 '1 P1 open'
setpj "$d" "pre-judge: all green, commit $sha"; verdict "$d"; expect "10d a line without counts fails" 1 "not 'pre-judge: works N of N"
}

case_pjsuiteshort() {
d="$(mk pjsuiteshort)"; suite "$d" close-short; verdict "$d"
expect "10e captured run, restart proof never ran and no proof line names it: fails with the suite counts" 1 'journey 10/10, testflow 1/1, restart 0/1'
}

case_pjsuitefull() {
d="$(mk pjsuitefull)"; suite "$d" close-full; verdict "$d"; expect "10f control: the captured full run passes" 0 'journey 10/10, testflow 1/1, restart 1/1'
# The header of a field plan's second table (cook-off build, 2026-12-23): its tests count too, though it has no Module column.
printf '\n| Id | Test | Command |\n|---|---|---|\n| T-101 | Seven journeys | `node tests/journeys-e2e.js` |\n' >> "$d/docs/progress/TEST-PLAN.md"; verdict "$d"
expect "10f a planned test in a table with no Module column, never run: fails and is counted" 1 'restart 1/1, other 0/1. T-101 has no record'
expect "10f the remedy fits: journeys-run.js does not read that table" 1 'add the row to the Module table, or record that id through tests/lib.js'
grep -q "Run 'node bin/journeys-run.js" <<<"$FULL" && bad "10f journeys-run.js advised for a table it does not read" || ok "10f journeys-run.js is not advised for it"
}

case_pjna() {
# N/A rows: the shape mendixcli-app-rules.md asks for, cell text captured (fixtures/merged-brief/TEST-PLAN.md).
d="$(mk pjna)"; printf '| T-03 | Orders | N/A — online-only web app (R-22 phone = responsive web) |  |\n' >> "$d/docs/progress/TEST-PLAN.md"; verdict "$d"; expect "10j an N/A row with its reason is not owed, and is counted" 0 'journey 1/1, lock 1/1, 1 N/A'
printf '| T-04 | Orders | N/A |  |\n' >> "$d/docs/progress/TEST-PLAN.md"; verdict "$d"; expect "10j N/A without a reason is still owed" 1 'T-04 has no record'
}

case_pjinteg() {
d="$(mk pjinteg)"; printf '| INV-5 | Orders | integrity |  |\n' >> "$d/docs/progress/TEST-PLAN.md"; verdict "$d"; expect "10k a planned invariant never run: fails" 1 'INV-5 has no record'
integ "$d" fail; verdict "$d"; expect "10k its integrity result is read: a FAIL fails" 1 'integrity 0/1. INV-5: last run is FAIL'
integ "$d" pass; verdict "$d"; expect "10k and the re-run that passes counts" 0 'lock 1/1, integrity 1/1'
# The file is append-only: a result of before the last model change (GATE-LOG, 2026-11-09) neither fails nor proves.
IR="$d/docs/integrity/results.jsonl"; old() { sed -E "s/\"t\":\"[^\"]*\"/\"t\":\"2026-11-0$1T08:00:00.000Z\"/; s/\"case\":/\"action\":\"Orders.ACT_Old$1\",\"case\":/"; }
head -1 "$IR" | old 1 > "$IR.x"; tail -1 "$IR" >> "$IR.x"; cp "$IR.x" "$IR"; rm "$IR.x"
grep -c '"pass":false.*' "$IR" | grep -qx 1 && grep -q 'ACT_Old1' "$IR" && ok "10k fixture: one old FAIL of a since-renamed action, one new PASS" || bad "10k fixture" "$(cat "$IR")"
verdict "$d"; expect "10k an old FAIL of a renamed action, all re-run and passing: passes" 0 'lock 1/1, integrity 1/1'
tail -1 "$IR" | old 2 > "$IR.x"; mv "$IR.x" "$IR"; verdict "$d"; expect "10k only a PASS from before the last model change: not run" 1 'integrity 0/1. INV-5 has no record in docs/integrity/results.jsonl since'
}

case_pjchanged() {
d="$(mk pjchanged)"; echo changed > "$d/app/App.mpr"; verdict "$d"; expect "10g the .mpr changed and not committed: fails" 1 'the app changed after the pre-judge commit'
g "$d" commit -qam fix; verdict "$d"; expect "10g app changed after the pre-judge commit: fails" 1 'the app changed after the pre-judge commit'
setpj "$d" "pre-judge: works 9 of 9, ui 20 of 20, testing 3 of 3, 0 P1, commit 1a2b3c4"; verdict "$d"; expect "10g unknown pre-judge commit: fails and says how to deepen the clone" 1 "commit 1a2b3c4 is not in this repository (a shallow clone? 'git fetch --unshallow')"
}

case_pjdocs() {
d="$(mk pjdocs)"; echo note > "$d/docs/progress/note.md"; g "$d" add -A; g "$d" commit -qm docs; verdict "$d"; expect "10g control: a docs commit after it passes" 0 'pre-judge gate passed'
}

case_pjclaim() {
d="$(mk pjclaim)"; printf 'Tests: all green\n' > "$d/status.md"; verdict "$d"; expect "10h 'all green' without counts, all suites N/N: passes with a WARN" 0 "WARN 1 'all green' claim(s) without N/N per test-plan suite: status.md:1: Tests: all green"
# Captured: the status line of a cook-off build at its Stage 6 close (2026-12-23), 3 of 100 planned tests failing.
printf '**Now (2026-12-23, 04:25 UTC):** Stages P, 0, 2, 3 and 4 pass; Stage 1 is waived as the runbook prescribes. Stage 5, the build, is done. Stage 6: every test on the release packages is green (`docs/progress/STAGE6-CLOSE.md`).\n' > "$d/status.md"; verdict "$d"; expect "10h the captured 'every test ... is green' is named" 0 "WARN 1 'all green' claim(s) without N/N"
printf 'Tests: all green: journey 1/1, lock 1/1\nNot all green yet on 11-08\n' > "$d/status.md"; verdict "$d"; expect "10h control: with counts, or negated, passes" 0 'pre-judge gate passed'
printf 'All tests pass: journey 26/29\n' > "$d/status.md"; verdict "$d"; expect "10h 'all pass' over 26/29 is named" 0 'All tests pass: journey 26/29'
while IFS= read -r l; do printf '%s\n' "$l" > "$d/status.md"; verdict "$d"; expect "10h claim: $l" 0 "WARN 1 'all green' claim(s) without N/N"; done <<'EOF'
All tests green, no failures.
Everything passes, no open defects
All green; 3 defects open before release.
12/23: all green
Stage 6 of 6: all tests are **green**
EOF
}

case_pjnoclaim() {
d="$(mk pjnoclaim)"
while IFS= read -r l; do printf '%s\n' "$l" > "$d/status.md"; verdict "$d"; expect "10h no claim, or counted: $l" 0 'pre-judge gate passed'
  case "$FULL" in *"claim(s)"*) bad "10h read as a claim: $l" "$OUT" ;; esac; done <<'EOF'
12/23: all green: journey 1/1, lock 1/1
Stage 5 of 6: all tests green: journey 1/1, lock 1/1
All pages use the green brand accent
All pages in the review pass are listed below
The video waits until all tests pass
Full Platform run: all specs pass except session 193 of 197
EOF
# Goals and headings (re-review of #129, 2026-12-23): whatever the wording check makes of them, they never fail the gate.
while IFS= read -r l; do printf '%s\n' "$l" > "$d/status.md"; verdict "$d"; expect "10h never blocks: $l" 0 'pre-judge gate passed'; done <<'EOF'
Goal: all tests green
Next: rerun the two reds, get all tests green
All green badges use the token
EOF
}

case_pjclaimshort() {
d="$(mk pjclaimshort)"; suite "$d" close-short; printf 'Tests: all green\n' > "$d/status.md"; verdict "$d"
expect "10h a short suite fails, on the count" 1 'restart 0/1'; expect "10h and that FAIL names the claim" 1 "Also 1 'all green' claim(s) without N/N per test-plan suite: status.md:1: Tests: all green"
}

case_judge() {
# 11. An open serious judge finding blocks (stage6_judge_check). The reports are captured (fixtures/judge-tools/CAPTURE.md):
# migration = the release that shipped a read across users which its own judge had filed as a security P2 (J-01).
local JF; JF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/judge-tools"
d="$(mk judge)"; J="$d/docs/judge"; mkdir -p "$J"
cp "$JF/prlean2-judge4.judge.json" "$J/judge.json"; verdict "$d"; expect "11a an open P1 fails the gate and is named" 1 '1 serious judge finding(s) open in docs/judge/judge.json (judged commit dd0b9ac): J-01 P1 ui'
cp "$JF/pvn-complex.judge.json" "$J/judge.json"; verdict "$d"; expect "11b control: P2 outside security and a security P3 do not block" 0 'pre-judge gate passed'
cp "$JF/pvn-migration.judge.json" "$J/judge.json"; verdict "$d"; expect "11c an open security P2 fails the gate, the seven other findings are not counted" 1 '1 serious judge finding(s) open in docs/judge/judge.json (judged commit 045000b): J-01 P2 security'
C="$d/docs/progress/STAGE6-CLOSE.md"; cp "$C" "$d/close"; cp "$d/PROJECT.md" "$d/reg"
printf 'judge J-01 (045000b): fixed, T-02\n' >> "$C"; verdict "$d"; expect "11d fixed, with a test green on the final build: passes" 0 'pre-judge gate passed'
cp "$d/close" "$C"; printf 'judge J-01 (045000b): fixed, T-77\n' >> "$C"; verdict "$d"; expect "11d fixed, but its test never ran: fails" 1 'T-77 has no record'
cp "$d/close" "$C"; printf 'judge J-01 (045000b): fixed\n' >> "$C"; verdict "$d"; expect "11d fixed without a test id: still open" 1 'J-01 P2 security'
cp "$d/close" "$C"; printf 'judge J-01 (dd0b9ac): fixed, T-02\n' >> "$C"; verdict "$d"; expect "11d a line about the J-01 of an earlier round: still open" 1 'J-01 P2 security'
cp "$d/close" "$C"
printf '\n| 6 | J-01 of 045000b accepted for the pilot | CONFIRMED | consentBy: the owner |\n' >> "$d/PROJECT.md"; verdict "$d"; expect "11e accepted by a person in the register: passes" 0 'pre-judge gate passed'
cp "$d/reg" "$d/PROJECT.md"; printf '\n| 6 | J-01 of 045000b accepted | ASSUMED | consentBy: auto-mode |\n' >> "$d/PROJECT.md"; verdict "$d"; expect "11e accepted by auto mode: still open" 1 'J-01 P2 security'
REG="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/register.sh"; cp "$d/reg" "$d/PROJECT.md"
printf '\n## Decisions\n\n| Stage | Decision | Status | Notes |\n|---|---|---|---|\n' >> "$d/PROJECT.md"   # init-project.sh's table
bash "$REG" add "$d" --stage 6 --decision "J-01 of 045000b accepted for the pilot" --assumed --rejected "fix first" >/dev/null || bad "11e register.sh add"
verdict "$d"; expect "11e register.sh, assumed by auto mode: still open" 1 'J-01 P2 security'
bash "$REG" confirm "$d" "J-01 of 045000b" --by "Ada Example" >/dev/null || bad "11e register.sh confirm"
grep -q 'CONFIRMED.*was ASSUMED by auto-mode' "$d/PROJECT.md" || bad "11e register.sh confirm keeps the auto-mode stamp (the case under test)"
verdict "$d"; expect "11e the same row after register.sh confirm by a person: passes" 0 'pre-judge gate passed'
cp "$d/reg" "$d/PROJECT.md"
mkdir -p "$d/docs/judge2"; cp "$JF/pvn-complex.judge.json" "$d/docs/judge2/judge.json"; verdict "$d"; expect "11f an older report in docs/judge2 does not replace the newest judged one" 1 'J-01 P2 security'
cp "$JF/prlean2-judge4.judge.json" "$J/judge.json"; verdict "$d"; expect "11f the newest judged report counts, an older one with a P1 does not" 0 'pre-judge gate passed'
echo '{' > "$d/docs/judge2/judge.json"; cp "$JF/pvn-complex.judge.json" "$J/judge.json"; verdict "$d"; expect "11g a broken newer report beside an older clean one fails" 1 'docs/judge2/judge.json cannot be read as a judge report (no findings list)'
sed '/"judged"/d' "$JF/pvn-complex.judge.json" > "$d/docs/judge2/judge.json"; verdict "$d"; expect "11g a report without its judged date fails" 1 "docs/judge2/judge.json cannot be read as a judge report (no 'judged' date"
echo '{' > "$J/judge.json"; rm -r "$d/docs/judge2"; verdict "$d"; expect "11g a report that cannot be read fails" 1 'cannot be read as a judge report'
}

case_pjcov() {
d="$(mk pjcov)"; cp "$MC/../demo-coverage/pr-lean2.txt" "$d/docs/progress/demo-coverage.txt"; verdict "$d"; expect "10i captured coverage report with no fresh-start proof fails" 1 'not measured on a proven fresh start'
sed -i.bak '2i\
fresh start: yes — started 2026-12-16T10:00:00Z (time given by the caller), 0 test steps since
' "$d/docs/progress/demo-coverage.txt"; verdict "$d"; expect "10i its VALID AT commit is not in this repository: fails" 1 'the demo-coverage.txt VALID AT commit 15caaf1 is not in this repository'
sed -i.bak "s/VALID AT 15caaf1/VALID AT $(g "$d" rev-parse --short HEAD)/" "$d/docs/progress/demo-coverage.txt"; verdict "$d"; expect "10i control: measured on this build, the gate passes (empty lists stay the obligation's)" 0 'pre-judge gate passed'
echo changed > "$d/app/App.mpr"; g "$d" commit -qam fix; setpj "$d" "pre-judge: works 9 of 9, ui 20 of 20, testing 3 of 3, 0 P1, commit $(g "$d" rev-parse --short HEAD)"
verdict "$d"; expect "10i app changed since the coverage report: fails" 1 'the app changed after the demo-coverage.txt VALID AT commit'
}

# Targeted re-runs (build-judge.md "The release chain runs once"): the captured close of a real build (fixtures/stage6-rerun/CAPTURE.md).
# Its full run is on $A (02:23:47), T-134 was red, the fix is $B (03:13:11) with T-132 to T-138 run again. TZ: GATE-LOG.tsv is in UTC.
at() { local d="$1" t="2026-12-25T$2Z"; shift 2; GIT_AUTHOR_DATE="$t" GIT_COMMITTER_DATE="$t" g "$d" "$@"; }
appfix() { echo "$3" > "$1/app/App.mpr"; at "$1" "$2" commit -qam "$3"; g "$1" rev-parse --short HEAD; }
rrun() { "$PY" - "$1/tests/results.jsonl" "$2" "$3" "$4" "${5:-}" <<'PYEOF'
import json, sys
f, t, run, ids, red = sys.argv[1:6]
with open(f, "a") as o:
    for i in ids.split():
        o.write(json.dumps({"t": "2026-12-25T%s.000Z" % t, "run": run, "id": i, "status": "FAIL" if i in red.split() else "PASS"}) + "\n")
PYEOF
}
rr() {  # rr <name>: sets d, A, B
  local x="$MC/../stage6-rerun" f; d="$(mk "$1")"; export TZ=UTC0
  for f in GATE-LOG.tsv TEST-PLAN.md; do cp "$x/$f" "$d/docs/progress/"; done
  A="$(appfix "$d" 02:23:47 "faults of the review")"; B="$(appfix "$d" 03:13:11 "words for two empty lists")"
  sed "s/commit bbaf15e5/commit $A/" "$x/STAGE6-CLOSE.md" > "$d/docs/progress/STAGE6-CLOSE.md"
  sed "s/VALID AT ec2e9ee9/VALID AT $A/" "$x/demo-coverage.txt" > "$d/docs/progress/demo-coverage.txt"
  : > "$d/tests/results.jsonl"; rrun "$d" 02:40:00 full "$(sed -n 's/^| \(T-[0-9]*\) .*/\1/p' "$x/TEST-PLAN.md" | tr '\n' ' ')" T-134
  rrun "$d" 03:10:00 again "T-132 T-133 T-134 T-135 T-136 T-137 T-138"
}
rl() { printf '%s\n' "$2" >> "$1/docs/progress/STAGE6-CLOSE.md"; }
RAN="ran T-132, T-133, T-134, T-135, T-136, T-137, T-138, LOOK of the two lists"

case_rerun() {
rr rerun; cp -Rp "$d" "$d.free"; cp -Rp "$d" "$d.red"
verdict "$d"; expect "12a control: one fix after the full run and no re-run line: fails as before" 1 'older than the last model change'
rl "$d" "re-run: full $A, fix $B (local: words of two empty lists), $RAN, commit $B"
verdict "$d"; expect "12a the fix named with what it touches run again: the full run and the pre-judge still count" 0 'pre-judge gate passed'
rl "$d.free" "- re-run: full suite after the last fix"; verdict "$d.free"; expect "12b free text that starts with re-run: is read as before" 1 'older than the last model change'
grep -v '"again"' "$d.red/tests/results.jsonl" > "$d.red/x"; mv "$d.red/x" "$d.red/tests/results.jsonl"
rl "$d.red" "re-run: full $A, fix $B (local: words of two empty lists), ran LOOK of the two lists, commit $B"
verdict "$d.red"; expect "12c an id red in the full run and not run again: fails" 1 'T-134: last run is FAIL'
}

case_rerunstale() {
rr rerunstale; cp -Rp "$d" "$d.app"
rl "$d" "re-run: full $A, fix $B (local: words of two empty lists), $RAN, T-101, commit $B"
verdict "$d"; expect "12d an id the line names but whose run is older than the fix: fails" 1 'T-101: last PASS is older than the last model change'
rl "$d.app" "re-run: full $A, fix $B (local: words of two empty lists), $RAN, commit $B"
echo open > "$d.app/app/App.mpr"; verdict "$d.app"; expect "12e an app change not committed: fails" 1 'the app changed after the last re-run line commit'
C="$(appfix "$d.app" 03:30:00 "one more fix")"; verdict "$d.app"; expect "12e a later app commit on no line: fails" 1 'the app changed after the last re-run line commit'
printf '2026-12-25 03:29:00\tReader\tbuild\tPASS\t60\n' >> "$d.app/docs/progress/GATE-LOG.tsv"
rl "$d.app" "re-run: full $A, fix $C (local: a label), ran T-101, commit $C"
verdict "$d.app"; expect "12f second round, its test not run yet: fails" 1 'T-101: last PASS is older than the last model change'
rrun "$d.app" 03:40:00 third T-101; verdict "$d.app"; expect "12f run: passes, the first round's ids are not owed again" 0 'pre-judge gate passed'
grep -v "fix $B" "$d.app/docs/progress/STAGE6-CLOSE.md" > "$d.app/x"; mv "$d.app/x" "$d.app/docs/progress/STAGE6-CLOSE.md"
verdict "$d.app"; expect "12g one of two fixes on no line: fails and names it" 1 "stand on no re-run line in docs/progress/STAGE6-CLOSE.md: $B"
}

case_rerunform() {
rr rerunform; cp "$d/docs/progress/STAGE6-CLOSE.md" "$d/close"
form() { cp "$d/close" "$d/docs/progress/STAGE6-CLOSE.md"; rl "$d" "$2"; verdict "$d"; expect "$1" "$3" "$4"; }
form "12h no fix named: fails, shows the form" "re-run: full $A, ran T-134, commit $B" 1 "not 're-run: full <sha>, fix <sha>"
form "12h a shared fix without what depends on it: fails" "re-run: full $A, fix $B (shared: theme), $RAN, commit $B" 1 'a fix in shared code names what depends on it and why'
form "12h a shared fix with it: passes" "re-run: full $A, fix $B (shared: theme -> the two lists, the only pages with these rules), $RAN, commit $B" 0 'pre-judge gate passed'
form "12h a range of ids: fails" "re-run: full $A, fix $B (local: words), ran T-132 to T-138, commit $B" 1 'one by one, not as a range'
form "12h nothing run again: fails" "re-run: full $A, fix $B (local: words), ran nothing, commit $B" 1 'it names no test id'
form "12h run on a commit without the fix: fails" "re-run: full $A, fix $B (local: words), $RAN, commit $A" 1 "commit $A does not hold the fix $B"
form "12h an unknown commit: fails" "re-run: full 1a2b3c4, fix $B (local: words), $RAN, commit $B" 1 'the re-run line commit 1a2b3c4 is not in this repository'
O="$(g "$d" rev-parse --short "$A~1")"   # the app before the full run: the pre-judge line below stands on it
sed "s/^\(.*pre-judge:.*commit \)$A/\1$O/" "$d/close" > "$d/x"; mv "$d/x" "$d/close"
grep -q "pre-judge:.*commit $O" "$d/close" && ok "12i setup: the pre-judge line names the commit before the full run" || bad "12i setup"
form "12i the full run's own commit listed as a fix, pre-judge on an older app: fails" "re-run: full $A, fix $A $B (local: words of two empty lists), $RAN, commit $B" 1 "fix $A is not after the full run $A"
form "12i a commit before the full run listed as a fix: fails" "re-run: full $A, fix $O $B (local: words of two empty lists), $RAN, commit $B" 1 "fix $O is not after the full run $A"
form "12i the line without it: the old pre-judge line fails" "re-run: full $A, fix $B (local: words of two empty lists), $RAN, commit $B" 1 'the app changed after the pre-judge commit'
}

# --- run every case_* function, a few at a time ---
# One gate run is about 330 process starts: 0.7 s on Linux, 10 s on Git Bash. Run one after the other, the cases took 16-21
# minutes of the Windows smoke job's 45 (2026-12-23). Each case has its own project directory and shares nothing, so
# JOBS workers take the next free case each. The claim is bash's own `set -C` (O_EXCL), bash 3.2-safe. Not `mkdir`: the
# Ubuntu CI runner's (uutils coreutils 0.10.0) let two of 4 workers through in 26 to 646 of 3000 rounds, `set -C` in none.
# The list is read from this file and compared with the functions defined, so a new case cannot be left off it; a case that ends without its count
# (a crash, a typo) is a FAIL, never a silent gap.
JOBS="${MXTK_FIXTURE_JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo "${NUMBER_OF_PROCESSORS:-2}")}"
case "$JOBS" in ''|*[!0-9]*|0) JOBS=2 ;; esac
[ "$JOBS" -le 4 ] || JOBS=4
mk_base
CASES="$(sed -n 's/^\(case_[A-Za-z0-9_]*\)() {.*/\1/p' "${BASH_SOURCE[0]}")"   # in file order
[ -n "$CASES" ] || bad "no case_ functions found"
[ "$(printf '%s\n' $CASES | sort)" = "$(compgen -A function case_ | sort)" ] || bad "the case_ functions defined and the ones listed differ"
export MXTK_NO_FETCH=1   # else the parallel gates fetch in, and stamp, this one toolkit clone; no case here tests freshness
R="$WORK/_run"; mkdir -p "$R"
worker() {
  local c
  for c in $CASES; do
    ( set -C; : > "$R/$c.claim" ) 2>/dev/null || continue
    mkdir "$R/$c"
    ( PASS=0; FAIL=0; "$c"; echo "$PASS $FAIL" > "$R/$c/count" ) > "$R/$c/out" 2>&1
  done
}
i=0; while [ "$i" -lt "$JOBS" ]; do worker & i=$((i+1)); done; wait
for c in $CASES; do
  cat "$R/$c/out"
  p=""; f=""; [ -f "$R/$c/count" ] && read -r p f < "$R/$c/count"
  if [ -n "$f" ] && [ $((p+f)) -gt 0 ]; then PASS=$((PASS+p)); FAIL=$((FAIL+f)); else bad "$c did not run to its end"; fi
done

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
